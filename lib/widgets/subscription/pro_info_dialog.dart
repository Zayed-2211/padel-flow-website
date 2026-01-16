import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../app_theme.dart';
import '../../providers/pro_provider.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import '../../screens/pro_details_screen.dart';

/// Quick info dialog showing Pro plan benefits
/// Can be shown anywhere in the app for quick overview
class ProInfoDialog extends StatelessWidget {
  const ProInfoDialog({super.key});

  @override
  Widget build(BuildContext context) {
    final proProvider = context.watch<ProProvider>();
    final offering = proProvider.offerings?.current;
    final package = offering?.availablePackages.firstOrNull;
    // Fallback if no internet or RevenueCat error
    final priceString = package?.storeProduct.priceString ?? '\$3.99';
    final period = ' / month';

    return Dialog(
      backgroundColor: Colors.transparent, // Transparent to show custom glow
      insetPadding: const EdgeInsets.all(16),
      child: Container(
        constraints: const BoxConstraints(maxWidth: 500), // Wider
        decoration: BoxDecoration(
          color: const Color(0xFF121212), // Deep dark background for gold contrast
          borderRadius: BorderRadius.circular(AppTheme.borderRadiusLarge),
          border: Border.all(
            color: AppTheme.premiumGold, 
            width: 2, // Golden Outline
          ),
          boxShadow: [
            // Golden Glow Effect
            BoxShadow(
              color: AppTheme.premiumGold.withOpacity(0.3),
              blurRadius: 24,
              spreadRadius: 4,
            ),
            BoxShadow(
              color: AppTheme.premiumGold.withOpacity(0.1),
              blurRadius: 40,
              spreadRadius: 10,
            ),
          ],
        ),
        padding: const EdgeInsets.all(AppTheme.spacingLarge),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Header with icon
            Container(
              padding: const EdgeInsets.all(AppTheme.spacingMedium),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    AppTheme.premiumGold.withOpacity(0.2),
                    AppTheme.premiumGold.withOpacity(0.1),
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                shape: BoxShape.circle,
                border: Border.all(
                  color: AppTheme.premiumGold.withOpacity(0.3),
                  width: 1,
                ),
              ),
              child: const FaIcon(
                FontAwesomeIcons.crown,
                size: 48,
                color: AppTheme.premiumGold,
              ),
            ),
            const SizedBox(height: AppTheme.spacingMedium),

            // Title
            Text(
              'Upgrade to Pro',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w900,
                color: AppTheme.premiumGold, 
                shadows: [
                    BoxShadow(
                      color: AppTheme.premiumGold.withOpacity(0.3),
                      blurRadius: 10,
                      spreadRadius: 1,
                    ),
                  ],
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppTheme.spacingSmall),

            // Price Container with visual hierarchy
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 8),
              padding: const EdgeInsets.symmetric(
                horizontal: AppTheme.spacingMedium,
                vertical: AppTheme.spacingMedium,
              ),
              decoration: BoxDecoration(
                // subtle gradient background
                gradient: LinearGradient(
                  colors: [
                    AppTheme.premiumGold.withOpacity(0.15),
                    AppTheme.premiumGold.withOpacity(0.05),
                  ],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: AppTheme.premiumGold.withOpacity(0.3),
                ),
              ),
              child: Column(
                children: [
                  // 1. Premium Badge (Pill shape)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppTheme.premiumGold,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: AppTheme.premiumGold.withOpacity(0.4),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: const Text(
                      'LIMITED TIME OFFER',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w900,
                        color: Color(0xFF1A1A1A), // Dark contrast on Gold
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  
                  // 2. Pricing Row
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      // Old Price (Muted, Slashed)
                      Text(
                        '\$6.99',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w500,
                          decoration: TextDecoration.lineThrough,
                          decorationColor: Colors.white38,
                          decorationThickness: 2,
                          color: Colors.white38,
                        ),
                      ),
                      const SizedBox(width: 12),
                      
                      // New Price (Hero)
                      Text(
                        package?.storeProduct.priceString.replaceAll(RegExp(r'\.00$'), '') ?? '\$3.99',
                        style: const TextStyle(
                          fontSize: 32,
                          fontWeight: FontWeight.w900,
                          color: Colors.white,
                          letterSpacing: -1,
                          height: 1,
                        ),
                      ),
                      
                      // Period
                      Padding(
                        padding: const EdgeInsets.only(left: 4),
                        child: Text(
                          '/mo',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w500,
                            color: AppTheme.premiumGold.withOpacity(0.8),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppTheme.spacingLarge),
            const SizedBox(height: AppTheme.spacingLarge),

            // Key features
            // Key features
            _buildFeature(
              context,
              Icons.emoji_events_rounded,
              'Team Tournament',
              'Round Robin, Knockout & Group formats',
            ),
            const SizedBox(height: AppTheme.spacingMedium),
            _buildFeature(
              context,
              Icons.cloud_sync_rounded,
              '15 Online Tournaments',
              'Share tournaments with real-time sync for mixer and team',
            ),
            const SizedBox(height: AppTheme.spacingMedium),
            _buildFeature(
              context,
              Icons.devices_rounded,
              '2 Active Devices',
              'Login on 2 devices simultaneously',
            ),
            const SizedBox(height: AppTheme.spacingLarge),

            // Action buttons
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () {
                      Navigator.pop(context);
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const ProDetailsScreen(),
                        ),
                      );
                    },
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppTheme.premiumGold,
                      side: const BorderSide(color: AppTheme.premiumGold),
                      padding: const EdgeInsets.symmetric(
                        vertical: AppTheme.spacingMedium,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(
                          AppTheme.borderRadiusMedium,
                        ),
                      ),
                    ),
                    child: const Text('Learn More'),
                  ),
                ),
                const SizedBox(width: AppTheme.spacingMedium),
                Expanded(
                  child: ElevatedButton(
                    onPressed:
                        package == null
                            ? null
                            : () async {
                              final success = await proProvider.purchasePro(
                                package,
                              );
                              if (context.mounted) {
                                Navigator.pop(context);
                                if (success) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text('🎉 Welcome to Pro!'),
                                      backgroundColor: AppTheme.successGreen,
                                    ),
                                  );
                                }
                              }
                            },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.premiumGold,
                      foregroundColor: Colors.black, // Dark text on gold
                      disabledBackgroundColor: AppTheme.premiumGold.withOpacity(0.3),
                      padding: const EdgeInsets.symmetric(
                        vertical: AppTheme.spacingMedium,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(
                          AppTheme.borderRadiusMedium,
                        ),
                      ),
                      elevation: 4,
                      shadowColor: AppTheme.premiumGold.withOpacity(0.5),
                    ),
                    child:
                        proProvider.isLoading
                            ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  Colors.black,
                                ),
                              ),
                            )
                            : const Text(
                                'Subscribe',
                                style: TextStyle(fontWeight: FontWeight.bold),
                              ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppTheme.spacingSmall),

            // Close button
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(
                'Maybe Later',
                style: TextStyle(color: AppTheme.getTextSecondary(context)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFeature(
    BuildContext context,
    IconData icon,
    String title,
    String subtitle,
  ) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: AppTheme.premiumGold.withOpacity(0.1),
            borderRadius: BorderRadius.circular(AppTheme.borderRadiusSmall),
          ),
          child: Icon(icon, color: AppTheme.premiumGold, size: 20),
        ),
        const SizedBox(width: AppTheme.spacingMedium),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.getTextPrimary(context),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: TextStyle(
                  fontSize: 13,
                  color: AppTheme.getTextSecondary(context),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  /// Helper method to show the dialog
  static Future<void> show(BuildContext context) {
    return showDialog(context: context, builder: (_) => const ProInfoDialog());
  }
}
