import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'app_theme.dart';
import 'tournament_screen.dart';
import 'unified_join_tournament_screen.dart';
import 'continue_tournament_screen.dart';
import 'settings_screen.dart';
import 'screens/team_tournament_setup_screen.dart';
import 'services/firebase_service.dart';
import 'services/tournament_firebase_service.dart';
import 'services/tournament_sorting_engine.dart';
import 'services/auth_service.dart';

/// Game format options for tournament
enum GameFormat { bestOf3, bestOf5, firstTo4, firstTo6, mix }

/// Get available game counts for a format
List<int> getAvailableGameCounts(GameFormat format) {
  switch (format) {
    case GameFormat.bestOf3:
      return [2, 3];
    case GameFormat.bestOf5:
      return [3, 4, 5];
    case GameFormat.firstTo4:
      return List.generate(8, (i) => i + 4); // 4-11
    case GameFormat.firstTo6:
      return List.generate(8, (i) => i + 6); // 6-13
    case GameFormat.mix:
      return List.generate(12, (i) => i + 2); // 2-13
  }
}

/// Get display name for a game format
String getGameFormatDisplayName(GameFormat format) {
  switch (format) {
    case GameFormat.bestOf3:
      return 'Best of 3 games';
    case GameFormat.bestOf5:
      return 'Best of 5 games';
    case GameFormat.firstTo4:
      return 'First to win 4';
    case GameFormat.firstTo6:
      return 'First to win 6';
    case GameFormat.mix:
      return 'Mix';
  }
}

void main() async {
  // Ensure Flutter bindings are initialized
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Firebase before starting the app
  // This is required because AuthService needs Firebase to be initialized
  try {
    await FirebaseService().initialize().timeout(
      const Duration(seconds: 10),
      onTimeout: () {
        print(
          ' Firebase initialization timed out - continuing in offline mode',
        );
      },
    );
    print(' Firebase initialized successfully');
  } catch (e) {
    print(' Firebase initialization failed: $e');
    print('App will work in offline-only mode');
    // App continues to work without Firebase
  }

  runApp(const PadelManagerApp());
}

// Enums
enum TournamentType {
  mixer, // Current tournament type - players mix and rotate
  team, // New tournament type - fixed teams compete
}

// Models
class Player {
  String name;
  int wins;
  int losses;
  bool isOnHold; // NEW: Is player currently on hold
  int hiddenGamesPlayed; // NEW: Hidden count for balancing when unhold
  int hiddenTimesServed; // NEW: Hidden serve count for balancing

  Player({
    required this.name,
    this.wins = 0,
    this.losses = 0,
    this.isOnHold = false,
    this.hiddenGamesPlayed = 0,
    this.hiddenTimesServed = 0,
  });

  Map<String, dynamic> toJson() => {
    'name': name,
    'wins': wins,
    'losses': losses,
    'isOnHold': isOnHold,
    'hiddenGamesPlayed': hiddenGamesPlayed,
    'hiddenTimesServed': hiddenTimesServed,
  };

  factory Player.fromJson(Map<String, dynamic> json) => Player(
    name: json['name'] as String,
    wins: (json['wins'] as int?) ?? 0,
    losses: (json['losses'] as int?) ?? 0,
    isOnHold: (json['isOnHold'] as bool?) ?? false,
    hiddenGamesPlayed: (json['hiddenGamesPlayed'] as int?) ?? 0,
    hiddenTimesServed: (json['hiddenTimesServed'] as int?) ?? 0,
  );
}

class PadelMatch {
  List<String> team1;
  List<String> team2;
  String? sittingOut; // Comma-separated list of sitting out players
  String status; // 'upcoming', 'current', 'done', 'skipped'
  int? winner; // 1 or 2
  int gamesCount; // Number of games played (2 or 3)
  List<String>? servingOrder; // Order of serving for this match
  bool isEditing;
  int originalIndex; // Maintain original set number for sorting
  String? setName; // Display name like "Set 1", "Set 2", etc.
  int queuePriority; // Priority for queue management (higher = earlier)
  bool isOnHoldForPlayer; // NEW: Is this set waiting for a player
  String? onHoldPlayerName; // NEW: Which player is it waiting for

  PadelMatch({
    required this.team1,
    required this.team2,
    this.sittingOut,
    this.status = 'upcoming',
    this.winner,
    this.gamesCount = 2,
    this.servingOrder,
    this.isEditing = false,
    this.originalIndex = 0,
    this.setName,
    this.queuePriority = 0,
    this.isOnHoldForPlayer = false,
    this.onHoldPlayerName,
  });

  Map<String, dynamic> toJson() => {
    'team1': team1,
    'team2': team2,
    'sittingOut': sittingOut,
    'status': status,
    'winner': winner,
    'gamesCount': gamesCount,
    'servingOrder': servingOrder,
    'isEditing': isEditing,
    'originalIndex': originalIndex,
    'setName': setName,
    'queuePriority': queuePriority,
    'isOnHoldForPlayer': isOnHoldForPlayer,
    'onHoldPlayerName': onHoldPlayerName,
  };

  factory PadelMatch.fromJson(Map<String, dynamic> json) => PadelMatch(
    team1: List<String>.from(json['team1']),
    team2: List<String>.from(json['team2']),
    sittingOut: json['sittingOut'],
    status: json['status'] ?? 'upcoming',
    winner: json['winner'],
    gamesCount: json['gamesCount'] ?? 2,
    servingOrder:
        json['servingOrder'] != null
            ? List<String>.from(json['servingOrder'])
            : null,
    isEditing: json['isEditing'] ?? false,
    originalIndex: json['originalIndex'] ?? 0,
    setName: json['setName'],
    queuePriority: json['queuePriority'] ?? 0,
    isOnHoldForPlayer: json['isOnHoldForPlayer'] ?? false,
    onHoldPlayerName: json['onHoldPlayerName'],
  );
}

class TournamentState {
  List<Player> players;
  List<PadelMatch> schedule;
  int currentSetIndex;
  bool isTournamentActive;
  bool isFinished; // True if tournament was ended by user
  int? id;
  List<String> servingHistoryOrder; // Order players served (for tiebreaker)
  String? gameCode; // Firebase game code for sharing
  bool?
  allowEditsByJoiners; // Whether others can edit (null for offline tournaments)
  String? userRole; // User's role: 'Admin', 'Editor', or 'Viewer'
  String? creatorEmail; // Email of creator (if logged in)
  String? creatorName; // Display name of creator (if logged in)
  List<Map<String, String>>
  guests; // List of {email, name, role} for logged-in guests
  Map<String, String>
  userRoles; // Map of userId -> role for persistent role tracking
  int
  currentRotationGroup; // For 6-player format: tracks which group (0, 1, or 2) to use on extend
  bool autoSort; // Whether to automatically resort schedule during tournament
  GameFormat gameFormat; // Game format for the tournament

  TournamentState({
    this.players = const [],
    this.schedule = const [],
    this.currentSetIndex = -1,
    this.isTournamentActive = false,
    this.isFinished = false,
    this.id,
    this.servingHistoryOrder = const [],
    this.gameCode,
    this.allowEditsByJoiners,
    this.userRole,
    this.creatorEmail,
    this.creatorName,
    this.guests = const [],
    this.userRoles = const {}, // Initialize empty map
    this.currentRotationGroup = 0,
    this.autoSort = true, // Default to true for new tournaments
    this.gameFormat = GameFormat.mix, // Default to mix for flexibility
  });

  Map<String, dynamic> toJson() => {
    'players': players.map((p) => p.toJson()).toList(),
    'schedule': schedule.map((s) => s.toJson()).toList(),
    'currentSetIndex': currentSetIndex,
    'isTournamentActive': isTournamentActive,
    'isFinished': isFinished,
    'id': id,
    'servingHistoryOrder': servingHistoryOrder,
    'gameCode': gameCode,
    'allowEditsByJoiners': allowEditsByJoiners,
    'userRole': userRole,
    'creatorEmail': creatorEmail,
    'creatorName': creatorName,
    'guests': guests,
    'userRoles': userRoles,
    'currentRotationGroup': currentRotationGroup,
    'autoSort': autoSort,
    'gameFormat': gameFormat.index,
  };

