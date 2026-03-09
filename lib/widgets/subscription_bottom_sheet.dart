import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/services/api_service.dart';
import 'package:url_launcher/url_launcher.dart';

/// Lightweight, design-only representation of a subscription plan.
/// This is purely for UI; it has no backend or payment integration.
class _SubscriptionPlan {
  final String code;
  final String name;
  final double price;
  final String description;

  const _SubscriptionPlan({
    required this.code,
    required this.name,
    required this.price,
    required this.description,
  });
}

// ─────────────────────────────────────────────────────────────────────────────
// Public entry-point
// ─────────────────────────────────────────────────────────────────────────────

Future<void> showSubscriptionBottomSheet(
  BuildContext context, {
  void Function(String planCode)? onPurchased,
}) async {
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _SubscriptionSheet(onPurchased: onPurchased),
  );
}

// ─────────────────────────────────────────────────────────────────────────────
// Sheet widget
// ─────────────────────────────────────────────────────────────────────────────

class _SubscriptionSheet extends StatefulWidget {
  final void Function(String planCode)? onPurchased;
  const _SubscriptionSheet({this.onPurchased});

  @override
  State<_SubscriptionSheet> createState() => _SubscriptionSheetState();
}

class _SubscriptionSheetState extends State<_SubscriptionSheet> {
  final ApiService _apiService = ApiService();

  // Plans fetched from backend.
  List<_SubscriptionPlan> _plans = [];
  bool _isLoadingPlans = true;
  String? _plansError;

  static const _inclusions = [
    'Unlimited access to Peer Profiles',
    'Direct messaging with Peers',
    'Post unlimited collaboration requests',
    'Promote your business on the timeline daily',
    'Join Peers Global meetings',
    'Connect across cities and countries',
    'Build visibility, credibility and many more....',
  ];

  @override
  void initState() {
    super.initState();
    _fetchPlans();
  }

  // ── Build ──────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);

