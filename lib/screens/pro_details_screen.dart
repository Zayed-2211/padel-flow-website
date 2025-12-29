import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:purchases_flutter/purchases_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import '../app_theme.dart';
import '../providers/pro_provider.dart';

/// Enhanced Pro plan details screen with comprehensive information
/// Shows detailed feature comparison, FAQs, and subscription options
class ProDetailsScreen extends StatelessWidget {
  const ProDetailsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final proProvider = context.watch<ProProvider>();
    final offering = proProvider.offerings?.current;
    final package = offering?.availablePackages.firstOrNull;

    return Scaffold(
      backgroundColor: AppTheme.getBackground(context),
      body: CustomScrollView(
        slivers: [
          // App Bar
          SliverAppBar(
            expandedHeight: 200,
            pinned: true,
            backgroundColor: AppTheme.getBackground(context),
            iconTheme: IconThemeData(color: AppTheme.getTextPrimary(context)),
            flexibleSpace: FlexibleSpaceBar(
              background: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      AppTheme.primaryTeal.withOpacity(0.3),
                      AppTheme.getBackground(context),
                    ],
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                  ),
                ),
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(
                        Icons.stars_rounded,
                        size: 64,
                        color: AppTheme.primaryTeal,
                      ),
                      const SizedBox(height: AppTheme.spacingMedium),
                      Text(
                        'Padel Flow Pro',
                        style: TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.getTextPrimary(context),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),

          // Content
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(AppTheme.spacingLarge),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Price Card
                  if (package != null)
                    _buildPriceCard(context, package, proProvider),
                  const SizedBox(height: AppTheme.spacingXLarge),

                  // Feature Comparison
                  _buildSectionTitle(context, 'Feature Comparison'),
                  const SizedBox(height: AppTheme.spacingMedium),
                  _buildComparisonTable(context),
                  const SizedBox(height: AppTheme.spacingXLarge),

                  // Detailed Features
                  _buildSectionTitle(context, 'What You Get'),
                  const SizedBox(height: AppTheme.spacingMedium),
                  _buildDetailedFeature(
                    context,
                    Icons.emoji_events,
                    'Team Tournaments',
                    'Access professional tournament formats: Round Robin, Knockout, and Group Stage + Knockout. Perfect for competitive leagues and clubs.',
                  ),
                  _buildDetailedFeature(
                    context,
                    Icons.cloud_queue,
                    'Online Tournaments',
                    'Create and share tournaments with real-time synchronization. Anyone can join with a game code and see live updates.',
                  ),
                  _buildDetailedFeature(
                    context,
                    Icons.groups,
                    'More Players',
                    'Host tournaments with up to 16 players instead of the 7-player limit on the free plan.',
                  ),
                  _buildDetailedFeature(
                    context,
                    Icons.event,
                    'More Tournaments',
                    'Create up to 20 tournaments per month instead of just 3 on the free plan.',
                  ),
                  _buildDetailedFeature(
                    context,
                    Icons.sync,
                    'Multi-Device Sync',
                    'Access your tournaments from up to 3 devices with automatic cloud synchronization.',
                  ),
                  _buildDetailedFeature(
                    context,
                    Icons.account_tree,
                    'Advanced Brackets',
                    'Automatic bracket generation, group qualification, winner advancement, and third-place matches.',
                  ),
                  const SizedBox(height: AppTheme.spacingXLarge),

                  // FAQs
                  _buildSectionTitle(context, 'Frequently Asked Questions'),
                  const SizedBox(height: AppTheme.spacingMedium),
                  _buildFAQ(
                    context,
                    'Can I cancel anytime?',
                    'Yes! You can cancel your subscription at any time through the Play Store. You\'ll continue to have Pro access until the end of your billing period.',
                  ),
                  _buildFAQ(
                    context,
                    'What happens to my tournaments if I cancel?',
                    'Your existing tournaments will remain accessible. However, you won\'t be able to create new online tournaments or exceed free plan limits.',
                  ),
                  _buildFAQ(
                    context,
                    'Can I restore my purchase on a new device?',
                    'Yes! Simply sign in with the same account and tap "Restore Purchases" in the Pro screen.',
                  ),
                  _buildFAQ(
                    context,
                    'Is there a free trial?',
                    'Check the subscription details in the Play Store for current trial offers. Availability may vary by region.',
                  ),
                  const SizedBox(height: AppTheme.spacingXLarge),

                  // Subscribe Button (if not already pro)
                  if (!proProvider.isPro &&
                      !proProvider.isAdmin &&
                      package != null)
                    _buildSubscribeButton(context, package, proProvider),

                  // Restore Purchases
                  if (!proProvider.isPro && !proProvider.isAdmin)
                    Center(
                      child: TextButton(
                        onPressed: () async {
                          final success = await proProvider.restorePurchases();
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  success
                                      ? '✅ Purchases restored!'
                                      : 'No active subscriptions found.',
                                ),
                                backgroundColor:
                                    success
                                        ? AppTheme.successGreen
                                        : AppTheme.textSecondary,
                              ),
                            );
                            if (success) Navigator.pop(context);
                          }
                        },
                        child: const Text('Restore Purchases'),
                      ),
                    ),

                  const SizedBox(height: AppTheme.spacingLarge),

                  // Legal Links
                  Center(
                    child: Wrap(
                      alignment: WrapAlignment.center,
                      spacing: 16,
                      runSpacing: 8,
                      children: [
                        _buildLink(
                          'Privacy Policy',
                          'https://padel-flow.web.app/privacy_policy.html',
                        ),
                        _buildLink(
                          'Terms of Service',
                          'https://padel-flow.web.app/privacy_policy.html',
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppTheme.spacingXLarge),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPriceCard(
    BuildContext context,
    Package package,
    ProProvider proProvider,
  ) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppTheme.spacingLarge),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppTheme.primaryTeal.withOpacity(0.2),
            AppTheme.primaryTeal.withOpacity(0.1),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(AppTheme.borderRadiusLarge),
        border: Border.all(
          color: AppTheme.primaryTeal.withOpacity(0.5),
          width: 2,
        ),
      ),
      child: Column(
        children: [
          Text(
            'Pro Subscription',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: AppTheme.getTextPrimary(context),
            ),
          ),
          const SizedBox(height: AppTheme.spacingMedium),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                package.storeProduct.priceString,
                style: const TextStyle(
                  fontSize: 40,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.primaryTeal,
                ),
              ),
              const SizedBox(width: 4),
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  '/month',
                  style: TextStyle(
                    fontSize: 16,
                    color: AppTheme.getTextSecondary(context),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppTheme.spacingSmall),
          Text(
            'Billed monthly • Cancel anytime',
            style: TextStyle(
              fontSize: 13,
              color: AppTheme.getTextSecondary(context),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(BuildContext context, String title) {
    return Text(
      title,
      style: TextStyle(
        fontSize: 22,
        fontWeight: FontWeight.bold,
        color: AppTheme.getTextPrimary(context),
      ),
    );
  }

  Widget _buildComparisonTable(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.getCard(context),
        borderRadius: BorderRadius.circular(AppTheme.borderRadiusMedium),
        border: Border.all(color: AppTheme.getBorder(context)),
      ),
      child: Column(
        children: [
          // Header
          Container(
            padding: const EdgeInsets.all(AppTheme.spacingMedium),
            decoration: BoxDecoration(
              color: AppTheme.getSurface(context),
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(AppTheme.borderRadiusMedium),
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  flex: 2,
                  child: Text(
                    'Feature',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: AppTheme.getTextPrimary(context),
                    ),
                  ),
                ),
                Expanded(
                  child: Text(
                    'Free',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: AppTheme.getTextPrimary(context),
                    ),
                  ),
                ),
                Expanded(
                  child: Text(
                    'Pro',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: AppTheme.primaryTeal,
                    ),
                  ),
                ),
              ],
            ),
          ),
          // Rows
          _buildComparisonRow(context, 'Mixer Tournaments', '✅', '✅'),
          _buildComparisonRow(context, 'Team Tournaments', '❌', '✅'),
          _buildComparisonRow(context, 'Online Tournaments', '❌', '✅'),
          _buildComparisonRow(context, 'Max Players', '7', '16'),
          _buildComparisonRow(context, 'Tournaments/Month', '3', '20'),
          _buildComparisonRow(context, 'Active Devices', '2', '3'),
          _buildComparisonRow(context, 'Cloud Sync', '❌', '✅'),
        ],
      ),
    );
  }

  Widget _buildComparisonRow(
    BuildContext context,
    String feature,
    String freeValue,
    String proValue,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppTheme.spacingMedium,
        vertical: AppTheme.spacingSmall,
      ),
      decoration: BoxDecoration(
        border: Border(
          top: BorderSide(color: AppTheme.getBorder(context), width: 0.5),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            flex: 2,
            child: Text(
              feature,
              style: TextStyle(
                fontSize: 14,
                color: AppTheme.getTextPrimary(context),
              ),
            ),
          ),
          Expanded(
            child: Text(
              freeValue,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                color: AppTheme.getTextSecondary(context),
              ),
            ),
          ),
          Expanded(
            child: Text(
              proValue,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 14,
                color: AppTheme.primaryTeal,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailedFeature(
    BuildContext context,
    IconData icon,
    String title,
    String description,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppTheme.spacingLarge),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(AppTheme.spacingSmall),
            decoration: BoxDecoration(
              color: AppTheme.primaryTeal.withOpacity(0.1),
              borderRadius: BorderRadius.circular(AppTheme.borderRadiusSmall),
            ),
            child: Icon(icon, color: AppTheme.primaryTeal, size: 24),
          ),
          const SizedBox(width: AppTheme.spacingMedium),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.getTextPrimary(context),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  description,
                  style: TextStyle(
                    fontSize: 14,
                    color: AppTheme.getTextSecondary(context),
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFAQ(BuildContext context, String question, String answer) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppTheme.spacingMedium),
      child: Container(
        padding: const EdgeInsets.all(AppTheme.spacingMedium),
        decoration: BoxDecoration(
          color: AppTheme.getCard(context),
          borderRadius: BorderRadius.circular(AppTheme.borderRadiusMedium),
          border: Border.all(color: AppTheme.getBorder(context)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.help_outline,
                  color: AppTheme.primaryTeal,
                  size: 20,
                ),
                const SizedBox(width: AppTheme.spacingSmall),
                Expanded(
                  child: Text(
                    question,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.getTextPrimary(context),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppTheme.spacingSmall),
            Text(
              answer,
              style: TextStyle(
                fontSize: 14,
                color: AppTheme.getTextSecondary(context),
                height: 1.4,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSubscribeButton(
    BuildContext context,
    Package package,
    ProProvider proProvider,
  ) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: AppTheme.spacingMedium),
      child: ElevatedButton(
        onPressed:
            proProvider.isLoading
                ? null
                : () async {
                  final success = await proProvider.purchasePro(package);
                  if (context.mounted) {
                    if (success) {
                      Navigator.pop(context);
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('🎉 Welcome to Pro!'),
                          backgroundColor: AppTheme.successGreen,
                        ),
                      );
                    } else {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Purchase was cancelled or failed'),
                          backgroundColor: AppTheme.errorRed,
                        ),
                      );
                    }
                  }
                },
        style: ElevatedButton.styleFrom(
          backgroundColor: AppTheme.primaryTeal,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppTheme.borderRadiusMedium),
          ),
          elevation: 4,
        ),
        child:
            proProvider.isLoading
                ? const SizedBox(
                  height: 20,
                  width: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                  ),
                )
                : Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.workspace_premium, size: 20),
                    const SizedBox(width: 8),
                    Text(
                      'Subscribe to Pro - ${package.storeProduct.priceString}/month',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
      ),
    );
  }

  Widget _buildLink(String text, String url) {
    return InkWell(
      onTap: () async {
        final uri = Uri.parse(url);
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      },
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 12,
          color: AppTheme.textSecondary,
          decoration: TextDecoration.underline,
        ),
      ),
    );
  }
}