  factory TournamentState.fromJson(
    Map<String, dynamic> json,
  ) => TournamentState(
    players: (json['players'] as List).map((p) => Player.fromJson(p)).toList(),
    schedule:
        (json['schedule'] as List).map((s) => PadelMatch.fromJson(s)).toList(),
    currentSetIndex: json['currentSetIndex'] ?? -1,
    isTournamentActive: json['isTournamentActive'] ?? false,
    isFinished: json['isFinished'] ?? false,
    id: json['id'],
    servingHistoryOrder:
        json['servingHistoryOrder'] != null
            ? List<String>.from(json['servingHistoryOrder'])
            : [],
    gameCode: json['gameCode'],
    allowEditsByJoiners: json['allowEditsByJoiners'],
    userRole: json['userRole'],
    creatorEmail: json['creatorEmail'],
    creatorName: json['creatorName'],
    guests:
        (json['guests'] as List?)
            ?.map((g) => Map<String, String>.from(g as Map))
            .toList() ??
        [],
    userRoles:
        json['userRoles'] != null
            ? Map<String, String>.from(json['userRoles'] as Map)
            : {},
    currentRotationGroup: json['currentRotationGroup'] ?? 0,
    autoSort: json['autoSort'] ?? true,
    gameFormat:
        json['gameFormat'] != null
            ? GameFormat.values[json['gameFormat']]
            : GameFormat.mix, // Default for old tournaments
  );
}

class PadelManagerApp extends StatelessWidget {
  const PadelManagerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Padel Manager',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.darkTheme(),
      home: const HomeScreen(),
    );
  }
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final AuthService _authService = AuthService();

  void _showLoginDialog() {
    showDialog(context: context, builder: (context) => const _LoginDialog());
  }

  Future<void> _handleSignOut() async {
    try {
      await _authService.signOut();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Signed out successfully'),
            backgroundColor: AppTheme.successGreen,
          ),
        );
        setState(() {}); // Refresh UI
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Sign out failed: $e'),
            backgroundColor: AppTheme.errorRed,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(''),
        backgroundColor: Colors.transparent,
        elevation: 0,
        leadingWidth: 200,
        leading: _buildAppBarAccountButton(),
        actions: [
          // Settings button
          IconButton(
            icon: const Icon(Icons.settings, color: AppTheme.textSecondary),
            onPressed:
                () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const SettingsScreen(),
                  ),
                ),
            tooltip: 'Settings',
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: Container(
            constraints: const BoxConstraints(maxWidth: 500),
            padding: const EdgeInsets.all(AppTheme.spacingMedium),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Main action buttons in a nice container
                Container(
                  decoration: BoxDecoration(
                    color: AppTheme.cardDark,
                    borderRadius: BorderRadius.circular(
                      AppTheme.borderRadiusLarge,
                    ),
                    border: Border.all(color: AppTheme.surfaceDark, width: 1),
                  ),
                  padding: const EdgeInsets.all(AppTheme.spacingMedium),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Quick Resume Button (if active tournament exists)
                      _buildQuickResumeButton(),

                      // Mixer Tournament Button
                      _buildActionTile(
                        icon: Icons.shuffle,
                        label: 'Mixer Tournament',
                        gradientStart: AppTheme.mixerGradientStart,
                        gradientEnd: AppTheme.mixerGradientEnd,
                        onTap:
                            () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder:
                                    (context) => const SetupScreen(
                                      tournamentType: TournamentType.mixer,
                                    ),
                              ),
                            ),
                      ),
                      const SizedBox(height: AppTheme.spacingMedium),

                      // Team Tournament Button
                      _buildActionTile(
                        icon: Icons.emoji_events,
                        label: 'Team Tournament',
                        gradientStart: AppTheme.teamGradientStart,
                        gradientEnd: AppTheme.teamGradientEnd,
                        onTap:
                            () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder:
                                    (context) =>
                                        const TeamTournamentSetupScreen(),
                              ),
                            ),
                      ),
                      const SizedBox(height: AppTheme.spacingMedium),

                      // Join Tournament Button
                      _buildActionTile(
                        icon: Icons.group_add,
                        label: 'Join Tournament',
                        gradientStart: AppTheme.joinGradientStart,
                        gradientEnd: AppTheme.joinGradientEnd,
                        onTap:
                            () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder:
                                    (context) =>
                                        const UnifiedJoinTournamentScreen(),
                              ),
                            ),
                      ),
                      const SizedBox(height: AppTheme.spacingMedium),

                      // History Button
                      _buildActionTile(
                        icon: Icons.history,
                        label: 'Tournament History',
                        gradientStart: AppTheme.historyGradientStart,
                        gradientEnd: AppTheme.historyGradientEnd,
                        onTap:
                            () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder:
                                    (context) =>
                                        const ContinueTournamentScreen(),
                              ),
                            ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildAppBarAccountButton() {
    return StreamBuilder<User?>(
      stream: _authService.authStateChanges,
      builder: (context, snapshot) {
        final isSignedIn = _authService.isSignedIn;
        final userName = _authService.currentUserName;
        final userEmail = _authService.currentUserEmail;

        return Padding(
          padding: const EdgeInsets.only(left: 8),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: isSignedIn ? _showAccountMenu : _showLoginDialog,
              borderRadius: BorderRadius.circular(8),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color:
                            isSignedIn
                                ? AppTheme.primaryTeal.withOpacity(0.2)
                                : AppTheme.surfaceDark,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Icon(
                        isSignedIn ? Icons.person : Icons.login,
                        color:
                            isSignedIn
                                ? AppTheme.primaryTeal
                                : AppTheme.textSecondary,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            isSignedIn
                                ? (userName ??
                                    userEmail?.split('@').first ??
                                    'User')
                                : 'Sign in',
                            style: TextStyle(
                              color:
                                  isSignedIn
                                      ? AppTheme.textLight
                                      : AppTheme.textSecondary,
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    Icon(
                      Icons.arrow_drop_down,
                      color: AppTheme.textSecondary,
                      size: 20,
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildActionTile({
    required IconData icon,
    required String label,
    required Color gradientStart,
    required Color gradientEnd,
    required VoidCallback onTap,
  }) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [gradientStart, gradientEnd],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(AppTheme.borderRadiusMedium),
        boxShadow: [
          BoxShadow(
            color: gradientStart.withOpacity(0.3),
            blurRadius: 6,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppTheme.borderRadiusMedium),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
            child: Row(
              children: [
                Icon(icon, size: 26, color: AppTheme.textLight),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    label,
                    style: const TextStyle(
                      color: AppTheme.textLight,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                Icon(
                  Icons.arrow_forward_ios,
                  size: 16,
                  color: AppTheme.textLight.withOpacity(0.7),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildQuickResumeButton() {
    return FutureBuilder<TournamentState?>(
      future: _loadLastActiveTournament(),
      builder: (context, snapshot) {
        if (!snapshot.hasData || snapshot.data == null) {
          return const SizedBox.shrink();
        }

        final tournament = snapshot.data!;

        // Don't show continue button if tournament is finished
        if (tournament.isFinished) {
          return const SizedBox.shrink();
        }

        return Column(
          children: [
            _buildActionTile(
              icon: Icons.play_arrow,
              label: 'Continue Tournament',
              gradientStart: AppTheme.mixerGradientStart,
              gradientEnd: AppTheme.mixerGradientEnd,
              onTap:
                  () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const TournamentScreen(),
                    ),
                  ),
            ),
            const SizedBox(height: AppTheme.spacingMedium),
          ],
        );
      },
    );
  }

  Future<TournamentState?> _loadLastActiveTournament() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final stateStr = prefs.getString('padelTournamentState');
      if (stateStr != null) {
        return TournamentState.fromJson(jsonDecode(stateStr));
      }
    } catch (e) {
      // Ignore errors
    }
    return null;
  }

  void _showAccountMenu() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder:
          (context) => Container(
            decoration: const BoxDecoration(
              color: AppTheme.cardDark,
              borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
            ),
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Drag handle
                    Container(
                      width: 40,
                      height: 4,
                      margin: const EdgeInsets.only(bottom: 20),
                      decoration: BoxDecoration(
                        color: AppTheme.textSecondary.withOpacity(0.3),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                    ListTile(
                      leading: CircleAvatar(
                        backgroundColor: AppTheme.primaryTeal,
                        child: Text(
                          (_authService.currentUserName ??
                                  _authService.currentUserEmail ??
                                  'U')[0]
                              .toUpperCase(),
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      title: Text(
                        _authService.currentUserName ?? 'User',
                        style: AppTheme.bodyText.copyWith(
                          fontWeight: FontWeight.bold,
                          color: AppTheme.textLight,
                        ),
                      ),
                      subtitle: Text(
                        _authService.currentUserEmail ?? '',
                        style: AppTheme.smallText.copyWith(
                          color: AppTheme.textSecondary,
                        ),
                      ),
                    ),
                    const Divider(color: AppTheme.borderGray),
                    ListTile(
                      leading: const Icon(
                        Icons.logout,
                        color: AppTheme.errorRed,
                      ),
                      title: const Text(
                        'Sign Out',
                        style: TextStyle(color: AppTheme.errorRed),
                      ),
                      onTap: () {
                        Navigator.pop(context);
                        _handleSignOut();
                      },
                    ),
                  ],
                ),
              ),
            ),
          ),
    );
  }
}

/// Login Dialog for Email/Password Authentication
class _LoginDialog extends StatefulWidget {
  const _LoginDialog();

  @override
  State<_LoginDialog> createState() => _LoginDialogState();
}

class _LoginDialogState extends State<_LoginDialog> {
  late final TextEditingController _emailController;
  late final TextEditingController _passwordController;
  late final TextEditingController _nameController;
  late final TextEditingController _ageController;
  final AuthService _authService = AuthService();
  bool _isSignUp = false;
  bool _isLoading = false;
  bool _obscurePassword = true;
  String _selectedGender = 'Male';

  @override
  void initState() {
    super.initState();
    _emailController = TextEditingController();
    _passwordController = TextEditingController();
    _nameController = TextEditingController();
    _ageController = TextEditingController();
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _nameController.dispose();
    _ageController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_isLoading) return;

    // Validation
    if (_emailController.text.trim().isEmpty ||
        _passwordController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please fill in all required fields'),
          backgroundColor: AppTheme.errorRed,
        ),
      );
      return;
    }

    if (_isSignUp && _nameController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter your name'),
          backgroundColor: AppTheme.errorRed,
        ),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      if (_isSignUp) {
        int? age;
        if (_ageController.text.isNotEmpty) {
          age = int.tryParse(_ageController.text);
        }

        await _authService.signUpWithEmail(
          _emailController.text.trim(),
          _passwordController.text,
          _nameController.text.trim(),
          age: age,
          gender: _selectedGender,
        );
      } else {
        await _authService.signInWithEmail(
          _emailController.text.trim(),
          _passwordController.text,
        );
      }
      if (mounted) {
        Navigator.pop(context); // Close dialog on success
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Welcome, ${_authService.currentUserName ?? _authService.currentUserEmail}!',
            ),
            backgroundColor: AppTheme.successGreen,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: ${e.toString()}'),
            backgroundColor: AppTheme.errorRed,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 450),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [AppTheme.cardDark, AppTheme.surfaceDark],
          ),
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: AppTheme.primaryTeal.withOpacity(0.3),
              blurRadius: 20,
              spreadRadius: 2,
            ),
          ],
        ),
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Header with icon
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [AppTheme.primaryTeal, AppTheme.primaryTealDark],
                    ),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.person,
                    size: 40,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  _isSignUp ? 'Create Account' : 'Welcome Back',
                  style: AppTheme.heroText.copyWith(color: AppTheme.textLight),
                ),
                const SizedBox(height: 8),
                Text(
                  _isSignUp
                      ? 'Join the Padel community'
                      : 'Sign in to continue',
                  style: AppTheme.bodyText.copyWith(
                    color: AppTheme.textSecondary,
                  ),
                ),
                const SizedBox(height: 24),

                // Form fields
                if (_isSignUp) ...[
                  _buildTextField(
                    controller: _nameController,
                    label: 'Full Name',
                    icon: Icons.person_outline,
                    textCapitalization: TextCapitalization.words,
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: _buildTextField(
                          controller: _ageController,
                          label: 'Age',
                          icon: Icons.cake_outlined,
                          keyboardType: TextInputType.number,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(child: _buildGenderDropdown()),
                    ],
                  ),
                  const SizedBox(height: 16),
                ],
                _buildTextField(
                  controller: _emailController,
                  label: 'Email',
                  icon: Icons.email_outlined,
                  keyboardType: TextInputType.emailAddress,
                ),
                const SizedBox(height: 16),
                _buildTextField(
                  controller: _passwordController,
                  label: 'Password',
                  icon: Icons.lock_outline,
                  obscureText: _obscurePassword,
                  suffixIcon: IconButton(
                    icon: Icon(
                      _obscurePassword
                          ? Icons.visibility_off
                          : Icons.visibility,
                      color: AppTheme.textSecondary,
                    ),
                    onPressed:
                        () => setState(
                          () => _obscurePassword = !_obscurePassword,
                        ),
                  ),
                ),
                const SizedBox(height: 24),

                // Submit button
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    onPressed: _isLoading ? null : _submit,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.primaryTeal,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      elevation: 0,
                    ),
                    child:
                        _isLoading
                            ? const SizedBox(
                              width: 24,
                              height: 24,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                            : Text(
                              _isSignUp ? 'Sign Up' : 'Sign In',
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                  ),
                ),
                const SizedBox(height: 16),

                // Toggle sign up/sign in
                TextButton(
                  onPressed: () => setState(() => _isSignUp = !_isSignUp),
                  child: Text(
                    _isSignUp
                        ? 'Already have an account? Sign In'
                        : 'Don\'t have an account? Sign Up',
                    style: const TextStyle(color: AppTheme.primaryTeal),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    TextInputType? keyboardType,
    bool obscureText = false,
    Widget? suffixIcon,
    TextCapitalization textCapitalization = TextCapitalization.none,
  }) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      obscureText: obscureText,
      textCapitalization: textCapitalization,
      style: AppTheme.bodyText,
      decoration: InputDecoration(
        labelText: label,
        labelStyle: AppTheme.bodyText.copyWith(color: AppTheme.textSecondary),
        prefixIcon: Icon(icon, color: AppTheme.primaryTeal),
        suffixIcon: suffixIcon,
        filled: true,
        fillColor: AppTheme.surfaceDark,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppTheme.primaryTeal, width: 2),
        ),
      ),
    );
  }

  Widget _buildGenderDropdown() {
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.surfaceDark,
        borderRadius: BorderRadius.circular(12),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: _selectedGender,
          isExpanded: true,
          icon: const Icon(Icons.arrow_drop_down, color: AppTheme.primaryTeal),
          dropdownColor: AppTheme.surfaceDark,
          style: AppTheme.bodyText,
          items:
              ['Male', 'Female'].map((String value) {
                return DropdownMenuItem<String>(
                  value: value,
                  child: Row(
                    children: [
                      Icon(
                        value == 'Male' ? Icons.male : Icons.female,
                        color: AppTheme.primaryTeal,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Text(value),
                    ],
                  ),
                );
              }).toList(),
          onChanged: (String? newValue) {
            if (newValue != null) {
              setState(() => _selectedGender = newValue);
            }
          },
        ),
      ),
    );
  }
}

