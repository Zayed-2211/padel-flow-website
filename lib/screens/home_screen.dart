import 'dart:async';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import '../app_theme.dart';
import 'join_tournament_screen.dart';
import 'tournament_history_screen.dart';
import 'settings_screen.dart';
import 'team_tournament_setup_screen.dart';
import '../widgets/gradient_dialog.dart';
import '../services/auth_service.dart';
import '../services/session_management_service.dart';
import '../utils/error_handling_utils.dart';
import 'mixer_setup_screen.dart';
import '../models/mixer_tournament_models.dart';
import 'package:provider/provider.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import '../providers/pro_provider.dart';
import '../models/sponsor_model.dart';
import '../services/sponsor_service.dart';
import 'sponsor_management_screen.dart';
import 'sponsor_detail_screen.dart';
import 'group_detail_screen.dart';
import 'profile_screen.dart';
import 'pro_details_screen.dart';
import '../widgets/subscription/pro_info_dialog.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with WidgetsBindingObserver {
  final AuthService _authService = AuthService();
  final SponsorService _sponsorService = SponsorService();
  final PageController _sponsorPageController = PageController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // Check session validity on startup
    _validateSession();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _sponsorPageController.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Validate session when app comes back to foreground
    if (state == AppLifecycleState.resumed) {
      _validateSession();
    }
  }

  Future<void> _validateSession() async {
    if (!_authService.isSignedIn) return;

    final proProvider = Provider.of<ProProvider>(context, listen: false);
    final result = await _authService.validateSession(
      proProvider.getMaxDevices(),
    );

    if (result == SessionValidationResult.invalidatedByAnotherDevice) {
      // Force logout and show message
      await _authService.forceLogout();
      if (mounted) {
        _showSessionInvalidatedDialog();
      }
    }
  }

  void _showSessionInvalidatedDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder:
          (context) => AlertDialog(
            backgroundColor: AppTheme.getCard(context),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppTheme.borderRadiusMedium),
            ),
            title: Row(
              children: [
                Icon(Icons.devices, color: AppTheme.warningAmber),
                const SizedBox(width: 8),
                const Flexible(
                  child: Text('Signed Out', style: AppTheme.titleText),
                ),
              ],
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Your account was signed in on another device.',
                  style: TextStyle(color: AppTheme.getTextPrimary(context)),
                ),
                const SizedBox(height: 12),
                Text(
                  'For security reasons, only one active session is allowed per account. Please sign in again if you want to use this device.',
                  style: TextStyle(
                    color: AppTheme.getTextSecondary(context),
                    fontSize: 13,
                  ),
                ),
              ],
            ),
            actions: [
              ElevatedButton(
                onPressed: () {
                  Navigator.pop(context);
                  setState(() {}); // Refresh UI
                },
                style: AppTheme.primaryButton(),
                child: const Text('OK'),
              ),
            ],
          ),
    );
  }

  void _showLoginDialog() {
    showDialog(context: context, builder: (context) => const _LoginDialog());
  }

  Future<void> _handleSignOut() async {
    try {
      await _authService.signOut();
      if (mounted) {
        AppTheme.showSuccess(context, 'Signed out successfully');
        setState(() {}); // Refresh UI
      }
    } catch (e) {
      if (mounted) {
        AppTheme.showError(context, 'Sign out failed: $e');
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
          // Pro icon button
          Consumer<ProProvider>(
            builder: (context, proProvider, _) {
              return IconButton(
                icon: const FaIcon(
                  FontAwesomeIcons.crown,
                  color: AppTheme.premiumGold,
                  size: 22,
                ),
                onPressed: () {
                  if (proProvider.isPro || proProvider.isAdmin) {
                    // Navigate to Pro details page
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const ProDetailsScreen(),
                      ),
                    );
                  } else {
                    // Show Pro info dialog for free users
                    ProInfoDialog.show(context);
                  }
                },
                tooltip:
                    proProvider.isPro || proProvider.isAdmin
                        ? 'Pro Subscription'
                        : 'Upgrade to Pro',
              );
            },
          ),
          // Settings button
          IconButton(
            icon: Icon(
              Icons.settings,
              color: AppTheme.getTextSecondary(context),
            ),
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
                    color: AppTheme.getCard(context),
                    borderRadius: BorderRadius.circular(
                      AppTheme.borderRadiusLarge,
                    ),
                    border: Border.all(
                      color: AppTheme.getBorder(context),
                      width: 1,
                    ),
                  ),
                  padding: const EdgeInsets.all(AppTheme.spacingMedium),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Mixer Tournament Button - visible to all users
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
                                    (context) => const MixerSetupScreen(
                                      tournamentType: TournamentType.mixer,
                                    ),
                              ),
                            ),
                      ),
                      const SizedBox(height: AppTheme.spacingMedium),

                      // Team Tournament Button - Pro/Admin only
                      Consumer<ProProvider>(
                        builder: (context, proProvider, _) {
                          if (!proProvider.isPro && !proProvider.isAdmin) {
                            return const SizedBox.shrink();
                          }
                          return Column(
                            children: [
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
                            ],
                          );
                        },
                      ),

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
                                    (context) => const JoinTournamentScreen(),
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
                                        const TournamentHistoryScreen(),
                              ),
                            ),
                      ),

                      // Admin: Manage Sponsors Button
                      Consumer<ProProvider>(
                        builder: (context, proProvider, _) {
                          if (!proProvider.isAdmin)
                            return const SizedBox.shrink();
                          return Column(
                            children: [
                              const SizedBox(height: AppTheme.spacingMedium),
                              _buildActionTile(
                                icon: Icons.campaign,
                                label: 'Manage Sponsors',
                                gradientStart: const Color(0xFFE53935),
                                gradientEnd: const Color(0xFFC62828),
                                onTap:
                                    () => Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder:
                                            (context) =>
                                                const SponsorManagementScreen(),
                                      ),
                                    ),
                              ),
                            ],
                          );
                        },
                      ),
                    ],
                  ),
                ),

                // Sponsors Section
                const SizedBox(height: AppTheme.spacingLarge),
                _buildSponsorsSection(),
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
                                : AppTheme.getSurface(context),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Icon(
                        isSignedIn ? Icons.person : Icons.login,
                        color:
                            isSignedIn
                                ? AppTheme.primaryTeal
                                : AppTheme.getTextSecondary(context),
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
                                      ? AppTheme.getTextPrimary(context)
                                      : AppTheme.getTextSecondary(context),
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              shadows: [
                                Shadow(
                                  offset: Offset(0, 1),
                                  blurRadius: 2,
                                  color: Colors.black.withOpacity(0.3),
                                ),
                              ],
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          // Pro/Admin Badge - below the name
                          if (isSignedIn)
                            Consumer<ProProvider>(
                              builder: (context, proProvider, _) {
                                if (proProvider.isAdmin) {
                                  return Container(
                                    margin: const EdgeInsets.only(top: 2),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 6,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      gradient: const LinearGradient(
                                        colors: [
                                          Color(0xFFFFD700),
                                          Color(0xFFFFA500),
                                        ],
                                      ),
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    child: const Text(
                                      'ADMIN',
                                      style: TextStyle(
                                        color: Colors.black,
                                        fontSize: 9,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  );
                                } else if (proProvider.isPro) {
                                  return Container(
                                    margin: const EdgeInsets.only(top: 2),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 6,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppTheme.primaryTeal,
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    child: const Text(
                                      'PRO',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 9,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  );
                                }
                                return const SizedBox.shrink();
                              },
                            ),
                        ],
                      ),
                    ),
                    Icon(
                      Icons.arrow_drop_down,
                      color: AppTheme.getTextSecondary(context),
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

  Widget _buildSponsorsSection() {
    return StreamBuilder<List<Sponsor>>(
      // Force fresh stream on each build by using getActiveSponsors()
      stream: _sponsorService.getActiveSponsors(),
      builder: (context, snapshot) {
        // Handle errors - show a reload button
        if (snapshot.hasError) {
          return Container(
            decoration: BoxDecoration(
              color: AppTheme.getCard(context),
              borderRadius: BorderRadius.circular(AppTheme.borderRadiusMedium),
              border: Border.all(color: AppTheme.getBorder(context), width: 1),
            ),
            padding: const EdgeInsets.all(AppTheme.spacingMedium),
            child: Column(
              children: [
                Row(
                  children: [
                    Icon(Icons.campaign, color: AppTheme.primaryTeal, size: 20),
                    const SizedBox(width: 8),
                    Text(
                      'Our Sponsors',
                      style: TextStyle(
                        color: AppTheme.getTextPrimary(context),
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppTheme.spacingLarge),
                Text(
                  'Could not load sponsors',
                  style: TextStyle(color: AppTheme.getTextSecondary(context)),
                ),
                const SizedBox(height: 8),
                TextButton.icon(
                  onPressed: () => setState(() {}), // Force rebuild
                  icon: const Icon(Icons.refresh, size: 16),
                  label: const Text('Retry'),
                  style: TextButton.styleFrom(
                    foregroundColor: AppTheme.primaryTeal,
                  ),
                ),
              ],
            ),
          );
        }

        // Show loading indicator while waiting for data
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Container(
            decoration: BoxDecoration(
              color: AppTheme.getCard(context),
              borderRadius: BorderRadius.circular(AppTheme.borderRadiusMedium),
              border: Border.all(color: AppTheme.getBorder(context), width: 1),
            ),
            padding: const EdgeInsets.all(AppTheme.spacingMedium),
            child: Column(
              children: [
                Row(
                  children: [
                    Icon(Icons.campaign, color: AppTheme.primaryTeal, size: 20),
                    const SizedBox(width: 8),
                    Text(
                      'Our Sponsors',
                      style: TextStyle(
                        color: AppTheme.getTextPrimary(context),
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppTheme.spacingLarge),
                const SizedBox(
                  height: 40,
                  child: Center(
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                ),
              ],
            ),
          );
        }

        final sponsors = snapshot.data ?? [];

        return Container(
          decoration: BoxDecoration(
            color: AppTheme.getCard(context),
            borderRadius: BorderRadius.circular(AppTheme.borderRadiusMedium),
            border: Border.all(color: AppTheme.getBorder(context), width: 1),
          ),
          padding: const EdgeInsets.all(AppTheme.spacingMedium),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.campaign, color: AppTheme.primaryTeal, size: 20),
                  const SizedBox(width: 8),
                  Text(
                    'Our Sponsors',
                    style: TextStyle(
                      color: AppTheme.getTextPrimary(context),
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppTheme.spacingMedium),

              if (sponsors.isEmpty)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(AppTheme.spacingLarge),
                  child: Text(
                    'No current active sponsors',
                    style: TextStyle(
                      color: AppTheme.getTextSecondary(context),
                      fontSize: 14,
                    ),
                    textAlign: TextAlign.center,
                  ),
                )
              else
                _SponsorCarousel(
                  key: const ValueKey('sponsor_carousel'),
                  sponsors: sponsors,
                  pageController: _sponsorPageController,
                  onSponsorTap:
                      (sponsor) => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder:
                              (context) =>
                                  SponsorDetailScreen(sponsor: sponsor),
                        ),
                      ),
                ),

              // Page Indicators (dots) - uses AnimatedBuilder to avoid setState
              if (sponsors.length > 1)
                AnimatedBuilder(
                  animation: _sponsorPageController,
                  builder: (context, _) {
                    final currentPage =
                        _sponsorPageController.hasClients
                            ? (_sponsorPageController.page?.round() ?? 0)
                            : 0;
                    return Padding(
                      padding: const EdgeInsets.only(
                        top: AppTheme.spacingSmall,
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: List.generate(sponsors.length, (index) {
                          final isActive = index == currentPage;
                          return Container(
                            width: isActive ? 24 : 8,
                            height: 8,
                            margin: const EdgeInsets.symmetric(horizontal: 3),
                            decoration: BoxDecoration(
                              color:
                                  isActive
                                      ? AppTheme.primaryTeal
                                      : AppTheme.getBorder(context),
                              borderRadius: BorderRadius.circular(4),
                            ),
                          );
                        }),
                      ),
                    );
                  },
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildSponsorCard(Sponsor sponsor) {
    return GestureDetector(
      onTap:
          () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => SponsorDetailScreen(sponsor: sponsor),
            ),
          ),
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 4),
        padding: const EdgeInsets.all(AppTheme.spacingMedium),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              AppTheme.primaryTeal.withOpacity(0.15),
              AppTheme.primaryTeal.withOpacity(0.05),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(AppTheme.borderRadiusSmall),
          border: Border.all(color: AppTheme.primaryTeal.withOpacity(0.3)),
        ),
        child: Stack(
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  sponsor.name,
                  style: TextStyle(
                    color: AppTheme.getTextPrimary(context),
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    shadows: [
                      Shadow(
                        offset: Offset(0, 1),
                        blurRadius: 2,
                        color: Colors.black.withOpacity(0.3),
                      ),
                    ],
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Expanded(
                  child: Text(
                    sponsor.summary.length > 100
                        ? '${sponsor.summary.substring(0, 100)}...'
                        : sponsor.summary,
                    style: TextStyle(
                      color: AppTheme.getTextSecondary(context),
                      fontSize: 12,
                      height: 1.3,
                      shadows: [
                        Shadow(
                          offset: Offset(0, 1),
                          blurRadius: 2,
                          color: Colors.black.withOpacity(0.2),
                        ),
                      ],
                    ),
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            // Promo code badge
            if (sponsor.promoCode != null && sponsor.promoCode!.isNotEmpty)
              Positioned(
                top: 0,
                right: 0,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: AppTheme.primaryTeal,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.local_offer, color: Colors.white, size: 10),
                      SizedBox(width: 2),
                      Text(
                        'PROMO',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 9,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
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
                Icon(icon, size: 26, color: Colors.white),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    label,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      shadows: [
                        Shadow(
                          offset: Offset(0, 1),
                          blurRadius: 3,
                          color: Colors.black38,
                        ),
                      ],
                    ),
                  ),
                ),
                Icon(Icons.arrow_forward_ios, size: 16, color: Colors.white70),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showAccountMenu() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const ProfileScreen()),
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
  final AuthService _authService = AuthService();
  bool _isSignUp = false;
  bool _isLoading = false;
  bool _obscurePassword = true;
  String _selectedGender = 'Male';
  DateTime? _birthdate;

  @override
  void initState() {
    super.initState();
    _emailController = TextEditingController();
    _passwordController = TextEditingController();
    _nameController = TextEditingController();
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_isLoading) return;

    // Validation
    if (_emailController.text.trim().isEmpty ||
        _passwordController.text.isEmpty) {
      AppTheme.showError(context, 'Please fill in all required fields');
      return;
    }

    if (_isSignUp && _nameController.text.trim().isEmpty) {
      AppTheme.showError(context, 'Please enter your name');
      return;
    }

    setState(() => _isLoading = true);

    try {
      if (_isSignUp) {
        await _authService.signUpWithEmail(
          _emailController.text.trim(),
          _passwordController.text,
          _nameController.text.trim(),
          birthdate: _birthdate,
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
        AppTheme.showSuccess(
          context,
          'Welcome, ${_authService.currentUserName ?? _authService.currentUserEmail}!',
        );
      }
    } catch (e) {
      if (mounted) {
        String errorMessage = e.toString();
        if (e is FirebaseAuthException) {
          errorMessage = ErrorHandlingUtils.getFriendlyAuthError(e.code);
        } else {
          errorMessage = ErrorHandlingUtils.getFriendlyAuthError(errorMessage);
        }

        AppTheme.showError(context, errorMessage);
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _handleForgotPassword() async {
    final email = _emailController.text.trim();
    if (email.isEmpty) {
      AppTheme.showInfo(
        context,
        'Please enter your email address to reset password',
      );
      return;
    }

    try {
      await _authService.sendPasswordResetEmail(email);
      if (mounted) {
        AppTheme.showSuccess(
          context,
          'Password reset email sent! Check your inbox.',
        );
      }
    } catch (e) {
      if (mounted) {
        AppTheme.showError(context, 'Error: ${e.toString()}');
      }
    }
  }

  Future<void> _handleGoogleSignIn() async {
    if (_isLoading) return;

    setState(() => _isLoading = true);

    try {
      final result = await _authService.signInWithGoogle();

      if (!mounted) return;

      if (!result.success) {
        if (result.errorMessage != 'Sign-in cancelled') {
          AppTheme.showError(
            context,
            ErrorHandlingUtils.getFriendlyGoogleError(
              result.errorMessage ?? 'Unknown error',
            ),
          );
        }
        setState(() => _isLoading = false);
        return;
      }

      if (result.isNewUser) {
        // Close login dialog and show profile completion dialog
        Navigator.pop(context);

        // ignore: use_build_context_synchronously
        final profileCompleted = await showDialog<bool>(
          context: context,
          barrierDismissible: false,
          builder:
              (context) => _ProfileCompletionDialog(
                initialName: _authService.currentUser?.displayName ?? '',
              ),
        );

        if (profileCompleted == true && mounted) {
          AppTheme.showSuccess(
            context,
            'Welcome, ${_authService.currentUserName ?? _authService.currentUserEmail}!',
          );
        }
      } else {
        // Existing user - close dialog
        Navigator.pop(context);
        AppTheme.showSuccess(
          context,
          'Welcome back, ${_authService.currentUserName ?? _authService.currentUserEmail}!',
        );
      }
    } catch (e) {
      if (mounted) {
        AppTheme.showError(context, 'Error: ${e.toString()}');
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final mediaQuery = MediaQuery.of(context);
    final keyboardHeight = mediaQuery.viewInsets.bottom;

    // Adaptive padding when keyboard is visible
    final verticalPadding = keyboardHeight > 0 ? 8.0 : 24.0;

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: EdgeInsets.symmetric(
        horizontal: 16,
        vertical: verticalPadding,
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          return Container(
            constraints: BoxConstraints(
              maxWidth: 450,
              maxHeight: constraints.maxHeight,
            ),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors:
                    AppTheme.isDark(context)
                        ? [AppTheme.cardDark, AppTheme.surfaceDark]
                        : [AppTheme.surfaceLight, AppTheme.cardLight],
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
            child: ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                child: Padding(
                  padding: const EdgeInsets.all(20.0),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Compact Header
                      const SizedBox(height: 8),
                      Text(
                        _isSignUp ? 'Create Account' : 'Welcome Back',
                        style: TextStyle(
                          color: AppTheme.getTextPrimary(context),
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _isSignUp
                            ? 'Join the Padel community'
                            : 'Sign in to continue',
                        style: TextStyle(
                          color: AppTheme.getTextSecondary(context),
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Google Sign-In Button (at top)
                      SizedBox(
                        width: double.infinity,
                        height: 50,
                        child: ElevatedButton(
                          onPressed: _isLoading ? null : _handleGoogleSignIn,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppTheme.primaryTeal,
                            foregroundColor: Colors.white,
                            elevation: 0,
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                              side: BorderSide(
                                color: Colors.white.withOpacity(0.2),
                                width: 1,
                              ),
                            ),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const FaIcon(
                                FontAwesomeIcons.google,
                                size: 20,
                                color: Colors.white,
                              ),
                              const SizedBox(width: 12),
                              const Flexible(
                                child: Text(
                                  'Sign in with Google',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
                                    letterSpacing: 0.5,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),

                      const SizedBox(height: 16),

                      // Divider with "or"
                      Row(
                        children: [
                          Expanded(
                            child: Divider(color: AppTheme.getBorder(context)),
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            child: Text(
                              'or',
                              style: TextStyle(
                                color: AppTheme.getTextSecondary(context),
                                fontSize: 13,
                              ),
                            ),
                          ),
                          Expanded(
                            child: Divider(color: AppTheme.getBorder(context)),
                          ),
                        ],
                      ),

                      const SizedBox(height: 16),

                      // Form fields
                      if (_isSignUp) ...[
                        _buildTextField(
                          controller: _nameController,
                          label: 'Full Name',
                          icon: Icons.person_outline,
                          textCapitalization: TextCapitalization.words,
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: InkWell(
                                onTap: () async {
                                  final picked = await showDatePicker(
                                    context: context,
                                    initialDate: DateTime(2000),
                                    firstDate: DateTime(1900),
                                    lastDate: DateTime.now(),
                                    builder: (context, child) {
                                      return Theme(
                                        data:
                                            AppTheme.isDark(context)
                                                ? ThemeData.dark()
                                                : ThemeData.light(),
                                        child: child!,
                                      );
                                    },
                                  );
                                  if (picked != null) {
                                    setState(() => _birthdate = picked);
                                  }
                                },
                                child: Container(
                                  height: 56, // Match standard input height
                                  decoration: BoxDecoration(
                                    color: AppTheme.getSurface(context),
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: AppTheme.primaryTeal.withOpacity(
                                        0.3,
                                      ),
                                      width: 1,
                                    ),
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                  ),
                                  child: Row(
                                    children: [
                                      Icon(
                                        Icons.cake_outlined,
                                        color: AppTheme.primaryTeal.withOpacity(
                                          0.8,
                                        ),
                                        size: 20,
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Text(
                                          _birthdate != null
                                              ? DateFormat(
                                                'MMM d, yyyy',
                                              ).format(_birthdate!)
                                              : 'Birthdate',
                                          style: TextStyle(
                                            color:
                                                _birthdate != null
                                                    ? AppTheme.getTextPrimary(
                                                      context,
                                                    )
                                                    : AppTheme.getTextSecondary(
                                                      context,
                                                    ),
                                            fontSize: 15,
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(child: _buildGenderDropdown()),
                          ],
                        ),
                        const SizedBox(height: 12),
                      ],
                      _buildTextField(
                        controller: _emailController,
                        label: 'Email',
                        icon: Icons.email_outlined,
                        keyboardType: TextInputType.emailAddress,
                      ),
                      const SizedBox(height: 12),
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
                            color: AppTheme.getTextSecondary(context),
                          ),
                          onPressed:
                              () => setState(
                                () => _obscurePassword = !_obscurePassword,
                              ),
                        ),
                      ),
                      if (!_isSignUp)
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton(
                            onPressed: _handleForgotPassword,
                            child: Text(
                              'Forgot Password?',
                              style: TextStyle(
                                color: AppTheme.primaryTeal.withOpacity(0.8),
                                fontSize: 13,
                              ),
                            ),
                          ),
                        )
                      else
                        const SizedBox(height: 16),

                      // Submit button
                      SizedBox(
                        width: double.infinity,
                        height: 50,
                        child: ElevatedButton(
                          onPressed: _isLoading ? null : _submit,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppTheme.primaryTeal,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                              side: BorderSide(
                                color: Colors.white.withOpacity(0.2),
                                width: 1,
                              ),
                            ),
                            elevation: 0,
                          ),
                          child:
                              _isLoading
                                  ? const SizedBox(
                                    width: 20,
                                    height: 20,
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
                                      letterSpacing: 0.5,
                                    ),
                                  ),
                        ),
                      ),
                      const SizedBox(height: 12),

                      // Toggle sign up/sign in
                      TextButton(
                        onPressed: () => setState(() => _isSignUp = !_isSignUp),
                        child: Text(
                          _isSignUp
                              ? 'Already have an account? Sign In'
                              : 'Don\'t have an account? Sign Up',
                          style: TextStyle(
                            color: AppTheme.getPrimary(context),
                            fontSize: 14,
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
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
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: TextField(
        controller: controller,
        obscureText: obscureText,
        keyboardType: keyboardType,
        textCapitalization: textCapitalization,
        style: TextStyle(
          color: AppTheme.getTextPrimary(context),
          fontSize: 15, // Slightly larger input text
        ),
        decoration: InputDecoration(
          labelText: label,
          labelStyle: TextStyle(
            color: AppTheme.getTextSecondary(context),
            fontSize: 14,
          ),
          prefixIcon: Icon(
            icon,
            color: AppTheme.primaryTeal.withOpacity(0.8),
            size: 20,
          ),
          suffixIcon: suffixIcon,
          filled: true,
          fillColor: AppTheme.getSurface(context),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 14,
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(
              color: AppTheme.primaryTeal.withOpacity(0.3),
              width: 1,
            ),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(
              color: AppTheme.primaryTeal.withOpacity(0.3),
              width: 1,
            ),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: AppTheme.primaryTeal, width: 2),
          ),
        ),
      ),
    );
  }

  Widget _buildGenderDropdown() {
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.getSurface(context),
        borderRadius: BorderRadius.circular(12),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: _selectedGender,
          isExpanded: true,
          icon: const Icon(Icons.arrow_drop_down, color: AppTheme.primaryTeal),
          dropdownColor: AppTheme.getSurface(context),
          style: TextStyle(color: AppTheme.getTextPrimary(context)),
          items:
              ['Male', 'Female', 'Prefer not to say'].map((String value) {
                IconData icon;
                switch (value) {
                  case 'Male':
                    icon = Icons.male;
                    break;
                  case 'Female':
                    icon = Icons.female;
                    break;
                  default:
                    icon = Icons.person_outline;
                }
                return DropdownMenuItem<String>(
                  value: value,
                  child: Row(
                    children: [
                      Icon(icon, color: AppTheme.primaryTeal, size: 20),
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

/// Profile Completion Dialog for Google Sign-In users
class _ProfileCompletionDialog extends StatefulWidget {
  final String initialName;

  const _ProfileCompletionDialog({required this.initialName});

  @override
  State<_ProfileCompletionDialog> createState() =>
      _ProfileCompletionDialogState();
}

class _ProfileCompletionDialogState extends State<_ProfileCompletionDialog> {
  late final TextEditingController _nameController;
  final AuthService _authService = AuthService();
  String _selectedGender = 'Prefer not to say';
  bool _isLoading = false;
  DateTime? _birthdate;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.initialName);
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_nameController.text.trim().isEmpty) {
      AppTheme.showError(context, 'Please enter your name');
      return;
    }

    setState(() => _isLoading = true);

    try {
      final success = await _authService.completeGoogleSignUpProfile(
        displayName: _nameController.text.trim(),
        birthdate: _birthdate,
        gender: _selectedGender,
      );

      if (mounted) {
        Navigator.pop(context, success);
      }
    } catch (e) {
      if (mounted) {
        AppTheme.showError(context, 'Error: ${e.toString()}');
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return GradientDialog(
      title: 'Complete Your Profile',
      subtitle: 'Tell us a bit about yourself',
      maxWidth: 450,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Name Field (required)
          TextField(
            controller: _nameController,
            textCapitalization: TextCapitalization.words,
            style: TextStyle(color: AppTheme.getTextPrimary(context)),
            decoration: InputDecoration(
              labelText: 'Full Name *',
              labelStyle: TextStyle(
                color: AppTheme.getTextSecondary(context),
                fontSize: 14,
              ),
              prefixIcon: const Icon(
                Icons.person_outline,
                color: AppTheme.primaryTeal,
              ),
              filled: true,
              fillColor: AppTheme.getSurface(context),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(
                  color: AppTheme.primaryTeal,
                  width: 2,
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),

          // Birthdate Picker
          InkWell(
            onTap: () async {
              final picked = await showDatePicker(
                context: context,
                initialDate: DateTime(2000),
                firstDate: DateTime(1900),
                lastDate: DateTime.now(),
                builder: (context, child) {
                  return Theme(
                    data:
                        AppTheme.isDark(context)
                            ? ThemeData.dark()
                            : ThemeData.light(),
                    child: child!,
                  );
                },
              );
              if (picked != null) {
                setState(() => _birthdate = picked);
              }
            },
            child: Container(
              height: 56, // Match standard input height
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                color: AppTheme.getSurface(context),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  const Icon(Icons.cake_outlined, color: AppTheme.primaryTeal),
                  const SizedBox(width: 12),
                  Text(
                    _birthdate != null
                        ? DateFormat('MMM d, yyyy').format(_birthdate!)
                        : 'Birthdate (Optional)',
                    style: TextStyle(
                      color:
                          _birthdate != null
                              ? AppTheme.getTextPrimary(context)
                              : AppTheme.getTextSecondary(context),
                      fontSize: 16,
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 12),

          // Gender Dropdown
          Container(
            height: 56, // Match standard input height
            decoration: BoxDecoration(
              color: AppTheme.getSurface(context),
              borderRadius: BorderRadius.circular(12),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                value: _selectedGender,
                isExpanded: true,
                icon: const Icon(
                  Icons.arrow_drop_down,
                  color: AppTheme.primaryTeal,
                ),
                dropdownColor: AppTheme.getSurface(context),
                style: TextStyle(
                  color: AppTheme.getTextPrimary(context),
                  fontSize: 14,
                ),
                items:
                    ['Male', 'Female', 'Prefer not to say'].map((String value) {
                      IconData icon;
                      switch (value) {
                        case 'Male':
                          icon = Icons.male;
                          break;
                        case 'Female':
                          icon = Icons.female;
                          break;
                        default:
                          icon = Icons.person_outline;
                      }
                      return DropdownMenuItem<String>(
                        value: value,
                        child: Row(
                          children: [
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                              ), // Align with prefix icon
                              child: Icon(
                                icon,
                                color: AppTheme.primaryTeal,
                                size: 24,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              // Use Expanded to prevent overflow
                              child: Text(
                                value,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 16, // Match text field font size
                                  color: AppTheme.getTextPrimary(context),
                                ),
                              ),
                            ),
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
          ),
          const SizedBox(height: 20),

          // Submit Button
          SizedBox(
            width: double.infinity,
            height: 48,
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
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                      : const Text(
                        'Continue',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
            ),
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}

/// Auto-scrolling sponsor carousel widget
class _SponsorCarousel extends StatefulWidget {
  final List<Sponsor> sponsors;
  final PageController pageController;
  final Function(Sponsor) onSponsorTap;

  const _SponsorCarousel({
    super.key,
    required this.sponsors,
    required this.pageController,
    required this.onSponsorTap,
  });

  @override
  State<_SponsorCarousel> createState() => _SponsorCarouselState();
}

class _SponsorCarouselState extends State<_SponsorCarousel>
    with AutomaticKeepAliveClientMixin {
  Timer? _autoScrollTimer;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _startAutoScrollTimer();
  }

  @override
  void didUpdateWidget(covariant _SponsorCarousel oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Restart timer if sponsors list changed
    if (oldWidget.sponsors.length != widget.sponsors.length) {
      _startAutoScrollTimer();
    }
  }

  @override
  void dispose() {
    _autoScrollTimer?.cancel();
    super.dispose();
  }

  void _startAutoScrollTimer() {
    _autoScrollTimer?.cancel();
    _autoScrollTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      _scrollToNextPage();
    });
  }

  void _scrollToNextPage() {
    if (!mounted || widget.sponsors.isEmpty) return;
    if (!widget.pageController.hasClients) return;

    final currentPage = widget.pageController.page?.round() ?? 0;
    final nextPage = (currentPage + 1) % widget.sponsors.length;
    widget.pageController.animateToPage(
      nextPage,
      duration: const Duration(milliseconds: 500),
      curve: Curves.easeInOut,
    );
  }

  void _onUserPageChange(int page) {
    // Restart timer when user manually swipes
    _startAutoScrollTimer();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context); // Required for AutomaticKeepAliveClientMixin
    return SizedBox(
      height: 120, // Increased height for 3 lines of summary
      child: PageView.builder(
        controller: widget.pageController,
        onPageChanged: _onUserPageChange,
        itemCount: widget.sponsors.length,
        itemBuilder: (context, index) {
          final sponsor = widget.sponsors[index];
          return GestureDetector(
            onTap: () => widget.onSponsorTap(sponsor),
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 4),
              padding: const EdgeInsets.all(AppTheme.spacingMedium),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    AppTheme.primaryTeal.withOpacity(0.15),
                    AppTheme.primaryTeal.withOpacity(0.05),
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(AppTheme.borderRadiusSmall),
                border: Border.all(
                  color: AppTheme.primaryTeal.withOpacity(0.3),
                ),
              ),
              child: Stack(
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        sponsor.name,
                        style: TextStyle(
                          color: AppTheme.getTextPrimary(context),
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      Expanded(
                        child: Text(
                          sponsor.summary.length > 100
                              ? '${sponsor.summary.substring(0, 100)}...'
                              : sponsor.summary,
                          style: TextStyle(
                            color: AppTheme.getTextSecondary(context),
                            fontSize: 12,
                            height: 1.3,
                          ),
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  // Promo code badge
                  if (sponsor.promoCode != null &&
                      sponsor.promoCode!.isNotEmpty)
                    Positioned(
                      top: 0,
                      right: 0,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: AppTheme.primaryTeal,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.local_offer,
                              color: Colors.white,
                              size: 10,
                            ),
                            SizedBox(width: 2),
                            Text(
                              'PROMO',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 9,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