    return Container(
      constraints: BoxConstraints(maxHeight: mq.size.height * 0.90),
      decoration: const BoxDecoration(
        color: AppColor.background,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _buildHandle(),
          _buildHeader(context),
          Flexible(
            child: SingleChildScrollView(
              padding: EdgeInsets.only(
                left: 20,
                right: 20,
                bottom: mq.viewInsets.bottom + 24,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildSubtitle(),
                  const SizedBox(height: 16),
                  _buildInclusionsCard(),
                  const SizedBox(height: 24),
                  _buildPlansSection(),
                  const SizedBox(height: 8),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _fetchPlans() async {
    setState(() {
      _isLoadingPlans = true;
      _plansError = null;
    });

    try {
      final response = await _apiService.get('/zoho/plans', requiresAuth: true);
      if (response.statusCode == 200) {
        final body = jsonDecode(response.body) as Map<String, dynamic>;
        final data = body['data'] as Map<String, dynamic>?;
        final plans = data?['plans'] as List<dynamic>? ?? [];

        final fetched = plans
            .whereType<Map<String, dynamic>>()
            .where((p) => (p['status'] ?? '').toString().toLowerCase() == 'active')
            .map(
              (p) => _SubscriptionPlan(
                code: p['plan_code']?.toString() ?? '',
                name: p['name']?.toString() ?? '',
                price: (p['price'] is num)
                    ? (p['price'] as num).toDouble()
                    : double.tryParse(p['price']?.toString() ?? '0') ?? 0,
                description: p['description']?.toString() ?? '',
              ),
            )
            .toList();

        setState(() {
          _plans = fetched;
          _isLoadingPlans = false;
        });
      } else {
        setState(() {
          _isLoadingPlans = false;
          _plansError = 'Unable to load plans. Please try again.';
        });
      }
    } catch (_) {
      setState(() {
        _isLoadingPlans = false;
        _plansError = 'Unable to load plans. Please check your connection.';
      });
    }
  }

  Future<void> _startCheckout(_SubscriptionPlan plan) async {
    // Optimistic small loading indicator via SnackBar.
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Opening checkout for ${plan.name}...',
          style: AppTypography.body.withColor(Colors.white),
        ),
        duration: const Duration(seconds: 2),
        backgroundColor: AppColor.textHeading,
      ),
    );

    try {
      final response = await _apiService.post(
        '/billing/checkout',
        requiresAuth: true,
        body: {'plan_code': plan.code},
      );

      if (!mounted) return;

      if (response.statusCode == 200 || response.statusCode == 201) {
        final body = jsonDecode(response.body) as Map<String, dynamic>;
        final data = body['data'] as Map<String, dynamic>?;
        final checkoutUrl = data?['checkout_url']?.toString();

        if (checkoutUrl != null && checkoutUrl.isNotEmpty) {
          final uri = Uri.parse(checkoutUrl);
          final launched =
              await launchUrl(uri, mode: LaunchMode.externalApplication);
          if (!launched) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  'Unable to open checkout. Please try again.',
                  style: AppTypography.body.withColor(Colors.white),
                ),
                backgroundColor: AppColor.error,
              ),
            );
          } else {
            // Notify caller which plan initiated checkout, if handler provided.
            widget.onPurchased?.call(plan.code);
          }
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Checkout URL missing. Please try again.',
                style: AppTypography.body.withColor(Colors.white),
              ),
              backgroundColor: AppColor.error,
            ),
          );
        }
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Unable to start checkout. Please try again.',
              style: AppTypography.body.withColor(Colors.white),
            ),
            backgroundColor: AppColor.error,
          ),
        );
      }
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Network error while starting checkout.',
            style: AppTypography.body.withColor(Colors.white),
          ),
          backgroundColor: AppColor.error,
        ),
      );
    }
  }

  // ── Internal builders ──────────────────────────────────────────────────────

  Widget _buildHandle() {
    return Padding(
      padding: const EdgeInsets.only(top: 10, bottom: 4),
      child: Container(
        width: 44,
        height: 4,
        decoration: BoxDecoration(
          color: AppColor.borderMedium,
          borderRadius: BorderRadius.circular(999),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 12, 4),
      child: Row(
        children: [
          Expanded(
            child: Text(
              'Choose Your Faster Growth Plan',
              style: AppTypography.headingMedium,
            ),
          ),
          IconButton(
            icon: const Icon(Icons.close, color: AppColor.textSecondary),
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      ),
    );
  }

  Widget _buildSubtitle() {
    return Text(
      'Unlock the full power of collaboration and opportunities',
      style: AppTypography.body.withColor(AppColor.textSecondary),
    );
  }

  Widget _buildInclusionsCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColor.primaryUltraLight,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColor.primary.withOpacity(0.18), width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Inclusions',
            style: AppTypography.title.bold.withColor(AppColor.primary),
          ),
          const SizedBox(height: 10),
          ..._inclusions.map(
            (item) => Padding(
              padding: const EdgeInsets.only(bottom: 7),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.check_circle_outline_rounded,
                      color: AppColor.primary, size: 17),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(item, style: AppTypography.body),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPlansSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Select a Plan', style: AppTypography.title.bold),
        const SizedBox(height: 14),
        if (_isLoadingPlans)
          const Center(
            child: Padding(
              padding: EdgeInsets.symmetric(vertical: 24),
              child: CircularProgressIndicator(strokeWidth: 2.6),
            ),
          )
        else if (_plansError != null)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Text(
              _plansError!,
              style: AppTypography.bodySmall
                  .withColor(AppColor.error),
            ),
          )
        else if (_plans.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Text(
              'No active plans available right now.',
              style: AppTypography.bodySmall
                  .withColor(AppColor.textSecondary),
            ),
          )
        else
          _buildPlanCards(),
      ],
    );
  }

  Widget _buildPlanCards() {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        childAspectRatio: 0.72,
      ),
      itemCount: _plans.length,
      itemBuilder: (context, index) {
        final plan = _plans[index];
        return _PlanCard(
          plan: plan,
          onChoose: () {
            _startCheckout(plan);
          },
        );
      },
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Plan card
// ─────────────────────────────────────────────────────────────────────────────