// Setup Screen
class SetupScreen extends StatefulWidget {
  final TournamentType tournamentType;

  const SetupScreen({super.key, this.tournamentType = TournamentType.mixer});

  @override
  State<SetupScreen> createState() => _SetupScreenState();
}

class _SetupScreenState extends State<SetupScreen> {
  int playerCount = 4;
  List<TextEditingController> controllers = [];
  bool autoSortSets = true; // Default: Automatically sort sets
  GameFormat selectedGameFormat = GameFormat.mix; // Default: Mix format
  bool createOnline = false; // Default: Offline tournament
  bool _isCreatingTournament = false; // Prevent double-tap during creation

  // Editor password for online tournaments
  final TextEditingController _editorPasswordController =
      TextEditingController();

  @override
  void initState() {
    super.initState();
    _updateControllers();
  }

  void _updateControllers() {
    final oldControllers = controllers;
    final newControllers = <TextEditingController>[];

    // Preserve existing values or create empty controllers
    for (var i = 0; i < playerCount; i++) {
      if (i < oldControllers.length) {
        // Keep existing controller
        newControllers.add(oldControllers[i]);
      } else {
        // Create new empty controller
        newControllers.add(TextEditingController());
      }
    }

    // Dispose controllers that are no longer needed
    for (var i = playerCount; i < oldControllers.length; i++) {
      oldControllers[i].dispose();
    }

    controllers = newControllers;
  }

  void _incrementPlayers() {
    if (playerCount < 7) {
      setState(() {
        playerCount++;
        _updateControllers();
      });
    }
  }

  void _decrementPlayers() {
    if (playerCount > 4) {
      setState(() {
        playerCount--;
        _updateControllers();
      });
    }
  }

