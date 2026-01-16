import 'package:flutter/material.dart';
import '../../app_theme.dart';
import '../../screens/pro_offer_screen.dart';

/// Reusable dialog that prompts users to upgrade to PRO
/// Shows when users hit FREE plan limits
class UpgradeDialog extends StatelessWidget {
  final String title;
  final String message;
  final String feature;
  final IconData icon;

  const UpgradeDialog({
    super.key,
    required this.title,
    required this.message,
    required this.feature,
    this.icon = Icons.workspace_premium,
  });

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: AppTheme.getCard(context),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Icon
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppTheme.primaryTeal.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 48, color: AppTheme.primaryTeal),
            ),
            const SizedBox(height: 20),

            // Title
            Text(
              title,
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: AppTheme.getTextPrimary(context),
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),

            // Message
            Text(
              message,
              style: TextStyle(
                fontSize: 15,
                color: AppTheme.getTextSecondary(context),
                height: 1.5,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),

            // Feature Badge
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: AppTheme.primaryTeal.withOpacity(0.1),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.check_circle,
                    color: AppTheme.primaryTeal,
                    size: 18,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    feature,
                    style: const TextStyle(
                      color: AppTheme.primaryTeal,
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Buttons
            Row(
              children: [
                Expanded(
                  child: TextButton(
                    onPressed: () => Navigator.pop(context),
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    child: Text(
                      'Maybe Later',
                      style: TextStyle(
                        color: AppTheme.getTextSecondary(context),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.pop(context);
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const ProOfferScreen(),
                        ),
                      );
                    },
                    style: AppTheme.primaryButton(),
                    child: const Text('Upgrade to PRO'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// Show tournament limit dialog
  static Future<void> showTournamentLimit(
    BuildContext context, {
    required int current,
    required int limit,
  }) {
    return showDialog(
      context: context,
      builder:
          (context) => UpgradeDialog(
            title: 'Tournament Limit Reached',
            message:
                'You\'ve created $current/$limit tournaments this month.\n\n'
                'Upgrade to PRO for 20 tournaments per month!',
            feature: '20 Tournaments/Month',
            icon: Icons.emoji_events,
          ),
    );
  }

  /// Show player limit dialog
  static Future<void> showPlayerLimit(
    BuildContext context, {
    required int current,
    required int limit,
  }) {
    return showDialog(
      context: context,
      builder:
          (context) => UpgradeDialog(
            title: 'Player Limit Exceeded',
            message:
                'Your FREE plan supports up to $limit players.\n\n'
                'You selected $current players. Upgrade to PRO for up to 16 players!',
            feature: 'Up to 16 Players',
            icon: Icons.group,
          ),
    );
  }

  /// Show device limit dialog
  static Future<void> showDeviceLimit(
    BuildContext context, {
    required int current,
    required int limit,
  }) {
    return showDialog(
      context: context,
      builder:
          (context) => UpgradeDialog(
            title: 'Device Limit Reached',
            message:
                'Your FREE plan allows $limit active devices.\n\n'
                'You currently have $current devices. Upgrade to PRO for 3 devices!',
            feature: '3 Active Devices',
            icon: Icons.devices,
          ),
    );
  }

  /// Show online tournament feature dialog
  static Future<void> showOnlineTournamentFeature(BuildContext context) {
    return showDialog(
      context: context,
      builder:
          (context) => const UpgradeDialog(
            title: 'PRO Feature',
            message:
                'Online tournaments are available with PRO.\n\n'
                'Create tournaments that sync in real-time across all devices!',
            feature: 'Online Tournaments',
            icon: Icons.cloud_queue,
          ),
    );
  }

  /// Show advanced stats feature dialog
  static Future<void> showAdvancedStatsFeature(BuildContext context) {
    return showDialog(
      context: context,
      builder:
          (context) => const UpgradeDialog(
            title: 'PRO Feature',
            message:
                'Advanced statistics are available with PRO.\n\n'
                'Get detailed insights into player performance and match history!',
            feature: 'Advanced Statistics',
            icon: Icons.bar_chart,
          ),
    );
  }

  /// Show export feature dialog
  static Future<void> showExportFeature(BuildContext context) {
    return showDialog(
      context: context,
      builder:
          (context) => const UpgradeDialog(
            title: 'PRO Feature',
            message:
                'Tournament export is available with PRO.\n\n'
                'Export your tournament data to CSV or PDF!',
            feature: 'Export to CSV/PDF',
            icon: Icons.file_download,
          ),
    );
  }
}
