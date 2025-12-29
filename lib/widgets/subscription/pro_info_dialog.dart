import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../app_theme.dart';
import '../../providers/pro_provider.dart';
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
    final priceString = package?.storeProduct.priceString ?? '\$6.99';

    return Dialog(
      backgroundColor: AppTheme.getCard(context),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTheme.borderRadiusLarge),
      ),
      child: Container(
        constraints: const BoxConstraints(maxWidth: 400),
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
                    AppTheme.primaryTeal.withOpacity(0.2),
                    AppTheme.primaryTeal.withOpacity(0.1),
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.stars_rounded,
                size: 48,
                color: AppTheme.primaryTeal,
              ),
            ),
            const SizedBox(height: AppTheme.spacingMedium),

            // Title
            Text(
              'Upgrade to Pro',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: AppTheme.getTextPrimary(context),
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppTheme.spacingSmall),

            // Price
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppTheme.spacingMedium,
                vertical: AppTheme.spacingSmall,
              ),
              decoration: BoxDecoration(
                color: AppTheme.primaryTeal.withOpacity(0.1),
                borderRadius: BorderRadius.circular(AppTheme.borderRadiusSmall),
                border: Border.all(
                  color: AppTheme.primaryTeal.withOpacity(0.3),
                ),
              ),
              child: Text(
                '$priceString/month',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.primaryTeal,
                ),
              ),
            ),
            const SizedBox(height: AppTheme.spacingLarge),

            // Key features
            _buildFeature(
              context,
              Icons.emoji_events,
              'Team Tournaments',
              'Round Robin, Knockout & Group formats',
            ),
            const SizedBox(height: AppTheme.spacingMedium),
            _buildFeature(
              context,
              Icons.cloud_queue,
              'Online Tournaments',
              'Share tournaments with real-time sync',
            ),
            const SizedBox(height: AppTheme.spacingMedium),
            _buildFeature(
              context,
              Icons.groups,
              'Up to 16 Players',
              'Free plan limited to 7 players',
            ),
            const SizedBox(height: AppTheme.spacingMedium),
            _buildFeature(
              context,
              Icons.event,
              '20 Tournaments/Month',
              'Free plan limited to 3 tournaments',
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
                      foregroundColor: AppTheme.primaryTeal,
                      side: const BorderSide(color: AppTheme.primaryTeal),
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
                    style: AppTheme.primaryButton(),
                    child:
                        proProvider.isLoading
                            ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  Colors.white,
                                ),
                              ),
                            )
                            : const Text('Subscribe'),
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
            color: AppTheme.primaryTeal.withOpacity(0.1),
            borderRadius: BorderRadius.circular(AppTheme.borderRadiusSmall),
          ),
          child: Icon(icon, color: AppTheme.primaryTeal, size: 20),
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
