import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:purchases_flutter/purchases_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import 'dart:math' as math;
import '../app_theme.dart';
import '../providers/pro_provider.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

/// Redesigned Pro plan details screen with premium animations
class ProDetailsScreen extends StatefulWidget {
  const ProDetailsScreen({super.key});

  @override
  State<ProDetailsScreen> createState() => _ProDetailsScreenState();
}

class _ProDetailsScreenState extends State<ProDetailsScreen>
    with TickerProviderStateMixin {
  late AnimationController _entranceController;
  late AnimationController _pulseController;

  @override
  void initState() {
    super.initState();
    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
    )..repeat(reverse: true);

    _entranceController.forward();
  }

  @override
  void dispose() {
    _entranceController.dispose();
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final proProvider = context.watch<ProProvider>();
    final offering = proProvider.offerings?.current;
    final package = offering?.availablePackages.firstOrNull;
    final isPro = proProvider.isPro || proProvider.isAdmin;

    return Scaffold(
      backgroundColor: AppTheme.getBackground(context),
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: _SlideIn(
          controller: _entranceController,
          delay: 0,
          child: IconButton(
            icon: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.3),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.arrow_back, color: Colors.white),
            ),
            onPressed: () => Navigator.pop(context),
          ),
        ),
      ),
      body: Stack(
        children: [
          // Dynamic Background
          Positioned.fill(
            child: _AnimatedBackground(controller: _pulseController),
          ),

          // Main Scrollable Content
          SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 100, 20, 140),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // 1. Hero Header
                _SlideIn(
                  controller: _entranceController,
                  delay: 0.1,
                  child: _buildHeroHeader(context),
                ),
                const SizedBox(height: 32),

                // 2. Value Proposition
                _SlideIn(
                  controller: _entranceController,
                  delay: 0.2,
                  child: _buildValueProp(context),
                ),
                const SizedBox(height: 32),

                // 3. Feature Highlights
                _SlideIn(
                  controller: _entranceController,
                  delay: 0.3,
                  child: _buildFeatureHighlights(context),
                ),
                const SizedBox(height: 40),

                // 4. Comparison
                _SlideIn(
                  controller: _entranceController,
                  delay: 0.4,
                  child: _buildComparisonSection(context),
                ),
                const SizedBox(height: 40),

                // 5. Price
                if (!isPro && package != null)
                  _SlideIn(
                    controller: _entranceController,
                    delay: 0.5,
                    child: _buildPriceDisplay(context, package),
                  ),

                const SizedBox(height: 40),

                // 6. Footer
                _SlideIn(
                  controller: _entranceController,
                  delay: 0.6,
                  child: _buildFooterLinks(context, proProvider),
                ),
              ],
            ),
          ),

          // Sticky Bottom CTA
          if (!isPro && package != null)
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: _SlideIn(
                controller: _entranceController,
                delay: 0.8,
                fromBottom: true,
                child: Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        AppTheme.getBackground(context).withOpacity(0.0),
                        AppTheme.getBackground(context).withOpacity(0.95),
                        AppTheme.getBackground(context),
                      ],
                      stops: const [0.0, 0.3, 1.0],
                    ),
                  ),
                  child: SafeArea(
                    child: _buildSubscribeButton(context, package, proProvider),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  // ==========================================
  // HERO HEADER
  // ==========================================
  // ==========================================
  // HERO HEADER
  // ==========================================
  Widget _buildHeroHeader(BuildContext context) {
    return Column(
      children: [
        // Glowing Crown Icon with Pulse
        AnimatedBuilder(
          animation: _pulseController,
          builder: (context, child) {
            return Container(
              width: 110,
              height: 110,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    const Color(0xFFFFD700).withOpacity(0.2),
                    Colors.transparent,
                  ],
                ),
                border: Border.all(
                  color: AppTheme.premiumGold.withOpacity(
                    0.5 + (_pulseController.value * 0.3),
                  ),
                  width: 2,
                ),
                boxShadow: [
                  BoxShadow(
                    color: AppTheme.premiumGold.withOpacity(
                      0.3 + (_pulseController.value * 0.2),
                    ),
                    blurRadius: 30 + (_pulseController.value * 10),
                    spreadRadius: 5 + (_pulseController.value * 5),
                  ),
                ],
              ),
              child: const Center(
                child: FaIcon(
                  FontAwesomeIcons.crown,
                  size: 50,
                  color: AppTheme.premiumGold,
                ),
              ),
            );
          },
        ),
        const SizedBox(height: 24),
        Text(
          'PADEL FLOW PRO',
          style: TextStyle(
            fontSize: 32,
            fontWeight: FontWeight.w900,
            letterSpacing: 1.5,
            color: AppTheme.premiumGold,
            shadows: [
              BoxShadow(
                color: AppTheme.premiumGold.withOpacity(0.5),
                blurRadius: 20,
                spreadRadius: 0,
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Unlock the Full Potential',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 16,
            color: Colors.white.withOpacity(0.8),
            fontWeight: FontWeight.w400,
            letterSpacing: 0.5,
          ),
        ),
      ],
    );
  }

  // ==========================================
  // PREDICTABLE VALUE PROP
  // ==========================================
  Widget _buildValueProp(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Text(
        'Experience tournament management without limits. From local games to professional leagues, Padel Flow Pro has you covered.',
        textAlign: TextAlign.center,
        style: TextStyle(
          fontSize: 15,
          height: 1.6,
          color: AppTheme.getTextSecondary(context),
        ),
      ),
    );
  }

  // ==========================================
  // FEATURE HIGHLIGHTS
  // ==========================================
  Widget _buildFeatureHighlights(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppTheme.cardDark.withOpacity(0.6),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.white.withOpacity(0.08)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.3),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        children: [
          _buildFeatureRow(
            context,
            Icons.cloud_sync_rounded,
            '15 Online Tournaments / Month',
            'Real-time cloud sync & live spectator view.',
            isPremium: true,
          ),
          const Divider(color: Colors.white10, height: 32),

          _buildFeatureRow(
            context,
            Icons.devices_rounded,
            '2 Active Devices',
            'Login on phone & tablet simultaneously.',
            isPremium: true,
          ),
          const Divider(color: Colors.white10, height: 32),
          _buildFeatureRow(
            context,
            Icons.workspace_premium_rounded,
            'All Pro Formats',
            'Round Robin, Knockout (Single Elimination), and World Cup (Group Stage + Knockout).',
            isPremium: true,
          ),
          const Divider(color: Colors.white10, height: 32),
          _buildFeatureRow(
            context,
            Icons.groups_rounded,
            'Large Events (32 Players)',
            'Host massive events with up to 32 players.',
            isPremium: true,
          ),
        ],
      ),
    );
  }

  Widget _buildFeatureRow(
    BuildContext context,
    IconData icon,
    String title,
    String subtitle, {
    bool isPremium = false,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color:
                isPremium
                    ? AppTheme.premiumGold.withOpacity(0.15)
                    : Colors.white.withOpacity(0.05),
            borderRadius: BorderRadius.circular(16),
            border:
                isPremium
                    ? Border.all(
                      color: AppTheme.premiumGold.withOpacity(0.3),
                      width: 1,
                    )
                    : null,
          ),
          child: Icon(
            icon,
            color: isPremium ? AppTheme.premiumGold : Colors.white70,
            size: 26,
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: isPremium ? const Color(0xFFFFF8E1) : Colors.white70,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                subtitle,
                style: TextStyle(
                  fontSize: 13,
                  color: AppTheme.getTextSecondary(context),
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ==========================================
  // COMPARISON SECTION
  // ==========================================
  Widget _buildComparisonSection(BuildContext context) {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(height: 1, width: 40, color: Colors.white24),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Text(
                'COMPARE PLANS',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.5,
                  color: AppTheme.getTextSecondary(context),
                ),
              ),
            ),
            Container(height: 1, width: 40, color: Colors.white24),
          ],
        ),
        const SizedBox(height: 24),

        // Header Row
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
            children: [
              const Expanded(flex: 4, child: SizedBox()), // Spacer
              Expanded(
                flex: 2,
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.white10,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: const Text(
                    'FREE',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white70,
                      fontWeight: FontWeight.bold,
                      fontSize: 11,
                    ),
                  ),
                ),
              ),
              const Expanded(
                flex: 2,
                child: SizedBox(
                  child: Text(
                    'PRO',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: AppTheme.premiumGold,
                      fontWeight: FontWeight.w900,
                      fontSize: 12,
                      letterSpacing: 1,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),

        _buildComparisonRow(
          context,
          'Online Tournaments',
          '0',
          '15',
          highlightPro: true,
        ),
        _buildComparisonRow(
          context,
          'Active Devices',
          '1',
          '2',
          highlightPro: true,
        ),
        _buildComparisonRow(
          context,
          'Team Tournaments',
          'No',
          'Yes',
          highlightPro: true,
        ),
        _buildComparisonRow(
          context,
          'Cloud Sync',
          'No',
          'Yes',
          highlightPro: true,
        ),
        _buildComparisonRow(
          context,
          'Max Players',
          '7',
          '32',
          highlightPro: true,
        ),
      ],
    );
  }

  Widget _buildComparisonRow(
    BuildContext context,
    String title,
    String free,
    String pro, {
    bool highlightPro = false,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: AppTheme.cardDark.withOpacity(0.4),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withOpacity(0.03)),
      ),
      child: Row(
        children: [
          Expanded(
            flex: 4,
            child: Text(
              title,
              style: const TextStyle(
                color: Colors.white70,
                fontSize: 14,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              free,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white30,
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              pro,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: highlightPro ? AppTheme.premiumGold : Colors.white,
                fontSize: 14,
                fontWeight: highlightPro ? FontWeight.bold : FontWeight.w500,
                shadows:
                    highlightPro
                        ? [
                          BoxShadow(
                            color: AppTheme.premiumGold.withOpacity(0.6),
                            blurRadius: 8,
                          ),
                        ]
                        : null,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================
  // PRICE DISPLAY
  // ==========================================
  Widget _buildPriceDisplay(BuildContext context, Package package) {
    return Column(
      children: [
        // Promo Badge
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          decoration: BoxDecoration(
            color: AppTheme.premiumGold,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: AppTheme.premiumGold.withOpacity(0.4),
                blurRadius: 12,
              ),
            ],
          ),
          child: const Text(
            '✨ LIMITED TIME OFFER',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w900,
              color: Color(0xFF1A1A1A),
              letterSpacing: 1,
            ),
          ),
        ),
        const SizedBox(height: 16),

        // Price Row
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Text(
                '\$6.99',
                style: const TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  color: Colors.white30,
                  decoration: TextDecoration.lineThrough,
                  decorationColor: Colors.white30,
                  decorationThickness: 2,
                ),
              ),
            ),
            const SizedBox(width: 16),
            Text(
              package.storeProduct.priceString.replaceAll(RegExp(r'\.00$'), ''),
              style: const TextStyle(
                fontSize: 56,
                fontWeight: FontWeight.w900,
                color: Colors.white,
                letterSpacing: -2,
                height: 1,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        const Text(
          'per month',
          style: TextStyle(
            fontSize: 16,
            color: Colors.white54,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          decoration: BoxDecoration(
            color: AppTheme.successGreen.withOpacity(0.15),
            borderRadius: BorderRadius.circular(30),
            border: Border.all(color: AppTheme.successGreen.withOpacity(0.4)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: const [
              Icon(
                Icons.check_circle_outline,
                size: 16,
                color: AppTheme.successGreen,
              ),
              SizedBox(width: 6),
              Text(
                'Cancel Anytime',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.successGreen,
                  letterSpacing: 0.5,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ==========================================
  // FOOTER LINKS
  // ==========================================
  Widget _buildFooterLinks(BuildContext context, ProProvider proProvider) {
    return Column(
      children: [
        if (!proProvider.isPro && !proProvider.isAdmin)
          TextButton(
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
                        success ? AppTheme.successGreen : AppTheme.cardDark,
                  ),
                );
              }
            },
            child: const Text(
              'Restore Purchases',
              style: TextStyle(color: Colors.white54, fontSize: 13),
            ),
          ),
        const SizedBox(height: 10),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _buildLink(
              'Privacy Policy',
              'https://padel-flow.web.app/privacy_policy.html',
            ),
            const SizedBox(width: 20),
            const Text('•', style: TextStyle(color: Colors.white12)),
            const SizedBox(width: 20),
            _buildLink(
              'Terms of Service',
              'https://padel-flow.web.app/privacy_policy.html',
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildLink(String text, String url) {
    return GestureDetector(
      onTap:
          () => launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication),
      child: Text(
        text,
        style: const TextStyle(color: Colors.white30, fontSize: 11),
      ),
    );
  }

  Widget _buildSubscribeButton(
    BuildContext context,
    Package package,
    ProProvider proProvider,
  ) {
    return AnimatedBuilder(
      animation: _pulseController,
      builder: (context, child) {
        return Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: AppTheme.premiumGold.withOpacity(
                  0.3 + (_pulseController.value * 0.2),
                ),
                blurRadius: 20,
                spreadRadius: 2,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed:
                  proProvider.isLoading
                      ? null
                      : () async {
                        final success = await proProvider.purchasePro(package);
                        if (context.mounted && success) {
                          Navigator.pop(context);
                        }
                      },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.premiumGold,
                foregroundColor: const Color(0xFF2D1600), // Rich brown/black
                padding: const EdgeInsets.symmetric(vertical: 20),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                elevation: 0,
              ),
              child:
                  proProvider.isLoading
                      ? const SizedBox(
                        height: 24,
                        width: 24,
                        child: CircularProgressIndicator(
                          color: Colors.black,
                          strokeWidth: 2,
                        ),
                      )
                      : Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: const [
                          Icon(Icons.star, size: 24),
                          SizedBox(width: 12),
                          Text(
                            'UPGRADE TO PRO',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 1.2,
                            ),
                          ),
                        ],
                      ),
            ),
          ),
        );
      },
    );
  }
}

// ==========================================
// ANIMATION HELPERS
// ==========================================

class _SlideIn extends StatelessWidget {
  final AnimationController controller;
  final double delay;
  final Widget child;
  final bool fromBottom;

  const _SlideIn({
    required this.controller,
    required this.delay,
    required this.child,
    this.fromBottom = false,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, child) {
        final start = delay;
        final end = (delay + 0.4).clamp(0.0, 1.0);

        final curve = CurvedAnimation(
          parent: controller,
          curve: Interval(start, end, curve: Curves.easeOutCubic),
        );

        return Opacity(
          opacity: curve.value,
          child: Transform.translate(
            offset: Offset(0, (fromBottom ? 50 : 30) * (1 - curve.value)),
            child: child,
          ),
        );
      },
      child: child,
    );
  }
}

class _AnimatedBackground extends StatelessWidget {
  final AnimationController controller;

  const _AnimatedBackground({required this.controller});

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        // Base Dark Layer
        Container(color: const Color(0xFF0F172A)),

        // Animated Gradient Mesh
        AnimatedBuilder(
          animation: controller,
          builder: (context, child) {
            return Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    const Color(0xFF0F172A),
                    Color.lerp(
                      const Color(0xFF0F172A),
                      const Color(0xFF1E293B),
                      controller.value,
                    )!,
                    const Color(0xFF020617),
                  ],
                ),
              ),
            );
          },
        ),

        // Top-Right Gold Glow Orb
        Positioned(
          top: -100,
          right: -100,
          child: AnimatedBuilder(
            animation: controller,
            builder: (context, child) {
              return Transform.scale(
                scale: 1.0 + (controller.value * 0.2),
                child: Container(
                  width: 400,
                  height: 400,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppTheme.premiumGold.withOpacity(0.05),
                    boxShadow: [
                      BoxShadow(
                        color: AppTheme.premiumGold.withOpacity(0.08),
                        blurRadius: 100,
                        spreadRadius: 50,
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),

        // Bottom-Left Teal Glow Orb
        Positioned(
          bottom: -150,
          left: -100,
          child: AnimatedBuilder(
            animation: controller,
            builder: (context, child) {
              return Transform.translate(
                offset: Offset(0, 50 * controller.value),
                child: Container(
                  width: 500,
                  height: 500,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppTheme.primaryTeal.withOpacity(0.03),
                    boxShadow: [
                      BoxShadow(
                        color: AppTheme.primaryTeal.withOpacity(0.05),
                        blurRadius: 120,
                        spreadRadius: 60,
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
