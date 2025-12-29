import 'dart:async';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../app_theme.dart';
import 'join_tournament_screen.dart';
import 'tournament_history_screen.dart';
import 'settings_screen.dart';
import 'team_tournament_setup_screen.dart';
import '../services/auth_service.dart';
import '../services/session_management_service.dart';
import 'mixer_setup_screen.dart';
import '../models/mixer_tournament_models.dart';
import 'package:provider/provider.dart';
import '../providers/pro_provider.dart';
import '../models/sponsor_model.dart';
import '../services/sponsor_service.dart';
import 'sponsor_management_screen.dart';
import 'sponsor_detail_screen.dart';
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

    final result = await _authService.validateSession();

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
          // Pro icon button
          Consumer<ProProvider>(
            builder: (context, proProvider, _) {
              return IconButton(
                icon: Icon(
                  Icons.stars_rounded,
                  color:
                      proProvider.isPro || proProvider.isAdmin
                          ? AppTheme.primaryTeal
                          : AppTheme.textSecondary,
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
                                      : AppTheme.borderGray,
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
                Icon(icon, size: 26, color: AppTheme.textLight),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    label,
                    style: const TextStyle(
                      color: AppTheme.textLight,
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

  void _showAccountMenu() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder:
          (context) => Container(
            decoration: BoxDecoration(
              color: AppTheme.getCard(context),
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(20),
              ),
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
                        color: AppTheme.getTextSecondary(
                          context,
                        ).withOpacity(0.3),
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
                            color: AppTheme.textLight,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      title: Text(
                        _authService.currentUserName ?? 'User',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: AppTheme.getTextPrimary(context),
                        ),
                      ),
                      subtitle: Text(
                        _authService.currentUserEmail ?? '',
                        style: TextStyle(
                          color: AppTheme.getTextSecondary(context),
                          fontSize: 12,
                        ),
                      ),
                    ),
                    Divider(color: AppTheme.getBorder(context)),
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

  Future<void> _handleForgotPassword() async {
    final email = _emailController.text.trim();
    if (email.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter your email address to reset password'),
          backgroundColor: AppTheme.warningAmber,
        ),
      );
      return;
    }

    try {
      await _authService.sendPasswordResetEmail(email);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Password reset email sent! Check your inbox.'),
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
    }
  }

  @override
  Widget build(BuildContext context) {
    final screenHeight = MediaQuery.of(context).size.height;

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 450,
          maxHeight: screenHeight * 0.85, // Max 85% of screen height
        ),
        child: Container(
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
                        colors: [
                          AppTheme.primaryTeal,
                          AppTheme.primaryTealDark,
                        ],
                      ),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.person,
                      size: 40,
                      color: AppTheme.textLight,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    _isSignUp ? 'Create Account' : 'Welcome Back',
                    style: AppTheme.heroText.copyWith(
                      color: AppTheme.getTextPrimary(context),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _isSignUp
                        ? 'Join the Padel community'
                        : 'Sign in to continue',
                    style: TextStyle(
                      color: AppTheme.getTextSecondary(context),
                      fontSize: 16,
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
                  if (!_isSignUp)
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: _handleForgotPassword,
                        child: Text(
                          'Forgot Password?',
                          style: TextStyle(
                            color: AppTheme.primaryTeal.withOpacity(0.8),
                            fontSize: 14,
                          ),
                        ),
                      ),
                    )
                  else
                    const SizedBox(height: 24),

                  // Submit button
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton(
                      onPressed: _isLoading ? null : _submit,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.primaryTeal,
                        foregroundColor: AppTheme.textLight,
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
                                  color: AppTheme.textLight,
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
      style: TextStyle(color: AppTheme.getTextPrimary(context)),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: TextStyle(color: AppTheme.getTextSecondary(context)),
        prefixIcon: Icon(icon, color: AppTheme.primaryTeal),
        suffixIcon: suffixIcon,
        filled: true,
        fillColor: AppTheme.getSurface(context),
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
