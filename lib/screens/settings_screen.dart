import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/mixer_tournament_models.dart';
import '../services/auth_service.dart';
import '../app_theme.dart';
import '../providers/theme_provider.dart';
import '../providers/pro_provider.dart';
import '../screens/pro_details_screen.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:purchases_flutter/purchases_flutter.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final AuthService _authService = AuthService();

  @override
  Widget build(BuildContext context) {
    // Watch ThemeProvider for theme changes
    final themeProvider = context.watch<ThemeProvider>();
    final proProvider = context.watch<ProProvider>();
    final isDark = themeProvider.isDarkMode(context);
    final user = FirebaseAuth.instance.currentUser;
    final isSignedIn = user != null && !user.isAnonymous;

    return Scaffold(
      appBar: AppBar(title: const Text('Settings'), elevation: 0),
      body: ListView(
        padding: const EdgeInsets.all(AppTheme.spacingMedium),
        children: [
          // Subscription Section
          if (isSignedIn) ...[
            _buildSectionHeader('Subscription'),
            const SizedBox(height: AppTheme.spacingSmall),
            _buildProSubscriptionCard(context, proProvider),
            const SizedBox(height: AppTheme.spacingLarge),
          ],

          // About Section
          _buildSectionHeader('About'),
          const SizedBox(height: AppTheme.spacingSmall),

          _buildInfoCard(
            context: context,
            icon: Icons.info_outline,
            title: 'Version',
            value: '1.0.0',
          ),

          _buildActionCard(
            context: context,
            icon: Icons.privacy_tip_outlined,
            title: 'Privacy Policy',
            subtitle: 'Read our privacy policy',
            onTap: _launchPrivacyPolicy,
          ),

          _buildInfoCard(
            context: context,
            icon: Icons.sports_tennis,
            title: 'App',
            value: 'Padel Tournament Manager',
          ),

          // Account Management Section at bottom
          if (isSignedIn) ...[
            const SizedBox(height: AppTheme.spacingLarge),
            _buildSectionHeader('Account Management'),
            const SizedBox(height: AppTheme.spacingSmall),

            _buildActionCard(
              context: context,
              icon: Icons.delete_forever,
              title: 'Delete Account',
              subtitle: 'Permanently remove your data',
              isDestructive: true,
              onTap: () => _showDeleteAccountDialog(context),
            ),
          ],
        ],
      ),
    );
  }

  void _showDeleteAccountDialog(BuildContext context) {
    final passwordController = TextEditingController();
    bool isLoading = false;
    String? errorText;

    showDialog(
      context: context,
      builder:
          (context) => StatefulBuilder(
            builder: (context, setState) {
              return AlertDialog(
                backgroundColor: AppTheme.getCard(context),
                title: Row(
                  children: [
                    const Icon(
                      Icons.warning_amber_rounded,
                      color: AppTheme.errorRed,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Delete Account',
                      style: TextStyle(color: AppTheme.getTextPrimary(context)),
                    ),
                  ],
                ),
                content: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'This action helps you comply with data privacy laws but is IRREVERSIBLE.',
                      style: TextStyle(
                        color: AppTheme.getTextPrimary(context),
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'All your data, including tournaments and match history, will be permanently deleted.',
                      style: TextStyle(
                        color: AppTheme.getTextSecondary(context),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Please enter your password to confirm:',
                      style: TextStyle(color: AppTheme.getTextPrimary(context)),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: passwordController,
                      obscureText: true,
                      style: TextStyle(color: AppTheme.getTextPrimary(context)),
                      decoration: AppTheme.inputDecoration(
                        hint: 'Password',
                        errorText: errorText,
                      ),
                    ),
                  ],
                ),
                actions: [
                  TextButton(
                    onPressed: isLoading ? null : () => Navigator.pop(context),
                    child: const Text('Cancel'),
                  ),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.errorRed,
                      foregroundColor: Colors.white,
                    ),
                    onPressed:
                        isLoading
                            ? null
                            : () async {
                              if (passwordController.text.isEmpty) {
                                setState(() => errorText = 'Password required');
                                return;
                              }

                              setState(() {
                                isLoading = true;
                                errorText = null;
                              });

                              try {
                                await _authService.deleteAccount(
                                  passwordController.text,
                                );
                                if (context.mounted) {
                                  Navigator.of(
                                    context,
                                  ).popUntil((route) => route.isFirst);
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text(
                                        'Account deleted successfully',
                                      ),
                                      backgroundColor: AppTheme.successGreen,
                                    ),
                                  );
                                }
                              } catch (e) {
                                if (context.mounted) {
                                  setState(() {
                                    isLoading = false;
                                    errorText =
                                        'Authentication failed. Check password.';
                                  });
                                }
                              }
                            },
                    child:
                        isLoading
                            ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                color: Colors.white,
                                strokeWidth: 2,
                              ),
                            )
                            : const Text('DELETE FOREVER'),
                  ),
                ],
              );
            },
          ),
    );
  }

  Widget _buildActionCard({
    required BuildContext context,
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
    bool isDestructive = false,
  }) {
    final isDark = context.read<ThemeProvider>().isDarkMode(context);

    return Card(
      margin: const EdgeInsets.only(bottom: AppTheme.spacingSmall),
      color: isDark ? AppTheme.surfaceDark : AppTheme.surfaceLight,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTheme.borderRadiusMedium),
        side: BorderSide(
          color:
              isDestructive
                  ? AppTheme.errorRed.withOpacity(0.5)
                  : (isDark ? AppTheme.borderGray : AppTheme.borderLight),
          width: 1,
        ),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppTheme.borderRadiusMedium),
        child: Padding(
          padding: const EdgeInsets.all(AppTheme.spacingMedium),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(AppTheme.spacingSmall),
                decoration: BoxDecoration(
                  color:
                      isDestructive
                          ? AppTheme.errorRed.withOpacity(0.1)
                          : (isDark ? AppTheme.cardDark : AppTheme.cardLight),
                  borderRadius: BorderRadius.circular(
                    AppTheme.borderRadiusSmall,
                  ),
                ),
                child: Icon(
                  icon,
                  color:
                      isDestructive
                          ? AppTheme.errorRed
                          : (isDark
                              ? AppTheme.textSecondary
                              : AppTheme.textSecondaryLight),
                  size: 24,
                ),
              ),
              const SizedBox(width: AppTheme.spacingMedium),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        color:
                            isDestructive
                                ? AppTheme.errorRed
                                : (isDark
                                    ? AppTheme.textPrimary
                                    : AppTheme.textPrimaryLight),
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: TextStyle(
                        color:
                            isDark
                                ? AppTheme.textSecondary
                                : AppTheme.textSecondaryLight,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.arrow_forward_ios,
                size: 16,
                color:
                    isDark
                        ? AppTheme.textSecondary
                        : AppTheme.textSecondaryLight,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(left: AppTheme.spacingSmall),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.bold,
          color: AppTheme.primaryTeal,
        ),
      ),
    );
  }

  Widget _buildInfoCard({
    required BuildContext context,
    required IconData icon,
    required String title,
    required String value,
  }) {
    final isDark = context.watch<ThemeProvider>().isDarkMode(context);

    return Card(
      margin: const EdgeInsets.only(bottom: AppTheme.spacingSmall),
      color: isDark ? AppTheme.surfaceDark : AppTheme.surfaceLight,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTheme.borderRadiusMedium),
        side: BorderSide(
          color: isDark ? AppTheme.borderGray : AppTheme.borderLight,
          width: 1,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spacingMedium),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(AppTheme.spacingSmall),
              decoration: BoxDecoration(
                color: isDark ? AppTheme.cardDark : AppTheme.cardLight,
                borderRadius: BorderRadius.circular(AppTheme.borderRadiusSmall),
              ),
              child: Icon(
                icon,
                color:
                    isDark
                        ? AppTheme.textSecondary
                        : AppTheme.textSecondaryLight,
                size: 24,
              ),
            ),
            const SizedBox(width: AppTheme.spacingMedium),
            Expanded(
              child: Text(
                title,
                style: TextStyle(
                  color:
                      isDark ? AppTheme.textPrimary : AppTheme.textPrimaryLight,
                ),
              ),
            ),
            Text(
              value,
              style: TextStyle(
                color:
                    isDark
                        ? AppTheme.textSecondary
                        : AppTheme.textSecondaryLight,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProSubscriptionCard(
    BuildContext context,
    ProProvider proProvider,
  ) {
    final isDark = context.read<ThemeProvider>().isDarkMode(context);
    final isPro = proProvider.isPro;
    final isAdmin = proProvider.isAdmin;

    if (isAdmin) {
      // Admin status card
      return Card(
        margin: const EdgeInsets.only(bottom: AppTheme.spacingSmall),
        color: isDark ? AppTheme.surfaceDark : AppTheme.surfaceLight,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTheme.borderRadiusMedium),
          side: BorderSide(
            color: AppTheme.primaryTeal.withOpacity(0.5),
            width: 2,
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(AppTheme.spacingMedium),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(AppTheme.spacingSmall),
                decoration: BoxDecoration(
                  color: AppTheme.primaryTeal.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(
                    AppTheme.borderRadiusSmall,
                  ),
                ),
                child: const Icon(
                  Icons.shield_rounded,
                  color: AppTheme.primaryTeal,
                  size: 24,
                ),
              ),
              const SizedBox(width: AppTheme.spacingMedium),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Admin Account',
                      style: TextStyle(
                        color:
                            isDark
                                ? AppTheme.textPrimary
                                : AppTheme.textPrimaryLight,
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'You have full access to all features',
                      style: TextStyle(
                        color:
                            isDark
                                ? AppTheme.textSecondary
                                : AppTheme.textSecondaryLight,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: AppTheme.primaryTeal,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Text(
                  'ADMIN',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    } else if (isPro) {
      // Pro user card with renewal info
      return FutureBuilder<CustomerInfo>(
        future: Purchases.getCustomerInfo(),
        builder: (context, snapshot) {
          String renewalText = 'Active subscription';
          if (snapshot.hasData) {
            final entitlement = snapshot.data?.entitlements.all['pro'];
            if (entitlement != null && entitlement.expirationDate != null) {
              final expiryDate = DateTime.parse(entitlement.expirationDate!);
              final daysUntilRenewal =
                  expiryDate.difference(DateTime.now()).inDays;
              if (daysUntilRenewal >= 0) {
                renewalText = 'Renews in $daysUntilRenewal days';
              }
            }
          }

          return Card(
            margin: const EdgeInsets.only(bottom: AppTheme.spacingSmall),
            color: isDark ? AppTheme.surfaceDark : AppTheme.surfaceLight,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppTheme.borderRadiusMedium),
              side: BorderSide(
                color: AppTheme.primaryTeal.withOpacity(0.5),
                width: 2,
              ),
            ),
            child: InkWell(
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const ProDetailsScreen()),
                );
              },
              borderRadius: BorderRadius.circular(AppTheme.borderRadiusMedium),
              child: Padding(
                padding: const EdgeInsets.all(AppTheme.spacingMedium),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(AppTheme.spacingSmall),
                      decoration: BoxDecoration(
                        color: AppTheme.primaryTeal.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(
                          AppTheme.borderRadiusSmall,
                        ),
                      ),
                      child: const Icon(
                        Icons.stars_rounded,
                        color: AppTheme.primaryTeal,
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: AppTheme.spacingMedium),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(
                                'Pro Subscription',
                                style: TextStyle(
                                  color:
                                      isDark
                                          ? AppTheme.textPrimary
                                          : AppTheme.textPrimaryLight,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: AppTheme.primaryTeal,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: const Text(
                                  'PRO',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 2),
                          Text(
                            renewalText,
                            style: TextStyle(
                              color:
                                  isDark
                                      ? AppTheme.textSecondary
                                      : AppTheme.textSecondaryLight,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Icon(
                      Icons.arrow_forward_ios,
                      size: 16,
                      color:
                          isDark
                              ? AppTheme.textSecondary
                              : AppTheme.textSecondaryLight,
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      );
    } else {
      // Free user - show upgrade option
      return _buildActionCard(
        context: context,
        icon: Icons.stars_rounded,
        title: 'Upgrade to Pro',
        subtitle: 'Unlock all features with monthly subscription',
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const ProDetailsScreen()),
          );
        },
      );
    }
  }

  Future<void> _launchPrivacyPolicy() async {
    final Uri url = Uri.parse('https://padel-flow.web.app/privacy_policy.html');
    try {
      if (!await launchUrl(url, mode: LaunchMode.externalApplication)) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Could not launch privacy policy')),
          );
        }
      }
    } catch (e) {
      print('Error launching privacy policy: $e');
    }
  }
}