  @override
  void dispose() {
    for (var controller in controllers) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _startTournament() async {
    // Prevent double-tap
    if (_isCreatingTournament) return;

    setState(() => _isCreatingTournament = true);

    try {
      print('🎾 Starting tournament creation...');

      // Use entered names, or fallback to "Player X" if empty
      final playerNames =
          controllers.asMap().entries.map((entry) {
            final text = entry.value.text.trim();
            return text.isNotEmpty ? text : 'Player ${entry.key + 1}';
          }).toList();

      print('👥 Players: $playerNames');

      if (playerNames.length < 4 || playerNames.length > 7) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Tournament requires 4-7 players!')),
        );
        return;
      }

      print('📋 Generating tournament...');
      final state = _generateTournament(
        playerNames,
        autoSort: autoSortSets,
        gameFormat: selectedGameFormat,
      );
      print('✅ Tournament generated with ${state.schedule.length} matches');

      // Save existing active tournament to history before replacing it
      print('💾 Checking for existing active tournament...');
      final prefs = await SharedPreferences.getInstance();
      final existingStateStr = prefs.getString('padelTournamentState');
      if (existingStateStr != null) {
        try {
          print('📦 Found existing tournament, saving to history...');
          final existingJson = jsonDecode(existingStateStr);
          final existingTournament = TournamentState.fromJson(existingJson);

          // Load existing history
          final historyStr = prefs.getString('padelTournamentsHistory');
          List<Map<String, dynamic>> history = [];
          if (historyStr != null) {
            final historyJson = jsonDecode(historyStr) as List;
            history =
                historyJson.map((h) => h as Map<String, dynamic>).toList();
          }

          // Add existing tournament to history (avoid duplicates by ID)
          final existingId = existingTournament.id;
          if (existingId != null) {
            // Remove any existing entry with same ID
            history.removeWhere((item) {
              try {
                final t = TournamentState.fromJson(item);
                return t.id == existingId;
              } catch (e) {
                return false;
              }
            });
          }

          // Add to history
          history.add(existingTournament.toJson());
          await prefs.setString('padelTournamentsHistory', jsonEncode(history));
          print('✅ Existing tournament saved to history');
        } catch (e) {
          print('⚠️ Error saving existing tournament to history: $e');
        }
      }

      // Save new tournament as active
      print('💾 Saving new tournament locally...');
      await prefs.setString('padelTournamentState', jsonEncode(state.toJson()));
      print('✅ New tournament saved locally');

      // Create tournament in Firebase only if user chose online mode
      if (createOnline && FirebaseService().isInitialized) {
        print('🔥 Creating online tournament...');

        // Show loading dialog
        if (mounted) {
          showDialog(
            context: context,
            barrierDismissible: false,
            builder:
                (context) => WillPopScope(
                  onWillPop: () async => false,
                  child: Center(
                    child: Card(
                      color: AppTheme.surfaceDark,
                      child: Padding(
                        padding: const EdgeInsets.all(AppTheme.spacingLarge),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const CircularProgressIndicator(
                              color: AppTheme.primaryTeal,
                            ),
                            const SizedBox(height: AppTheme.spacingMedium),
                            Text(
                              'Creating online tournament...',
                              style: AppTheme.bodyText,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
          );
        }

        try {
          final tournamentService = TournamentFirebaseService();

          // New simplified logic:
          // - If password is empty: everyone joins as editor (allowViewers=false, allowEditors=true, no password)
          // - If password is set: no password = viewer, with password = editor (allowViewers=true, allowEditors=true, password set)
          final String? editorPassword =
              _editorPasswordController.text.trim().isNotEmpty
                  ? _editorPasswordController.text.trim()
                  : null;

          final bool allowViewers =
              editorPassword != null; // Only allow viewers if password is set
          final bool allowEditors = true; // Always allow editors

          // Set creator role and store in userRoles map
          final currentUser = FirebaseService().auth?.currentUser;
          state.userRole = 'Admin'; // Creator is always Admin

          // 💡 Store creator's role in userRoles map for persistence
          if (currentUser != null) {
            state.userRoles = {...state.userRoles, currentUser.uid: 'Admin'};
            print(
              '💾 Stored creator role in userRoles map: Admin for ${currentUser.uid}',
            );
          }

          final gameCode = await tournamentService.createTournament(
            tournamentData: state,
            allowViewers: allowViewers,
            allowEditors: allowEditors,
            editorPassword: editorPassword,
          );

          // Store game code and role in state
          state.gameCode = gameCode;
          state.creatorEmail = currentUser?.email;
          state.creatorName = currentUser?.displayName ?? currentUser?.email;

          // Save state with userRoles included
          await prefs.setString(
            'padelTournamentState',
            jsonEncode(state.toJson()),
          );

          print('✅ Online tournament created with game code: $gameCode');

          // Close loading dialog
          if (mounted) Navigator.pop(context);

          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Row(
                  children: [
                    const Icon(
                      Icons.check_circle,
                      color: Colors.white,
                      size: 20,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Tournament created! Code: $gameCode',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
                backgroundColor: AppTheme.successGreen,
                behavior: SnackBarBehavior.floating,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                margin: const EdgeInsets.all(16),
                duration: const Duration(seconds: 3),
              ),
            );
          }
        } catch (e) {
          print('❌ Error creating Firebase tournament: $e');

          // Close loading dialog on error
          if (mounted) Navigator.pop(context);

          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Row(
                  children: [
                    const Icon(Icons.warning, color: Colors.white, size: 20),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Text(
                        'Failed to create online. Created offline instead.',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
                backgroundColor: AppTheme.warningAmber,
                behavior: SnackBarBehavior.floating,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                margin: const EdgeInsets.all(16),
                duration: const Duration(seconds: 3),
              ),
            );
          }
        }
      } else {
        // Offline tournament
        print('📱 Creating offline tournament (no game code)');
        state.userRole = 'Admin'; // Offline tournaments: user is Admin
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Row(
                children: const [
                  Icon(Icons.check_circle, color: Colors.white, size: 20),
                  SizedBox(width: 12),
                  Text(
                    'Tournament created!',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
              backgroundColor: AppTheme.successGreen,
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
              margin: const EdgeInsets.all(16),
              duration: const Duration(seconds: 3),
            ),
          );
        }
      }

      print('🚀 Navigating to tournament screen...');
      if (mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => const TournamentScreen()),
        );
      }
      print('✅ Navigation complete');
    } catch (e, stackTrace) {
      print('💥 CRITICAL ERROR in _startTournament: $e');

      // Close loading dialog if it's open
      if (mounted) {
        try {
          Navigator.pop(context);
        } catch (_) {
          // Dialog might not be open
        }
      }
      print('Stack trace: $stackTrace');

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error creating tournament: $e'),
            backgroundColor: AppTheme.errorRed,
            duration: const Duration(seconds: 5),
          ),
        );
      }
    } finally {
      // Always reset loading state
      if (mounted) {
        setState(() => _isCreatingTournament = false);
      }
    }
  }

  TournamentState _generate5PlayerTournament(
    List<String> playerNames, {
    bool autoSort = true,
    GameFormat gameFormat = GameFormat.mix,
  }) {
    final players = playerNames.map((name) => Player(name: name)).toList();

    // For 5 players: 15 total matches with fair rotational schedule
    // Each player sits out exactly 3 times
    // Rotation pattern: Alice, Bob, Carol, Dave, Eve (repeats 3 times)

    final p =
        playerNames; // Shorthand: p[0]=Alice, p[1]=Bob, p[2]=Carol, p[3]=Dave, p[4]=Eve

    // Fair rotational schedule - each player sits in order, cycling 3 times
    final matchups = [
      // Game 1 (Alice sits): (Bob & Carol) vs. (Dave & Eve)
      {
        'team1': [p[1], p[2]],
        'team2': [p[3], p[4]],
        'sitting': p[0],
      },
      // Game 2 (Bob sits): (Alice & Dave) vs. (Carol & Eve)
      {
        'team1': [p[0], p[3]],
        'team2': [p[2], p[4]],
        'sitting': p[1],
      },
      // Game 3 (Carol sits): (Alice & Eve) vs. (Bob & Dave)
      {
        'team1': [p[0], p[4]],
        'team2': [p[1], p[3]],
        'sitting': p[2],
      },
      // Game 4 (Dave sits): (Alice & Bob) vs. (Carol & Eve)
      {
        'team1': [p[0], p[1]],
        'team2': [p[2], p[4]],
        'sitting': p[3],
      },
      // Game 5 (Eve sits): (Alice & Carol) vs. (Bob & Dave)
      {
        'team1': [p[0], p[2]],
        'team2': [p[1], p[3]],
        'sitting': p[4],
      },

      // Game 6 (Alice sits): (Bob & Eve) vs. (Carol & Dave)
      {
        'team1': [p[1], p[4]],
        'team2': [p[2], p[3]],
        'sitting': p[0],
      },
      // Game 7 (Bob sits): (Alice & Carol) vs. (Dave & Eve)
      {
        'team1': [p[0], p[2]],
        'team2': [p[3], p[4]],
        'sitting': p[1],
      },
      // Game 8 (Carol sits): (Alice & Dave) vs. (Bob & Eve)
      {
        'team1': [p[0], p[3]],
        'team2': [p[1], p[4]],
        'sitting': p[2],
      },
      // Game 9 (Dave sits): (Alice & Eve) vs. (Bob & Carol)
      {
        'team1': [p[0], p[4]],
        'team2': [p[1], p[2]],
        'sitting': p[3],
      },
      // Game 10 (Eve sits): (Alice & Bob) vs. (Carol & Dave)
      {
        'team1': [p[0], p[1]],
        'team2': [p[2], p[3]],
        'sitting': p[4],
      },

      // Game 11 (Alice sits): (Bob & Dave) vs. (Carol & Eve)
      {
        'team1': [p[1], p[3]],
        'team2': [p[2], p[4]],
        'sitting': p[0],
      },
      // Game 12 (Bob sits): (Alice & Eve) vs. (Carol & Dave)
      {
        'team1': [p[0], p[4]],
        'team2': [p[2], p[3]],
        'sitting': p[1],
      },
      // Game 13 (Carol sits): (Alice & Bob) vs. (Dave & Eve)
      {
        'team1': [p[0], p[1]],
        'team2': [p[3], p[4]],
        'sitting': p[2],
      },
      // Game 14 (Dave sits): (Alice & Carol) vs. (Bob & Eve)
      {
        'team1': [p[0], p[2]],
        'team2': [p[1], p[4]],
        'sitting': p[3],
      },
      // Game 15 (Eve sits): (Alice & Dave) vs. (Bob & Carol)
      {
        'team1': [p[0], p[3]],
        'team2': [p[1], p[2]],
        'sitting': p[4],
      },
    ];

    final schedule = <PadelMatch>[];
    for (var i = 0; i < matchups.length; i++) {
      final match = matchups[i];
      schedule.add(
        PadelMatch(
          team1: List<String>.from(match['team1'] as List),
          team2: List<String>.from(match['team2'] as List),
          sittingOut: match['sitting'] as String,
          originalIndex: i,
          status: 'upcoming',
        ),
      );
    }

    // Use new sorting algorithm for optimal initial order
    final sortedSchedule = TournamentSortingEngine.sortSchedule(
      allSets: schedule,
      allPlayers: playerNames,
      forcedCurrentSet: null,
    );

    // Set first match as current and calculate serving order
    if (sortedSchedule.isNotEmpty) {
      sortedSchedule[0].status = 'current';
      // Calculate serving order for first set
      sortedSchedule[0].servingOrder = _calculateServingOrderForNewTournament(
        sortedSchedule[0],
        playerNames,
      );
    }

    // Assign set names after sorting: "Set 1", "Set 2", etc.
    for (var i = 0; i < sortedSchedule.length; i++) {
      sortedSchedule[i].setName = 'Set ${i + 1}';
    }

    return TournamentState(
      players: players,
      schedule: sortedSchedule,
      currentSetIndex: 0,
      isTournamentActive: true,
      id: DateTime.now().millisecondsSinceEpoch,
      servingHistoryOrder: List<String>.from(playerNames),
      autoSort: autoSort,
      gameFormat: gameFormat,
    );
  }

  /// Calculate serving order for new tournament (all players have 0 serves)
  List<String> _calculateServingOrderForNewTournament(
    PadelMatch match,
    List<String> allPlayers,
  ) {
    // For new tournament, use alphabetical order as tiebreaker
    final allMatchPlayers = [...match.team1, ...match.team2];
    allMatchPlayers.sort(); // Alphabetical order

    final team1Players =
        allMatchPlayers.where((p) => match.team1.contains(p)).toList();
    final team2Players =
        allMatchPlayers.where((p) => match.team2.contains(p)).toList();

    // Team 1 serves first in new tournament
    return [team1Players[0], team2Players[0], team1Players[1], team2Players[1]];
  }

  TournamentState _generate6PlayerTournament(
    List<String> playerNames, {
    int groupIndex = 0,
    bool autoSort = true,
    GameFormat gameFormat = GameFormat.mix,
  }) {
    final players = playerNames.map((name) => Player(name: name)).toList();

    // For 6 players: 3 groups of 15 matches each (45 total)
    // Groups rotate on extend to provide variety

    final matchups = _get6PlayerGroup(playerNames, groupIndex);

    final schedule = <PadelMatch>[];
    for (var i = 0; i < matchups.length; i++) {
      final match = matchups[i];
      schedule.add(
        PadelMatch(
          team1: List<String>.from(match['team1'] as List),
          team2: List<String>.from(match['team2'] as List),
          sittingOut: match['sitting'] as String,
          originalIndex: i,
          status: 'upcoming',
        ),
      );
    }

    // Use new sorting algorithm for optimal initial order
    final sortedSchedule = TournamentSortingEngine.sortSchedule(
      allSets: schedule,
      allPlayers: playerNames,
      forcedCurrentSet: null,
    );

    // Set first match as current
    if (sortedSchedule.isNotEmpty) {
      sortedSchedule[0].status = 'current';
    }

    // Assign set names after sorting: "Set 1", "Set 2", etc.
    for (var i = 0; i < sortedSchedule.length; i++) {
      sortedSchedule[i].setName = 'Set ${i + 1}';
    }

    return TournamentState(
      players: players,
      schedule: sortedSchedule,
      currentSetIndex: 0,
      isTournamentActive: true,
      id: DateTime.now().millisecondsSinceEpoch,
      servingHistoryOrder: List<String>.from(playerNames),
      currentRotationGroup: groupIndex, // Track which group was used
      autoSort: autoSort,
      gameFormat: gameFormat,
    );
  }

  TournamentState _generate7PlayerTournament(
    List<String> playerNames, {
    int groupIndex = 0,
    bool autoSort = true,
    GameFormat gameFormat = GameFormat.mix,
  }) {
    final players = playerNames.map((name) => Player(name: name)).toList();

    // For 7 players: 3 groups of 14 matches each (42 total)
    // Groups rotate on extend to provide variety
    final matchups = _get7PlayerGroup(playerNames, groupIndex);

    final schedule = <PadelMatch>[];
    for (var i = 0; i < matchups.length; i++) {
      final match = matchups[i];
      schedule.add(
        PadelMatch(
          team1: List<String>.from(match['team1'] as List),
          team2: List<String>.from(match['team2'] as List),
          sittingOut: match['sitting'] as String,
          originalIndex: i,
          status: 'upcoming',
        ),
      );
    }

    // Use new sorting algorithm for optimal initial order
    final sortedSchedule = TournamentSortingEngine.sortSchedule(
      allSets: schedule,
      allPlayers: playerNames,
      forcedCurrentSet: null,
    );

    // Set first match as current
    if (sortedSchedule.isNotEmpty) {
      sortedSchedule[0].status = 'current';
    }

    // Assign set names after sorting: "Set 1", "Set 2", etc.
    for (var i = 0; i < sortedSchedule.length; i++) {
      sortedSchedule[i].setName = 'Set ${i + 1}';
    }

    return TournamentState(
      players: players,
      schedule: sortedSchedule,
      currentSetIndex: 0,
      isTournamentActive: true,
      id: DateTime.now().millisecondsSinceEpoch,
      servingHistoryOrder: List<String>.from(playerNames),
      currentRotationGroup: groupIndex, // Track which group was used
      autoSort: autoSort,
      gameFormat: gameFormat,
    );
  }

  /// Get matchups for a specific 7-player group (0, 1, or 2)
  List<Map<String, dynamic>> _get7PlayerGroup(
    List<String> playerNames,
    int groupIndex,
  ) {
    final p = playerNames; // p[0..6] = Player1..Player7

    // GROUP 1: Sets 1-14
    final group0 = [
      {
        'team1': [p[3], p[5]],
        'team2': [p[4], p[6]],
        'sitting': '${p[0]}, ${p[1]}, ${p[2]}',
      },
      {
        'team1': [p[0], p[1]],
        'team2': [p[2], p[6]],
        'sitting': '${p[3]}, ${p[4]}, ${p[5]}',
      },
      {
        'team1': [p[2], p[5]],
        'team2': [p[3], p[4]],
        'sitting': '${p[6]}, ${p[0]}, ${p[1]}',
      },
      {
        'team1': [p[0], p[5]],
        'team2': [p[1], p[6]],
        'sitting': '${p[2]}, ${p[3]}, ${p[4]}',
      },
      {
        'team1': [p[1], p[3]],
        'team2': [p[2], p[4]],
        'sitting': '${p[5]}, ${p[6]}, ${p[0]}',
      },
      {
        'team1': [p[0], p[4]],
        'team2': [p[5], p[6]],
        'sitting': '${p[1]}, ${p[2]}, ${p[3]}',
      },
      {
        'team1': [p[0], p[3]],
        'team2': [p[1], p[2]],
        'sitting': '${p[4]}, ${p[5]}, ${p[6]}',
      },
      {
        'team1': [p[3], p[6]],
        'team2': [p[4], p[5]],
        'sitting': '${p[0]}, ${p[1]}, ${p[2]}',
      },
      {
        'team1': [p[0], p[2]],
        'team2': [p[1], p[6]],
        'sitting': '${p[3]}, ${p[4]}, ${p[5]}',
      },
      {
        'team1': [p[2], p[4]],
        'team2': [p[3], p[5]],
        'sitting': '${p[6]}, ${p[0]}, ${p[1]}',
      },
      {
        'team1': [p[0], p[6]],
        'team2': [p[1], p[5]],
        'sitting': '${p[2]}, ${p[3]}, ${p[4]}',
      },
      {
        'team1': [p[1], p[4]],
        'team2': [p[2], p[3]],
        'sitting': '${p[5]}, ${p[6]}, ${p[0]}',
      },
      {
        'team1': [p[0], p[5]],
        'team2': [p[4], p[6]],
        'sitting': '${p[1]}, ${p[2]}, ${p[3]}',
      },
      {
        'team1': [p[0], p[3]],
        'team2': [p[1], p[2]],
        'sitting': '${p[4]}, ${p[5]}, ${p[6]}',
      },
    ];

    // GROUP 2: Sets 15-28
    final group1 = [
      {
        'team1': [p[3], p[6]],
        'team2': [p[4], p[5]],
        'sitting': '${p[0]}, ${p[1]}, ${p[2]}',
      },
      {
        'team1': [p[0], p[1]],
        'team2': [p[2], p[6]],
        'sitting': '${p[3]}, ${p[4]}, ${p[5]}',
      },
      {
        'team1': [p[2], p[5]],
        'team2': [p[3], p[4]],
        'sitting': '${p[6]}, ${p[0]}, ${p[1]}',
      },
      {
        'team1': [p[0], p[6]],
        'team2': [p[1], p[5]],
        'sitting': '${p[2]}, ${p[3]}, ${p[4]}',
      },
      {
        'team1': [p[1], p[4]],
        'team2': [p[2], p[3]],
        'sitting': '${p[5]}, ${p[6]}, ${p[0]}',
      },
      {
        'team1': [p[0], p[4]],
        'team2': [p[5], p[6]],
        'sitting': '${p[1]}, ${p[2]}, ${p[3]}',
      },
      {
        'team1': [p[0], p[2]],
        'team2': [p[1], p[3]],
        'sitting': '${p[4]}, ${p[5]}, ${p[6]}',
      },
      {
        'team1': [p[3], p[5]],
        'team2': [p[4], p[6]],
        'sitting': '${p[0]}, ${p[1]}, ${p[2]}',
      },
      {
        'team1': [p[0], p[2]],
        'team2': [p[1], p[6]],
        'sitting': '${p[3]}, ${p[4]}, ${p[5]}',
      },
      {
        'team1': [p[2], p[5]],
        'team2': [p[3], p[4]],
        'sitting': '${p[6]}, ${p[0]}, ${p[1]}',
      },
      {
        'team1': [p[0], p[6]],
        'team2': [p[1], p[5]],
        'sitting': '${p[2]}, ${p[3]}, ${p[4]}',
      },
      {
        'team1': [p[1], p[3]],
        'team2': [p[2], p[4]],
        'sitting': '${p[5]}, ${p[6]}, ${p[0]}',
      },
      {
        'team1': [p[0], p[4]],
        'team2': [p[5], p[6]],
        'sitting': '${p[1]}, ${p[2]}, ${p[3]}',
      },
      {
        'team1': [p[0], p[3]],
        'team2': [p[1], p[2]],
        'sitting': '${p[4]}, ${p[5]}, ${p[6]}',
      },
    ];

    // GROUP 3: Sets 29-42
    final group2 = [
      {
        'team1': [p[3], p[6]],
        'team2': [p[4], p[5]],
        'sitting': '${p[0]}, ${p[1]}, ${p[2]}',
      },
      {
        'team1': [p[0], p[1]],
        'team2': [p[2], p[6]],
        'sitting': '${p[3]}, ${p[4]}, ${p[5]}',
      },
      {
        'team1': [p[2], p[4]],
        'team2': [p[3], p[5]],
        'sitting': '${p[6]}, ${p[0]}, ${p[1]}',
      },
      {
        'team1': [p[0], p[5]],
        'team2': [p[1], p[6]],
        'sitting': '${p[2]}, ${p[3]}, ${p[4]}',
      },
      {
        'team1': [p[1], p[4]],
        'team2': [p[2], p[3]],
        'sitting': '${p[5]}, ${p[6]}, ${p[0]}',
      },
      {
        'team1': [p[0], p[4]],
        'team2': [p[5], p[6]],
        'sitting': '${p[1]}, ${p[2]}, ${p[3]}',
      },
      {
        'team1': [p[0], p[2]],
        'team2': [p[1], p[3]],
        'sitting': '${p[4]}, ${p[5]}, ${p[6]}',
      },
      {
        'team1': [p[3], p[6]],
        'team2': [p[4], p[5]],
        'sitting': '${p[0]}, ${p[1]}, ${p[2]}',
      },
      {
        'team1': [p[0], p[1]],
        'team2': [p[2], p[6]],
        'sitting': '${p[3]}, ${p[4]}, ${p[5]}',
      },
      {
        'team1': [p[2], p[5]],
        'team2': [p[3], p[4]],
        'sitting': '${p[6]}, ${p[0]}, ${p[1]}',
      },
      {
        'team1': [p[0], p[6]],
        'team2': [p[1], p[5]],
        'sitting': '${p[2]}, ${p[3]}, ${p[4]}',
      },
      {
        'team1': [p[1], p[4]],
        'team2': [p[2], p[3]],
        'sitting': '${p[5]}, ${p[6]}, ${p[0]}',
      },
      {
        'team1': [p[0], p[5]],
        'team2': [p[4], p[6]],
        'sitting': '${p[1]}, ${p[2]}, ${p[3]}',
      },
      {
        'team1': [p[0], p[3]],
        'team2': [p[1], p[2]],
        'sitting': '${p[4]}, ${p[5]}, ${p[6]}',
      },
    ];

    // Return the appropriate group based on index
    final selectedGroupIndex = groupIndex % 3;
    if (selectedGroupIndex == 1) return group1;
    if (selectedGroupIndex == 2) return group2;
    return group0; // Default to group 0
  }

  /// Get matchups for a specific 6-player group (0, 1, or 2)
  List<Map<String, dynamic>> _get6PlayerGroup(
    List<String> playerNames,
    int groupIndex,
  ) {
    final p = playerNames; // p[0..5] = Player1..Player6

    // Group 0 (Initial): 15 sets - based on your spec
    final group0 = [
      {
        'team1': [p[0], p[1]],
        'team2': [p[2], p[3]],
        'sitting': '${p[4]}, ${p[5]}',
      },
      {
        'team1': [p[0], p[1]],
        'team2': [p[4], p[5]],
        'sitting': '${p[2]}, ${p[3]}',
      },
      {
        'team1': [p[2], p[3]],
        'team2': [p[4], p[5]],
        'sitting': '${p[0]}, ${p[1]}',
      },
      {
        'team1': [p[0], p[2]],
        'team2': [p[3], p[5]],
        'sitting': '${p[1]}, ${p[4]}',
      },
      {
        'team1': [p[0], p[2]],
        'team2': [p[1], p[4]],
        'sitting': '${p[3]}, ${p[5]}',
      },
      {
        'team1': [p[1], p[4]],
        'team2': [p[3], p[5]],
        'sitting': '${p[0]}, ${p[2]}',
      },
      {
        'team1': [p[0], p[3]],
        'team2': [p[1], p[5]],
        'sitting': '${p[2]}, ${p[4]}',
      },
      {
        'team1': [p[0], p[3]],
        'team2': [p[2], p[4]],
        'sitting': '${p[1]}, ${p[5]}',
      },
      {
        'team1': [p[1], p[5]],
        'team2': [p[2], p[4]],
        'sitting': '${p[0]}, ${p[3]}',
      },
      {
        'team1': [p[0], p[4]],
        'team2': [p[1], p[3]],
        'sitting': '${p[2]}, ${p[5]}',
      },
      {
        'team1': [p[0], p[4]],
        'team2': [p[2], p[5]],
        'sitting': '${p[1]}, ${p[3]}',
      },
      {
        'team1': [p[1], p[3]],
        'team2': [p[2], p[5]],
        'sitting': '${p[0]}, ${p[4]}',
      },
      {
        'team1': [p[0], p[5]],
        'team2': [p[1], p[2]],
        'sitting': '${p[3]}, ${p[4]}',
      },
      {
        'team1': [p[0], p[5]],
        'team2': [p[3], p[4]],
        'sitting': '${p[1]}, ${p[2]}',
      },
      {
        'team1': [p[1], p[2]],
        'team2': [p[3], p[4]],
        'sitting': '${p[0]}, ${p[5]}',
      },
    ];

    // Group 1: 15 sets - based on your spec
    final group1 = [
      {
        'team1': [p[0], p[1]],
        'team2': [p[3], p[2]],
        'sitting': '${p[4]}, ${p[5]}',
      },
      {
        'team1': [p[0], p[1]],
        'team2': [p[4], p[5]],
        'sitting': '${p[3]}, ${p[2]}',
      },
      {
        'team1': [p[3], p[2]],
        'team2': [p[4], p[5]],
        'sitting': '${p[0]}, ${p[1]}',
      },
      {
        'team1': [p[0], p[3]],
        'team2': [p[2], p[5]],
        'sitting': '${p[1]}, ${p[4]}',
      },
      {
        'team1': [p[0], p[3]],
        'team2': [p[1], p[4]],
        'sitting': '${p[2]}, ${p[5]}',
      },
      {
        'team1': [p[1], p[4]],
        'team2': [p[2], p[5]],
        'sitting': '${p[0]}, ${p[3]}',
      },
      {
        'team1': [p[0], p[2]],
        'team2': [p[1], p[5]],
        'sitting': '${p[3]}, ${p[4]}',
      },
      {
        'team1': [p[0], p[2]],
        'team2': [p[3], p[4]],
        'sitting': '${p[1]}, ${p[5]}',
      },
      {
        'team1': [p[1], p[5]],
        'team2': [p[3], p[4]],
        'sitting': '${p[0]}, ${p[2]}',
      },
      {
        'team1': [p[0], p[4]],
        'team2': [p[1], p[2]],
        'sitting': '${p[3]}, ${p[5]}',
      },
      {
        'team1': [p[0], p[4]],
        'team2': [p[2], p[3]],
        'sitting': '${p[1]}, ${p[2]}',
      },
      {
        'team1': [p[1], p[2]],
        'team2': [p[3], p[5]],
        'sitting': '${p[0]}, ${p[4]}',
      },
      {
        'team1': [p[0], p[5]],
        'team2': [p[1], p[3]],
        'sitting': '${p[2]}, ${p[4]}',
      },
      {
        'team1': [p[0], p[5]],
        'team2': [p[2], p[4]],
        'sitting': '${p[1]}, ${p[3]}',
      },
      {
        'team1': [p[1], p[3]],
        'team2': [p[2], p[4]],
        'sitting': '${p[0]}, ${p[5]}',
      },
    ];

    // Group 2: 15 sets - based on your spec
    final group2 = [
      {
        'team1': [p[1], p[2]],
        'team2': [p[0], p[3]],
        'sitting': '${p[4]}, ${p[5]}',
      },
      {
        'team1': [p[1], p[2]],
        'team2': [p[4], p[5]],
        'sitting': '${p[0]}, ${p[3]}',
      },
      {
        'team1': [p[0], p[3]],
        'team2': [p[4], p[5]],
        'sitting': '${p[1]}, ${p[2]}',
      },
      {
        'team1': [p[1], p[0]],
        'team2': [p[3], p[5]],
        'sitting': '${p[2]}, ${p[4]}',
      },
      {
        'team1': [p[1], p[0]],
        'team2': [p[2], p[4]],
        'sitting': '${p[3]}, ${p[5]}',
      },
      {
        'team1': [p[2], p[4]],
        'team2': [p[3], p[5]],
        'sitting': '${p[1]}, ${p[0]}',
      },
      {
        'team1': [p[1], p[3]],
        'team2': [p[2], p[5]],
        'sitting': '${p[0]}, ${p[4]}',
      },
      {
        'team1': [p[1], p[3]],
        'team2': [p[0], p[4]],
        'sitting': '${p[2]}, ${p[5]}',
      },
      {
        'team1': [p[2], p[5]],
        'team2': [p[0], p[4]],
        'sitting': '${p[1]}, ${p[3]}',
      },
      {
        'team1': [p[1], p[4]],
        'team2': [p[2], p[3]],
        'sitting': '${p[0]}, ${p[5]}',
      },
      {
        'team1': [p[1], p[4]],
        'team2': [p[0], p[5]],
        'sitting': '${p[2]}, ${p[3]}',
      },
      {
        'team1': [p[2], p[3]],
        'team2': [p[0], p[5]],
        'sitting': '${p[1]}, ${p[4]}',
      },
      {
        'team1': [p[1], p[5]],
        'team2': [p[2], p[0]],
        'sitting': '${p[3]}, ${p[4]}',
      },
      {
        'team1': [p[1], p[5]],
        'team2': [p[3], p[4]],
        'sitting': '${p[2]}, ${p[0]}',
      },
      {
        'team1': [p[2], p[0]],
        'team2': [p[3], p[4]],
        'sitting': '${p[1]}, ${p[5]}',
      },
    ];

    // Return the requested group (cycle through 0, 1, 2)
    final selectedGroupIndex = groupIndex % 3;
    if (selectedGroupIndex == 1) return group1;
    if (selectedGroupIndex == 2) return group2;
    return group0; // Default to group 0
  }

  TournamentState _generateTournament(
    List<String> playerNames, {
    bool autoSort = true,
    GameFormat gameFormat = GameFormat.mix,
  }) {
    // Special handling for 5, 6, and 7 players
    if (playerNames.length == 5) {
      return _generate5PlayerTournament(
        playerNames,
        autoSort: autoSort,
        gameFormat: gameFormat,
      );
    }
    if (playerNames.length == 6) {
      return _generate6PlayerTournament(
        playerNames,
        autoSort: autoSort,
        gameFormat: gameFormat,
      );
    }
    if (playerNames.length == 7) {
      return _generate7PlayerTournament(
        playerNames,
        autoSort: autoSort,
        gameFormat: gameFormat,
      );
    }

    final players = playerNames.map((name) => Player(name: name)).toList();

    // Generate all combinations of 4 players
    final fourPlayerGroups = _getCombinations(playerNames, 4);
    final allPossibleSets = <Map<String, dynamic>>[];

    for (var group in fourPlayerGroups) {
      allPossibleSets.add({
        'team1': [group[0], group[1]],
        'team2': [group[2], group[3]],
        'playersInSet': {...group},
      });
      allPossibleSets.add({
        'team1': [group[0], group[2]],
        'team2': [group[1], group[3]],
        'playersInSet': {...group},
      });
      allPossibleSets.add({
        'team1': [group[0], group[3]],
        'team2': [group[1], group[2]],
        'playersInSet': {...group},
      });
    }

    // Add sitting out players for each set
    for (var set in allPossibleSets) {
      final playersInSet = set['playersInSet'] as Set<String>;
      final sittingOutList =
          playerNames.where((p) => !playersInSet.contains(p)).toList();
      set['sittingOut'] =
          sittingOutList.isEmpty ? '' : sittingOutList.join(', ');
      set['sittingOutList'] = sittingOutList;
    }

    // Progressive balanced scheduling algorithm
    // Ensures players sit out fairly even in partial tournaments
    final sitOutCount = <String, int>{};
    final playCount = <String, int>{};
    for (var p in playerNames) {
      sitOutCount[p] = 0;
      playCount[p] = 0;
    }

    final balancedSchedule = <Map<String, dynamic>>[];
    final availableSets = List<Map<String, dynamic>>.from(allPossibleSets);

    for (var setIndex = 0; setIndex < allPossibleSets.length; setIndex++) {
      // Sort by:
      // 1. Players who have sat out least
      // 2. Players who have played least
      // 3. Balance both sitting and playing
      availableSets.sort((a, b) {
        final aSittingOut = a['sittingOutList'] as List<String>;
        final bSittingOut = b['sittingOutList'] as List<String>;
        final aPlayersInSet = a['playersInSet'] as Set<String>;
        final bPlayersInSet = b['playersInSet'] as Set<String>;

        // Calculate total sit out count for players sitting in this set
        var aTotalSitOut = 0;
        for (var p in aSittingOut) {
          aTotalSitOut += sitOutCount[p] ?? 0;
        }
        var bTotalSitOut = 0;
        for (var p in bSittingOut) {
          bTotalSitOut += sitOutCount[p] ?? 0;
        }

        // Calculate total play count for players playing in this set
        var aTotalPlay = 0;
        for (var p in aPlayersInSet) {
          aTotalPlay += playCount[p] ?? 0;
        }
        var bTotalPlay = 0;
        for (var p in bPlayersInSet) {
          bTotalPlay += playCount[p] ?? 0;
        }

        // Prioritize giving players with fewer sit outs a chance to sit
        // and players with fewer plays a chance to play
        final aDiff = aTotalSitOut * 2 + aTotalPlay;
        final bDiff = bTotalSitOut * 2 + bTotalPlay;

        return aDiff.compareTo(bDiff);
      });

      final chosenSet = availableSets.removeAt(0);
      balancedSchedule.add(chosenSet);

      // Update counts
      final sittingOut = chosenSet['sittingOutList'] as List<String>;
      for (var p in sittingOut) {
        sitOutCount[p] = (sitOutCount[p] ?? 0) + 1;
      }
      final playersInSet = chosenSet['playersInSet'] as Set<String>;
      for (var p in playersInSet) {
        playCount[p] = (playCount[p] ?? 0) + 1;
      }
    }

    final schedule =
        balancedSchedule
            .asMap()
            .entries
            .map(
              (entry) => PadelMatch(
                team1: List<String>.from(entry.value['team1']),
                team2: List<String>.from(entry.value['team2']),
                sittingOut: entry.value['sittingOut'] as String?,
                originalIndex: entry.key,
                status: 'upcoming',
              ),
            )
            .toList();

    // Use new sorting algorithm for optimal initial order
    final sortedSchedule = TournamentSortingEngine.sortSchedule(
      allSets: schedule,
      allPlayers: playerNames,
      forcedCurrentSet: null,
    );

    // Set first match as current
    if (sortedSchedule.isNotEmpty) {
      sortedSchedule[0].status = 'current';
    }

    // Assign set names after sorting: "Set 1", "Set 2", etc.
    for (var i = 0; i < sortedSchedule.length; i++) {
      sortedSchedule[i].setName = 'Set ${i + 1}';
    }

    return TournamentState(
      players: players,
      schedule: sortedSchedule,
      currentSetIndex: 0,
      isTournamentActive: true,
      id: DateTime.now().millisecondsSinceEpoch,
      servingHistoryOrder: List<String>.from(playerNames),
      autoSort: autoSort,
      gameFormat: gameFormat,
    );
  }

  List<List<T>> _getCombinations<T>(List<T> list, int k) {
    final result = <List<T>>[];

    void backtrack(List<T> combination, int start) {
      if (combination.length == k) {
        result.add(List.from(combination));
        return;
      }
      for (var i = start; i < list.length; i++) {
        combination.add(list[i]);
        backtrack(combination, i + 1);
        combination.removeLast();
      }
    }

    backtrack([], 0);
    return result;
  }

  @override
  Widget build(BuildContext context) {
    final String title =
        widget.tournamentType == TournamentType.mixer
            ? 'New Mixer Tournament'
            : 'New Team Tournament';

    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: SingleChildScrollView(
        child: Center(
          child: Container(
            constraints: const BoxConstraints(maxWidth: 500),
            padding: const EdgeInsets.all(AppTheme.spacingMedium),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(AppTheme.spacingLarge),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Number of Players', style: AppTheme.labelText),
                    const SizedBox(height: AppTheme.spacingSmall),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppTheme.spacingMedium,
                        vertical: AppTheme.spacingSmall,
                      ),
                      decoration: BoxDecoration(
                        color: AppTheme.surfaceDark,
                        borderRadius: BorderRadius.circular(
                          AppTheme.borderRadiusSmall,
                        ),
                        border: Border.all(
                          color: AppTheme.borderGray,
                          width: AppTheme.borderWidthThin,
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          IconButton(
                            onPressed: _decrementPlayers,
                            icon: const Icon(Icons.remove_circle_outline),
                            color:
                                playerCount > 4
                                    ? AppTheme.primaryTeal
                                    : AppTheme.textSecondary,
                            iconSize: 32,
                          ),
                          Text(
                            '$playerCount Players',
                            style: AppTheme.titleText.copyWith(
                              fontSize: AppTheme.fontSizeLarge,
                            ),
                          ),
                          IconButton(
                            onPressed: _incrementPlayers,
                            icon: const Icon(Icons.add_circle_outline),
                            color:
                                playerCount < 7
                                    ? AppTheme.primaryTeal
                                    : AppTheme.textSecondary,
                            iconSize: 32,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppTheme.spacingLarge),
                    const Text('Player Names', style: AppTheme.labelText),
                    const SizedBox(height: AppTheme.spacingSmall),
                    ListView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: controllers.length,
                      itemBuilder: (context, index) {
                        return Padding(
                          padding: const EdgeInsets.only(
                            bottom: AppTheme.spacingSmall,
                          ),
                          child: TextField(
                            controller: controllers[index],
                            decoration: AppTheme.inputDecoration(
                              hint: 'Player ${index + 1}',
                            ),
                            style: AppTheme.bodyText,
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: AppTheme.spacingLarge),
                    const Text('Game Format', style: AppTheme.labelText),
                    const SizedBox(height: AppTheme.spacingSmall),
                    // Game Format dropdown
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppTheme.spacingSmall,
                      ),
                      decoration: BoxDecoration(
                        color: AppTheme.cardDark,
                        borderRadius: BorderRadius.circular(
                          AppTheme.borderRadiusSmall,
                        ),
                        border: Border.all(
                          color: AppTheme.primaryTeal.withOpacity(0.3),
                          width: 1,
                        ),
                      ),
                      child: DropdownButton<GameFormat>(
                        value: selectedGameFormat,
                        isExpanded: true,
                        underline: const SizedBox(),
                        dropdownColor: AppTheme.cardDark,
                        style: AppTheme.bodyText,
                        items:
                            GameFormat.values.map((format) {
                              return DropdownMenuItem(
                                value: format,
                                child: Text(
                                  getGameFormatDisplayName(format),
                                  style: AppTheme.bodyText,
                                ),
                              );
                            }).toList(),
                        onChanged: (value) {
                          setState(() {
                            selectedGameFormat = value!;
                          });
                        },
                      ),
                    ),
                    const SizedBox(height: AppTheme.spacingLarge),
                    // Allow guests to edit checkbox
                    Card(
                      color: AppTheme.cardDark,
                      margin: EdgeInsets.zero,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(
                          AppTheme.borderRadiusSmall,
                        ),
                        side: BorderSide(
                          color: AppTheme.primaryTeal.withOpacity(0.3),
                          width: 1,
                        ),
                      ),
                      child: CheckboxListTile(
                        title: const Text(
                          'Automatically reorder sets for optimal balance',
                          style: AppTheme.bodyText,
                          overflow: TextOverflow.visible,
                          softWrap: true,
                        ),
                        value: autoSortSets,
                        onChanged: (value) {
                          setState(() {
                            autoSortSets = value ?? true;
                          });
                        },
                        activeColor: AppTheme.primaryTeal,
                        checkColor: AppTheme.backgroundDark,
                      ),
                    ),
                    const SizedBox(height: AppTheme.spacingSmall),
                    // Online tournament container with guest permissions
                    Card(
                      color: AppTheme.cardDark,
                      margin: EdgeInsets.zero,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(
                          AppTheme.borderRadiusSmall,
                        ),
                        side: BorderSide(
                          color: AppTheme.primaryTeal.withOpacity(0.3),
                          width: 1,
                        ),
                      ),
                      child: Column(
                        children: [
                          CheckboxListTile(
                            title: const Text(
                              'Create as online tournament',
                              style: AppTheme.bodyText,
                              overflow: TextOverflow.visible,
                              softWrap: true,
                            ),
                            subtitle: const Text(
                              'Enable sharing with game code and real-time sync',
                              style: AppTheme.smallText,
                              overflow: TextOverflow.visible,
                              softWrap: true,
                            ),
                            value: createOnline,
                            onChanged: (value) {
                              setState(() {
                                createOnline = value ?? false;
                              });
                            },
                            activeColor: AppTheme.primaryTeal,
                            checkColor: AppTheme.backgroundDark,
                          ),

                          // Access Mode Selection (conditional - only for online)
                          if (createOnline) ...[
                            // Divider line
                            Container(
                              height: 1,
                              margin: const EdgeInsets.symmetric(
                                horizontal: 16,
                              ),
                              color: AppTheme.borderGray.withOpacity(0.3),
                            ),
                            Padding(
                              padding: const EdgeInsets.all(16.0),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Editor Password (Optional)',
                                    style: AppTheme.titleText,
                                  ),
                                  const SizedBox(height: 8),
                                  const Text(
                                    'Leave empty: Everyone joins as editor\nSet password: Guests need password to edit, otherwise they join as viewer',
                                    style: AppTheme.smallText,
                                  ),
                                  const SizedBox(height: 12),
                                  TextField(
                                    controller: _editorPasswordController,
                                    decoration: const InputDecoration(
                                      labelText: 'Password',
                                      hintText: 'Optional - for editor access',
                                      border: OutlineInputBorder(),
                                      prefixIcon: Icon(Icons.lock_outline),
                                    ),
                                    obscureText: true,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: AppTheme.spacingLarge),
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton(
                            onPressed: () => Navigator.pop(context),
                            style: AppTheme.secondaryButton(),
                            child: const Text('Back'),
                          ),
                        ),
                        const SizedBox(width: AppTheme.spacingMedium),
                        Expanded(
                          flex: 2,
                          child: ElevatedButton(
                            onPressed:
                                widget.tournamentType == TournamentType.mixer
                                    ? _startTournament
                                    : () {
                                      ScaffoldMessenger.of(
                                        context,
                                      ).showSnackBar(
                                        const SnackBar(
                                          content: Text(
                                            'Team Tournament coming soon!',
                                          ),
                                          backgroundColor:
                                              AppTheme.warningAmber,
                                          duration: Duration(seconds: 2),
                                        ),
                                      );
                                    },
                            style: AppTheme.primaryButton(),
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                widget.tournamentType == TournamentType.mixer
                                    ? 'Start Tournament'
                                    : 'Coming Soon',
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
