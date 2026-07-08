import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/features/subscription/domain/entities/subscription_plan.dart';
import 'package:unity/features/subscription/presentation/bloc/subscription_bloc.dart';
import 'package:unity/features/subscription/presentation/bloc/subscription_event.dart';
import 'package:unity/features/subscription/presentation/bloc/subscription_state.dart';
import 'package:unity/shared_widgets/app_snackbar.dart';
import 'package:url_launcher/url_launcher.dart';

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
    builder: (_) => BlocProvider(
      create: (_) => SubscriptionBloc.create()..add(const FetchSubscriptionPlansEvent()),
      child: _SubscriptionSheet(onPurchased: onPurchased),
    ),
  );
}

// ─────────────────────────────────────────────────────────────────────────────
// Sheet widget
// ─────────────────────────────────────────────────────────────────────────────

class _SubscriptionSheet extends StatelessWidget {
  final void Function(String planCode)? onPurchased;

  const _SubscriptionSheet({this.onPurchased});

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
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);

    return BlocConsumer<SubscriptionBloc, SubscriptionState>(
      listener: (context, state) async {
        if (state is SubscriptionCheckoutSuccess) {
          final uri = Uri.tryParse(state.checkoutUrl);
          if (uri != null) {
            final canOpen = await canLaunchUrl(uri);
            if (canOpen) {
              final launched = await launchUrl(
                uri,
                mode: LaunchMode.externalApplication,
              );
              if (launched) {
                onPurchased?.call('');
              } else {
                if (context.mounted) {
                  AppSnackBar.showError(context, 'Unable to open checkout page.');
                }
              }
            } else {
              if (context.mounted) {
                AppSnackBar.showError(context, 'No browser app available to open checkout page.');
              }
            }
          } else {
            AppSnackBar.showError(context, 'Invalid checkout URL.');
          }
        } else if (state is SubscriptionCheckoutError) {
          AppSnackBar.showError(context, state.message);
        } else if (state is SubscriptionError) {
          AppSnackBar.showError(context, state.message);
        }
      },
      builder: (context, state) {
        final plans = _getPlansFromState(state);
        final isLoadingPlans = state is SubscriptionLoading;
        final isCheckingOut = state is SubscriptionCheckoutLoading;

        return Stack(
          children: [
            Container(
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
                          _buildPlansSection(context, plans, isLoadingPlans, state),
                          const SizedBox(height: 8),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (isCheckingOut)
              Positioned.fill(
                child: Container(
                  decoration: const BoxDecoration(
                    color: Colors.black38,
                    borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
                  ),
                  child: const Center(
                    child: CircularProgressIndicator(),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }

  List<SubscriptionPlan> _getPlansFromState(SubscriptionState state) {
    if (state is SubscriptionPlansLoaded) return state.plans;
    if (state is SubscriptionCheckoutLoading) return state.plans;
    if (state is SubscriptionCheckoutSuccess) return state.plans;
    if (state is SubscriptionCheckoutError) return state.plans;
    return const [];
  }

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
    return TweenAnimationBuilder<double>(
      duration: const Duration(milliseconds: 600),
      curve: Curves.easeOutQuart,
      tween: Tween<double>(begin: 0.0, end: 1.0),
      builder: (context, value, child) {
        return Transform.translate(
          offset: Offset(0, 30 * (1 - value)),
          child: Opacity(opacity: value, child: child),
        );
      },
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: AppColor.primary.withValues(alpha: 0.1),
            width: 1.5,
          ),
          boxShadow: [
            BoxShadow(
              color: AppColor.primary.withValues(alpha: 0.04),
              blurRadius: 15,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppColor.primary.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.star_rounded,
                    color: AppColor.primary,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  'Includes',
                  style: AppTypography.title.bold.withColor(
                    AppColor.textHeading,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            ..._inclusions.map(
              (item) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      margin: const EdgeInsets.only(top: 2),
                      decoration: const BoxDecoration(
                        color: AppColor.primary,
                        shape: BoxShape.circle,
                      ),
                      padding: const EdgeInsets.all(3),
                      child: const Icon(
                        Icons.check,
                        color: Colors.white,
                        size: 10,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        item,
                        style: AppTypography.bodySmall.withColor(
                          AppColor.textSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPlansSection(
    BuildContext context,
    List<SubscriptionPlan> plans,
    bool isLoadingPlans,
    SubscriptionState state,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Which matches perfectly with your journey?',
          style: AppTypography.title.bold,
        ),
        const SizedBox(height: 14),
        if (isLoadingPlans)
          const Center(
            child: Padding(
              padding: EdgeInsets.symmetric(vertical: 24),
              child: CircularProgressIndicator(strokeWidth: 2.6),
            ),
          )
        else if (plans.isEmpty && state is SubscriptionError)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Text(
              state.message,
              style: AppTypography.bodySmall.withColor(AppColor.error),
            ),
          )
        else if (plans.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Text(
              'No active plans available right now.',
              style: AppTypography.bodySmall.withColor(AppColor.textSecondary),
            ),
          )
        else
          _buildPlanCards(context, plans),
      ],
    );
  }

  Widget _buildPlanCards(BuildContext context, List<SubscriptionPlan> plans) {
    return LayoutBuilder(
      builder: (context, constraints) {
        const double spacing = 16.0;

        final List<Widget> rows = [];
        for (int i = 0; i < plans.length; i += 2) {
          final rowChildren = <Widget>[];
          for (int j = 0; j < 2; j++) {
            if (i + j < plans.length) {
              final index = i + j;
              final plan = plans[index];
              rowChildren.add(
                Expanded(
                  child: TweenAnimationBuilder<double>(
                    duration: Duration(milliseconds: 400 + (index * 200)),
                    curve: Curves.easeOutBack,
                    tween: Tween<double>(begin: 0.0, end: 1.0),
                    builder: (context, value, child) {
                      return Transform.scale(
                        scale: 0.85 + (0.15 * value),
                        child: Opacity(
                          opacity: value.clamp(0.0, 1.0),
                          child: child,
                        ),
                      );
                    },
                    child: _PlanCard(
                      plan: plan,
                      onChoose: () {
                        context.read<SubscriptionBloc>().add(
                              StartCheckoutEvent(plan.code),
                            );
                      },
                    ),
                  ),
                ),
              );
            } else {
              rowChildren.add(const Expanded(child: SizedBox.shrink()));
            }
            if (j == 0) {
              rowChildren.add(const SizedBox(width: spacing));
            }
          }

          rows.add(
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: rowChildren,
              ),
            ),
          );

          if (i + 2 < plans.length) {
            rows.add(const SizedBox(height: spacing));
          }
        }

        return Column(children: rows);
      },
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Plan card
// ─────────────────────────────────────────────────────────────────────────────

class _PlanCard extends StatelessWidget {
  final SubscriptionPlan plan;
  final VoidCallback onChoose;

  const _PlanCard({required this.plan, required this.onChoose});

  String get _formattedPrice {
    final rounded = plan.price.roundToDouble();
    if (plan.price == rounded) {
      final rupees = rounded.toInt().toString().replaceAllMapped(
        RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
        (m) => '${m[1]},',
      );
      return '₹ $rupees';
    }
    return '₹ ${plan.price.toStringAsFixed(2)}';
  }

  String get _durationText {
    final lowerName = plan.name.toLowerCase();
    if (lowerName.contains('1-month')) return '1 Month';
    if (lowerName.contains('1-year')) return '1 Year';
    if (lowerName.contains('2-year')) return '2 Years';
    final regex = RegExp(r'(\d+)\s*-\s*(month|year)', caseSensitive: false);
    final match = regex.firstMatch(lowerName);
    if (match != null) {
      final num = match.group(1);
      final unit = match.group(2)!.toLowerCase();
      return '$num ${unit[0].toUpperCase()}${unit.substring(1)}${num != "1" && unit == "year" ? "s" : ""}';
    }
    return '';
  }

  String get _displayDescription {
    return plan.description.trim();
  }

  @override
  Widget build(BuildContext context) {
    final isPremium = plan.price > 4000;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(40),
          bottomRight: Radius.circular(40),
          topRight: Radius.circular(12),
          bottomLeft: Radius.circular(12),
        ),
        border: Border.all(
          color: isPremium
              ? AppColor.primary.withValues(alpha: 0.3)
              : Colors.grey.shade200,
          width: isPremium ? 2.0 : 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: isPremium
                ? AppColor.primary.withValues(alpha: 0.15)
                : Colors.black.withValues(alpha: 0.04),
            blurRadius: 30,
            spreadRadius: isPremium ? 4 : 0,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          if (isPremium)
            Positioned(
              top: -50,
              right: -50,
              child: Container(
                width: 150,
                height: 150,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      AppColor.primary.withValues(alpha: 0.1),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
            ),
          Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                padding: const EdgeInsets.only(
                  top: 20,
                  left: 16,
                  right: 16,
                  bottom: 16,
                ),
                decoration: BoxDecoration(
                  color: isPremium
                      ? AppColor.primary.withValues(alpha: 0.04)
                      : AppColor.backgroundLight,
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(40),
                    topRight: Radius.circular(12),
                  ),
                  border: Border(
                    bottom: BorderSide(color: Colors.grey.shade100, width: 1.5),
                  ),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: ShaderMask(
                        shaderCallback: (bounds) => LinearGradient(
                          colors: isPremium
                              ? [AppColor.primary, const Color(0xFF6B4EE6)]
                              : [AppColor.textHeading, AppColor.textHeading],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ).createShader(bounds),
                        child: Text(
                          _formattedPrice,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.w900,
                            color: isPremium ? Colors.white : AppColor.textHeading,
                            height: 1.1,
                            letterSpacing: -1.0,
                          ),
                        ),
                      ),
                    ),
                    if (_displayDescription.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      Container(
                        alignment: Alignment.center,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: AppColor.primary.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          _displayDescription,
                          textAlign: TextAlign.center,
                          style: AppTypography.labelSmall.copyWith(
                            color: AppColor.primary,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.max,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      if (_durationText.isNotEmpty) ...[
                        Container(
                          alignment: Alignment.topCenter,
                          child: Text(
                            _durationText,
                            textAlign: TextAlign.center,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.bodySmall.copyWith(
                              color: AppColor.textSecondary,
                              height: 1.5,
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                      ] else ...[
                        const SizedBox(height: 4),
                      ],
                      const Spacer(),
                      Container(
                        width: double.infinity,
                        decoration: BoxDecoration(
                          borderRadius: const BorderRadius.only(
                            topLeft: Radius.circular(20),
                            bottomRight: Radius.circular(20),
                            topRight: Radius.circular(6),
                            bottomLeft: Radius.circular(6),
                          ),
                          gradient: const LinearGradient(
                            colors: [AppColor.primary, Color(0xFF5331E6)],
                            begin: Alignment.centerLeft,
                            end: Alignment.centerRight,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: AppColor.primary.withValues(alpha: 0.3),
                              blurRadius: 10,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: ElevatedButton(
                          onPressed: onChoose,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.transparent,
                            foregroundColor: Colors.white,
                            shadowColor: Colors.transparent,
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            shape: const RoundedRectangleBorder(
                              borderRadius: BorderRadius.only(
                                topLeft: Radius.circular(20),
                                bottomRight: Radius.circular(20),
                                topRight: Radius.circular(6),
                                bottomLeft: Radius.circular(6),
                              ),
                            ),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                'Go',
                                style: AppTypography.label.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                  fontSize: 14,
                                ),
                              ),
                              const SizedBox(width: 8),
                              const Icon(
                                Icons.arrow_forward_rounded,
                                size: 16,
                                color: Colors.white,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: ClipRRect(
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(40),
                topRight: Radius.circular(12),
              ),
              child: Container(
                height: 5,
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [AppColor.primary, Color(0xFF6B4EE6)],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