class _PlanCard extends StatelessWidget {
  final _SubscriptionPlan plan;
  final VoidCallback onChoose;

  const _PlanCard({
    required this.plan,
    required this.onChoose,
  });

  String get _formattedPrice {
    // Simple, clean formatting: always two decimals, with a space after ₹.
    // Example: 5000 -> ₹ 5000.00
    return '₹ ${plan.price.toStringAsFixed(2)}';
  }

  /// Cleaned, user-facing title. Shows only the core duration/plan text,
  /// hides suffixes like "– Unity Peer Only" or "Peers Global –".
  String get _displayName {
    var name = plan.name;

    // Normalise different dash characters.
    name = name.replaceAll('–', '-');

    // If name contains "Unity Peer Only", keep only the left side.
    if (name.toLowerCase().contains('unity peer only')) {
      name = name.split('-').first.trim();
    }

    // If name starts with "Peers Global", keep the part after the dash.
    if (name.toLowerCase().startsWith('peers global')) {
      final parts = name.split('-');
      if (parts.length > 1) {
        name = parts.last.trim();
      }
    }

    return name.isEmpty ? plan.name : name;
  }

  /// Short description: show backend description if present, otherwise nothing.
  /// Avoids repeating phrases like "Unity Peer Only".
  String get _displayDescription {
    final desc = plan.description.trim();
    if (desc.isEmpty) return '';
    if (desc.toLowerCase().contains('unity peer only')) {
      return desc.replaceAll(RegExp(r'unity peer only', caseSensitive: false), '').trim();
    }
    return desc;
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.grey.shade200, width: 1),
        boxShadow: const [
          BoxShadow(
            color: Color(0x14000000),
            blurRadius: 10,
            offset: Offset(0, 4),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Top colored area with drip effect (matches reference UI).
          ClipPath(
            clipper: _DripClipper(),
            child: Container(
              color: AppColor.primary,
              padding:
                  const EdgeInsets.symmetric(vertical: 20, horizontal: 8),
              alignment: Alignment.center,
              child: Text(
                _formattedPrice,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                  height: 1.2,
                ),
              ),
            ),
          ),
          // White body with duration + GST text, and button.
          Container(
            color: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Text(
                  _displayName,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: AppColor.textBody,
                    height: 1.3,
                  ),
                ),
                if (_displayDescription.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    _displayDescription,
                    textAlign: TextAlign.center,
                      maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontSize: 12,
                      color: AppColor.textSecondary,
                      height: 1.3,
                    ),
                  ),
                ],
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: onChoose,
                    style: ElevatedButton.styleFrom(
                        backgroundColor: AppColor.primary,
                        foregroundColor: Colors.white,
                        disabledBackgroundColor:
                            AppColor.primary.withOpacity(0.6),
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 8),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(25),
                        ),
                      ),
                    child: const Text(
                      'CHOOSE',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Creates the dripping bottom edge for the colored price header,
/// to closely match the reference subscription card design.
class _DripClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    final path = Path();

    // Start at top‑left.
    path.moveTo(0, 0);
    // Top edge (straight).
    path.lineTo(size.width, 0);
    // Right edge straight down to where the curve starts.
    path.lineTo(size.width, size.height * 0.45);

    // Base line where the drips attach and depth of each drip.
    final baseY = size.height * 0.75;
    final dripHeight = size.height * 0.90; // how deep the curve drops

    // We create 3 smooth, rounded "drops" using quadratic beziers.
    final segment = size.width / 3;

    // From right → 1st drip valley
    path.quadraticBezierTo(
      size.width - segment * 0.5,
      baseY + dripHeight,
      size.width - segment,
      baseY,
    );

    // 2nd drip valley
    path.quadraticBezierTo( 
      size.width - segment * 1.5,
      baseY + dripHeight,
      size.width - segment * 2,
      baseY,
    );

    // 3rd drip valley towards the left edge
    path.quadraticBezierTo(
      size.width - segment * 2.1,
      baseY + dripHeight,
      0,
      baseY,
    );

    // Close shape up the left edge back to start.
    path.lineTo(0, 0);

    return path;
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}

