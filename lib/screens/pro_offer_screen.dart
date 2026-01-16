import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:purchases_flutter/purchases_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import '../app_theme.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import '../providers/pro_provider.dart';

class ProOfferScreen extends StatelessWidget {
  const ProOfferScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final proProvider = context.watch<ProProvider>();
    final offering = proProvider.offerings?.current;
    final package = offering?.availablePackages.firstOrNull;

    return Scaffold(
      backgroundColor: AppTheme.getBackground(context),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.close, color: AppTheme.getTextPrimary(context)),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SafeArea(
        child:
            proProvider.isLoading
                ? const Center(child: CircularProgressIndicator())
                : SingleChildScrollView(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    children: [
                      // Header Icon
                      Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: AppTheme.primaryTeal.withOpacity(0.1),
                          shape: BoxShape.circle,
                        ),
                        child: const FaIcon(
                          FontAwesomeIcons.crown,
                          size: 56,
                          color: Color(0xFFFFD700),
                        ),
                      ),
                      const SizedBox(height: 24),

                      // Title
                      Text(
                        'Upgrade to Pro',
                        style: TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.getTextPrimary(context),
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Unlock the full potential of Padel Flow',
                        style: TextStyle(
                          fontSize: 16,
                          color: AppTheme.getTextSecondary(context),
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 40),

                      // Features List
                      _buildFeatureRow(
                        context,
                        Icons.emoji_events,
                        'Team Tournaments (Round Robin, Knockout, Groups)',
                      ),
                      _buildFeatureRow(
                        context,
                        Icons.cloud_queue,
                        'Create Online Tournaments',
                      ),
                      _buildFeatureRow(
                        context,
                        Icons.groups,
                        'Up to 16 Players (vs 7 in Free)',
                      ),
                      _buildFeatureRow(
                        context,
                        Icons.event,
                        '20 Tournaments/Month (vs 3 in Free)',
                      ),
                      _buildFeatureRow(
                        context,
                        Icons.sync,
                        'Multi-Device Cloud Sync',
                      ),

                      const SizedBox(height: 40),

                      // Price Card / Subscribe Button
                      if (package != null)
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            color: AppTheme.getCard(context),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: AppTheme.primaryTeal,
                              width: 2,
                            ),
                          ),
                          child: Column(
                            children: [
                              Text(
                                'Pro Access',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: AppTheme.getTextPrimary(context),
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                package.storeProduct.priceString,
                                style: const TextStyle(
                                  fontSize: 32,
                                  fontWeight: FontWeight.bold,
                                  color: AppTheme.primaryTeal,
                                ),
                              ),
                              Text(
                                'per month',
                                style: TextStyle(
                                  fontSize: 14,
                                  color: AppTheme.getTextSecondary(context),
                                ),
                              ),
                              const SizedBox(height: 20),
                              SizedBox(
                                width: double.infinity,
                                child: ElevatedButton(
                                  onPressed: () async {
                                    final success = await proProvider
                                        .purchasePro(package);
                                    if (success && context.mounted) {
                                      Navigator.pop(context);
                                      ScaffoldMessenger.of(
                                        context,
                                      ).showSnackBar(
                                        const SnackBar(
                                          content: Text('Welcome to Pro!'),
                                          backgroundColor:
                                              AppTheme.successGreen,
                                        ),
                                      );
                                    }
                                  },
                                  style: AppTheme.primaryButton(),
                                  child: const Text('Subscribe Now'),
                                ),
                              ),
                            ],
                          ),
                        )
                      else
                        const Text(
                          'No products available. Please check configuration.',
                          style: TextStyle(color: AppTheme.errorRed),
                        ),

                      const SizedBox(height: 24),

                      // Restore Purchases
                      TextButton(
                        onPressed: () async {
                          final success = await proProvider.restorePurchases();
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  success
                                      ? 'Purchases restored!'
                                      : 'No active subscriptions found.',
                                ),
                                backgroundColor:
                                    success
                                        ? AppTheme.successGreen
                                        : AppTheme.getTextSecondary(context),
                              ),
                            );
                            if (success) Navigator.pop(context);
                          }
                        },
                        child: const Text('Restore Purchases'),
                      ),

                      const SizedBox(height: 16),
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
                    ],
                  ),
                ),
      ),
    );
  }

  Widget _buildFeatureRow(BuildContext context, IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppTheme.primaryTeal.withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: AppTheme.primaryTeal, size: 20),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                fontSize: 16,
                color: AppTheme.getTextPrimary(context),
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLink(String text, String url) {
    return InkWell(
      onTap: () => launchUrl(Uri.parse(url)),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 12,
          color: AppTheme.borderGray,
          decoration: TextDecoration.underline,
        ),
      ),
    );
  }
}
