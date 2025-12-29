import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../app_theme.dart';
import '../../providers/pro_provider.dart';
import '../../screens/pro_offer_screen.dart';

/// Reusable upgrade button that shows for FREE users
/// Can be placed anywhere in the app
class UpgradeButton extends StatelessWidget {
  final String text;
  final bool compact;
  final bool showBadge;

  const UpgradeButton({
    super.key,
    this.text = 'Upgrade to PRO',
    this.compact = false,
    this.showBadge = true,
  });

  @override
  Widget build(BuildContext context) {
    final proProvider = context.watch<ProProvider>();

    // Don't show for PRO or Admin users
    if (proProvider.isPro || proProvider.isAdmin) {
      return const SizedBox.shrink();
    }

    if (compact) {
      return TextButton.icon(
        onPressed: () => _navigateToProOffer(context),
        icon: const Icon(Icons.workspace_premium, size: 18),
        label: Text(text),
        style: TextButton.styleFrom(foregroundColor: AppTheme.primaryTeal),
      );
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppTheme.primaryTeal.withOpacity(0.1),
            AppTheme.primaryTeal.withOpacity(0.05),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: AppTheme.primaryTeal.withOpacity(0.3),
          width: 1,
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppTheme.primaryTeal.withOpacity(0.2),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.workspace_premium,
              color: AppTheme.primaryTeal,
              size: 24,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      text,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.getTextPrimary(context),
                      ),
                    ),
                    if (showBadge) ...[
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
                        child: Text(
                          _getPriceText(proProvider),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  'Unlock all features',
                  style: TextStyle(
                    fontSize: 13,
                    color: AppTheme.getTextSecondary(context),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          const Icon(
            Icons.arrow_forward_ios,
            color: AppTheme.primaryTeal,
            size: 18,
          ),
        ],
      ),
    );
  }

  void _navigateToProOffer(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const ProOfferScreen()),
    );
  }

  String _getPriceText(ProProvider proProvider) {
    final offering = proProvider.offerings?.current;
    final package = offering?.availablePackages.firstOrNull;
    if (package != null) {
      return '${package.storeProduct.priceString}/mo';
    }
    return 'Pro';
  }
}

/// Banner-style upgrade prompt for top of screens
class UpgradeBanner extends StatelessWidget {
  final String message;

  const UpgradeBanner({
    super.key,
    this.message = 'Upgrade to PRO for unlimited tournaments!',
  });

  @override
  Widget build(BuildContext context) {
    final proProvider = context.watch<ProProvider>();

    // Don't show for PRO or Admin users
    if (proProvider.isPro || proProvider.isAdmin) {
      return const SizedBox.shrink();
    }

    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppTheme.primaryTeal, Color(0xFF00897B)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: AppTheme.primaryTeal.withOpacity(0.3),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          const Icon(Icons.workspace_premium, color: Colors.white, size: 24),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 14,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          TextButton(
            onPressed: () => _navigateToProOffer(context),
            style: TextButton.styleFrom(
              backgroundColor: Colors.white.withOpacity(0.2),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            ),
            child: const Text(
              'Upgrade',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _navigateToProOffer(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const ProOfferScreen()),
    );
  }
}

/// Usage indicator showing current usage vs limit
class UsageIndicator extends StatelessWidget {
  final String label;
  final int current;
  final int limit;
  final IconData icon;

  const UsageIndicator({
    super.key,
    required this.label,
    required this.current,
    required this.limit,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final percentage = limit > 0 ? (current / limit).clamp(0.0, 1.0) : 0.0;
    final isNearLimit = percentage >= 0.8;
    final color = isNearLimit ? AppTheme.errorRed : AppTheme.primaryTeal;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 16, color: color),
            const SizedBox(width: 8),
            Text(
              label,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: AppTheme.getTextPrimary(context),
              ),
            ),
            const Spacer(),
            Text(
              limit > 0 ? '$current/$limit' : '$current',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: percentage,
            backgroundColor: color.withOpacity(0.2),
            valueColor: AlwaysStoppedAnimation<Color>(color),
            minHeight: 6,
          ),
        ),
      ],
    );
  }
}
