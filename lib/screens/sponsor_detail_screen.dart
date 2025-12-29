import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import '../app_theme.dart';
import '../models/sponsor_model.dart';

/// Screen showing full sponsor details
class SponsorDetailScreen extends StatelessWidget {
  final Sponsor sponsor;

  const SponsorDetailScreen({super.key, required this.sponsor});

  void _copyPromoCode(BuildContext context) {
    Clipboard.setData(ClipboardData(text: sponsor.promoCode!));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Promo code "${sponsor.promoCode}" copied!'),
        backgroundColor: AppTheme.successGreen,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _copyPhone(BuildContext context) {
    Clipboard.setData(ClipboardData(text: sponsor.phone!));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Phone number "${sponsor.phone}" copied!'),
        backgroundColor: AppTheme.successGreen,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.getBackground(context),
      appBar: AppBar(
        title: Text(
          sponsor.name,
          style: TextStyle(color: AppTheme.getTextPrimary(context)),
        ),
        backgroundColor: AppTheme.getBackground(context),
        iconTheme: IconThemeData(color: AppTheme.getTextPrimary(context)),
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppTheme.spacingLarge),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Sponsor Name Header
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(AppTheme.spacingLarge),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    AppTheme.primaryTeal.withOpacity(0.2),
                    AppTheme.primaryTeal.withOpacity(0.05),
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(
                  AppTheme.borderRadiusMedium,
                ),
                border: Border.all(
                  color: AppTheme.primaryTeal.withOpacity(0.3),
                ),
              ),
              child: Column(
                children: [
                  // Sponsored Label
                  Container(
                    margin: const EdgeInsets.only(
                      bottom: AppTheme.spacingMedium,
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: AppTheme.getBackground(context),
                      borderRadius: BorderRadius.circular(4),
                      border: Border.all(
                        color: AppTheme.textSecondary.withOpacity(0.3),
                      ),
                    ),
                    child: Text(
                      'SPONSORED',
                      style: AppTheme.smallText.copyWith(
                        color: AppTheme.getTextSecondary(context),
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1.0,
                      ),
                    ),
                  ),
                  Icon(Icons.campaign, size: 40, color: AppTheme.primaryTeal),
                  const SizedBox(height: AppTheme.spacingSmall),
                  Text(
                    sponsor.name,
                    style: TextStyle(
                      color: AppTheme.getTextPrimary(context),
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),

            const SizedBox(height: AppTheme.spacingLarge),

            // Description
            _buildSection(
              context,
              title: 'About',
              child: Text(
                sponsor.description,
                style: TextStyle(
                  color: AppTheme.getTextPrimary(context),
                  fontSize: 14,
                  height: 1.5,
                ),
              ),
            ),

            const SizedBox(height: AppTheme.spacingLarge),

            // Promo Code (if exists) - Click to copy
            if (sponsor.promoCode != null && sponsor.promoCode!.isNotEmpty) ...[
              _buildSection(
                context,
                title: 'Promo Code (Tap to copy)',
                child: InkWell(
                  onTap: () => _copyPromoCode(context),
                  borderRadius: BorderRadius.circular(
                    AppTheme.borderRadiusSmall,
                  ),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(AppTheme.spacingMedium),
                    decoration: BoxDecoration(
                      color: AppTheme.primaryTeal.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(
                        AppTheme.borderRadiusSmall,
                      ),
                      border: Border.all(
                        color: AppTheme.primaryTeal.withOpacity(0.3),
                        style: BorderStyle.solid,
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.local_offer, color: AppTheme.primaryTeal),
                        const SizedBox(width: AppTheme.spacingSmall),
                        Flexible(
                          child: Text(
                            sponsor.promoCode!,
                            style: TextStyle(
                              color: AppTheme.primaryTeal,
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 1.5,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: AppTheme.spacingSmall),
                        Icon(Icons.copy, color: AppTheme.primaryTeal, size: 20),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: AppTheme.spacingLarge),
            ],

            // Phone Number (if exists) - Click to copy
            if (sponsor.phone != null && sponsor.phone!.isNotEmpty) ...[
              _buildSection(
                context,
                title: 'Phone Number (Tap to copy)',
                child: InkWell(
                  onTap: () => _copyPhone(context),
                  borderRadius: BorderRadius.circular(
                    AppTheme.borderRadiusSmall,
                  ),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(AppTheme.spacingMedium),
                    decoration: BoxDecoration(
                      color: AppTheme.primaryTeal.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(
                        AppTheme.borderRadiusSmall,
                      ),
                      border: Border.all(
                        color: AppTheme.primaryTeal.withOpacity(0.3),
                        style: BorderStyle.solid,
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.phone, color: AppTheme.primaryTeal),
                        const SizedBox(width: AppTheme.spacingSmall),
                        Flexible(
                          child: Text(
                            sponsor.phone!,
                            style: TextStyle(
                              color: AppTheme.primaryTeal,
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 0.5,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: AppTheme.spacingSmall),
                        Icon(Icons.copy, color: AppTheme.primaryTeal, size: 20),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: AppTheme.spacingLarge),
            ],

            // Visit Website Button (only if link exists)
            if (sponsor.link != null && sponsor.link!.isNotEmpty)
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () => _launchUrl(context, sponsor.link!),
                  icon: const Icon(Icons.open_in_new, color: Colors.white),
                  label: const Text(
                    'Visit Website',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primaryTeal,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(
                        AppTheme.borderRadiusMedium,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildSection(
    BuildContext context, {
    required String title,
    required Widget child,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: TextStyle(
            color: AppTheme.getTextSecondary(context),
            fontSize: 14,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.5,
          ),
        ),
        const SizedBox(height: AppTheme.spacingSmall),
        child,
      ],
    );
  }

  Future<void> _launchUrl(BuildContext context, String url) async {
    try {
      String urlToLaunch = url;
      if (!url.startsWith('http://') && !url.startsWith('https://')) {
        urlToLaunch = 'https://$url';
      }

      final uri = Uri.parse(urlToLaunch);

      // Try to launch directly without checking canLaunchUrl first
      // as canLaunchUrl can sometimes return false even when the URL is valid
      final launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );

      if (!launched && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Could not open $url'),
            backgroundColor: AppTheme.errorRed,
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Could not open $url'),
            backgroundColor: AppTheme.errorRed,
          ),
        );
      }
    }
  }
}
