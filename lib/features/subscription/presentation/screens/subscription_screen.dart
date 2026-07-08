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

class SubscriptionScreen extends StatefulWidget {
  final void Function(String planCode)? onPurchased;

  const SubscriptionScreen({super.key, this.onPurchased});

  static Route<void> route({void Function(String planCode)? onPurchased}) {
    return MaterialPageRoute(
      builder: (_) => BlocProvider(
        create: (_) => SubscriptionBloc.create()..add(const FetchSubscriptionPlansEvent()),
        child: SubscriptionScreen(onPurchased: onPurchased),
      ),
    );
  }

  @override
  State<SubscriptionScreen> createState() => _SubscriptionScreenState();
}

class _SubscriptionScreenState extends State<SubscriptionScreen> {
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
    return Scaffold(
      backgroundColor: AppColor.backgroundSecondary,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: AppColor.textPrimary),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(
          'Faster Growth Plan',
          style: AppTypography.headingMedium,
        ),
        centerTitle: true,
      ),
      body: BlocConsumer<SubscriptionBloc, SubscriptionState>(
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
                  widget.onPurchased?.call('');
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
          final isLoading = state is SubscriptionLoading;
          final isCheckingOut = state is SubscriptionCheckoutLoading;

          return Stack(
            children: [
              SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Choose Your Plan',
                      style: AppTypography.headingLarge,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Unlock the full power of collaboration and opportunities',
                      style: AppTypography.body.withColor(AppColor.textSecondary),
                    ),
                    const SizedBox(height: 24),
                    _buildInclusionsCard(),
                    const SizedBox(height: 32),
                    Text(
                      'Which matches perfectly with your journey?',
                      style: AppTypography.title.bold,
                    ),
                    const SizedBox(height: 16),
                    if (isLoading)
                      const Center(
                        child: Padding(
                          padding: EdgeInsets.symmetric(vertical: 40),
                          child: CircularProgressIndicator(strokeWidth: 3),
                        ),
                      )
                    else if (plans.isEmpty && state is SubscriptionError)
                      Center(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 24),
                          child: Column(
                            children: [
                              Text(
                                state.message,
                                style: AppTypography.bodySmall.withColor(AppColor.error),
                                textAlign: TextAlign.center,
                              ),
                              const SizedBox(height: 12),
                              ElevatedButton(
                                onPressed: () {
                                  context.read<SubscriptionBloc>().add(
                                        const FetchSubscriptionPlansEvent(),
                                      );
                                },
                                child: const Text('Retry'),
                              ),
                            ],
                          ),
                        ),
                      )
                    else if (plans.isEmpty)
                      Center(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 24),
                          child: Text(
                            'No active plans available right now.',
                            style: AppTypography.bodySmall.withColor(AppColor.textSecondary),
                          ),
                        ),
                      )
                    else
                      _buildPlansGrid(plans),
                    const SizedBox(height: 40),
                  ],
                ),
              ),
              if (isCheckingOut)
                Container(
                  color: Colors.black.withValues(alpha: 0.3),
                  child: const Center(
                    child: CircularProgressIndicator(),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  List<SubscriptionPlan> _getPlansFromState(SubscriptionState state) {
    if (state is SubscriptionPlansLoaded) return state.plans;
    if (state is SubscriptionCheckoutLoading) return state.plans;
    if (state is SubscriptionCheckoutSuccess) return state.plans;
    if (state is SubscriptionCheckoutError) return state.plans;
    return const [];
  }

  Widget _buildInclusionsCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: AppColor.primary.withValues(alpha: 0.1),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColor.primary.withValues(alpha: 0.04),
            blurRadius: 20,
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
          const SizedBox(height: 20),
          ..._inclusions.map(
            (item) => Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    margin: const EdgeInsets.only(top: 3),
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
                      style: AppTypography.bodyMedium.withColor(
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
    );
  }

  Widget _buildPlansGrid(List<SubscriptionPlan> plans) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth > 600;
        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: isWide ? 3 : 2,
            crossAxisSpacing: 16,
            mainAxisSpacing: 16,
            childAspectRatio: 0.72,
          ),
          itemCount: plans.length,
          itemBuilder: (context, index) {
            final plan = plans[index];
            return _FullScreenPlanCard(
              plan: plan,
              onChoose: () {
                context.read<SubscriptionBloc>().add(StartCheckoutEvent(plan.code));
              },
            );
          },
        );
      },
    );
  }
}

class _FullScreenPlanCard extends StatelessWidget {
  final SubscriptionPlan plan;
  final VoidCallback onChoose;

  const _FullScreenPlanCard({required this.plan, required this.onChoose});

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

  @override
  Widget build(BuildContext context) {
    final isPremium = plan.price > 4000;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(32),
          bottomRight: Radius.circular(32),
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
                ? AppColor.primary.withValues(alpha: 0.12)
                : Colors.black.withValues(alpha: 0.03),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          if (isPremium)
            Positioned(
              top: -40,
              right: -40,
              child: Container(
                width: 120,
                height: 120,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      AppColor.primary.withValues(alpha: 0.12),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
            ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: isPremium
                      ? AppColor.primary.withValues(alpha: 0.04)
                      : AppColor.backgroundLight,
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(32),
                    topRight: Radius.circular(12),
                  ),
                  border: Border(
                    bottom: BorderSide(color: Colors.grey.shade100, width: 1.5),
                  ),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        _formattedPrice,
                        style: AppTypography.headingLarge.copyWith(
                          fontSize: 22,
                          color: AppColor.primary,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                    if (plan.description.trim().isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppColor.primary.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          plan.description.trim(),
                          textAlign: TextAlign.center,
                          style: AppTypography.caption.copyWith(
                            color: AppColor.primary,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    children: [
                      if (_durationText.isNotEmpty) ...[
                        Text(
                          _durationText,
                          style: AppTypography.bodySmall.withColor(AppColor.textSecondary),
                        ),
                        const SizedBox(height: 8),
                      ],
                      const Spacer(),
                      ElevatedButton(
                        onPressed: onChoose,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColor.primary,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          minimumSize: const Size.fromHeight(38),
                        ),
                        child: const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              'Choose',
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                            SizedBox(width: 4),
                            Icon(Icons.arrow_forward_rounded, size: 14),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
