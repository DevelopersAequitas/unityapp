// ignore_for_file: use_null_aware_elements
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:unity/features/subscription/domain/entities/subscription_plan.dart';
import 'package:unity/features/subscription/domain/entities/subscription_history.dart';
import 'package:unity/features/subscription/presentation/bloc/subscription_bloc.dart';
import 'package:unity/features/subscription/presentation/bloc/subscription_event.dart';
import 'package:unity/features/subscription/presentation/bloc/subscription_state.dart';
import 'package:unity/features/subscription/presentation/widgets/phone_input_dialog.dart';
import 'package:unity/features/subscription/presentation/widgets/premium_features_list.dart';
import 'package:unity/features/subscription/presentation/widgets/postpaid_plan_card.dart';
import 'package:unity/features/subscription/presentation/widgets/billing_logs_tab.dart';
import 'package:unity/shared_widgets/app_snackbar.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/services/api_service.dart';
import 'package:unity/services/access_control_service.dart';

class SubscriptionScreen extends StatefulWidget {
  final void Function(String planCode)? onPurchased;
  final bool hideMonthlyPlans;

  const SubscriptionScreen({
    super.key,
    this.onPurchased,
    this.hideMonthlyPlans = false,
  });

  static Route<void> route({
    void Function(String planCode)? onPurchased,
    bool hideMonthlyPlans = false,
  }) {
    return MaterialPageRoute(
      builder: (_) => BlocProvider(
        create: (_) =>
            SubscriptionBloc.create()..add(const FetchSubscriptionPlansEvent()),
        child: SubscriptionScreen(
          onPurchased: onPurchased,
          hideMonthlyPlans: hideMonthlyPlans,
        ),
      ),
    );
  }

  @override
  State<SubscriptionScreen> createState() => _SubscriptionScreenState();
}

class _SubscriptionScreenState extends State<SubscriptionScreen>
    with WidgetsBindingObserver {
  late final ValueNotifier<String?> _selectedPlanCodeNotifier;
  List<SubscriptionHistory>? _cachedHistory;
  bool _hasLaunchedCheckout = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _selectedPlanCodeNotifier = ValueNotifier<String?>(null);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _selectedPlanCodeNotifier.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        backgroundColor: AppColor.postpaidBg,
        appBar: AppBar(
          backgroundColor: AppColor.background,
          elevation: 0.5,
          iconTheme: IconThemeData(color: AppColor.textPrimary),
          title: Text(
            'Subscription',
            style: AppTypography.h3.copyWith(
              color: AppColor.textPrimary,
              fontWeight: FontWeight.bold,
            ),
          ),
          bottom: TabBar(
            labelColor: AppColor.textPrimary,
            unselectedLabelColor: AppColor.textSecondary,
            indicatorColor: AppColor.textPrimary,
            labelStyle: AppTypography.bodyMedium.copyWith(
              fontWeight: FontWeight.bold,
            ),
            unselectedLabelStyle: AppTypography.bodyMedium,
            tabs: const [
              Tab(text: 'Plans'),
              Tab(text: 'Billing Logs'),
            ],
          ),
        ),
        body: BlocConsumer<SubscriptionBloc, SubscriptionState>(
          listener: _handleStateListener,
          builder: (context, state) {
            if (state is SubscriptionPlansLoaded) {
              _cachedHistory = state.history;
            }

            final plans = _getPlansFromState(state);
            final isLoading = state is SubscriptionLoading;
            final isCheckingOut = state is SubscriptionCheckoutLoading;

            final history = _cachedHistory;

            SubscriptionHistory? activeSubscription;
            if (history != null && history.isNotEmpty) {
              final activeHistory = history
                  .where(
                    (h) =>
                        h.status.toLowerCase() == 'active' ||
                        h.status.toLowerCase() == 'paid',
                  )
                  .toList();
              if (activeHistory.isNotEmpty) {
                activeSubscription = activeHistory.first;
              }
            }

            if (plans.isNotEmpty && _selectedPlanCodeNotifier.value == null) {
              final activeSub = activeSubscription;
              if (activeSub != null) {
                final matchingPlan = plans.firstWhere(
                  (p) =>
                      p.name.toLowerCase() ==
                          activeSub.planName.toLowerCase() ||
                      p.code == activeSub.id,
                  orElse: () => plans.first,
                );
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  _selectedPlanCodeNotifier.value = matchingPlan.code;
                });
              } else {
                final initialCode = _getMiddlePlanCode(plans);
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  _selectedPlanCodeNotifier.value = initialCode;
                });
              }
            }

            return TabBarView(
              children: [
                Stack(
                  children: [
                    _buildUpgradePlansTab(plans, activeSubscription, isLoading),
                    if (isCheckingOut)
                      Container(
                        color: AppColor.overlayLight,
                        child: const Center(child: CircularProgressIndicator()),
                      ),
                  ],
                ),
                BillingLogsTab(history: history, isLoading: isLoading),
              ],
            );
          },
        ),
      ),
    );
  }

  void _handleStateListener(
    BuildContext context,
    SubscriptionState state,
  ) async {
    if (state is SubscriptionCheckoutSuccess) {
      final uri = Uri.tryParse(state.checkoutUrl);
      if (uri != null && await canLaunchUrl(uri)) {
        final launched = await launchUrl(
          uri,
          mode: LaunchMode.externalApplication,
        );
        if (launched) {
          _hasLaunchedCheckout = true;
          widget.onPurchased?.call(_selectedPlanCodeNotifier.value ?? '');
        } else if (context.mounted) {
          AppSnackBar.showError(context, 'Unable to open checkout page.');
        }
      } else if (context.mounted) {
        AppSnackBar.showError(
          context,
          'No browser app available to open checkout page.',
        );
      }
    } else if (state is SubscriptionCheckoutError) {
      if (state.message.toLowerCase().contains('phone')) {
        final currentSelection = _selectedPlanCodeNotifier.value;
        if (currentSelection != null) {
          PhoneInputDialog.show(
            context,
            onSubmit: (phone) {
              context.read<SubscriptionBloc>().add(
                StartCheckoutEvent(currentSelection, phone: phone),
              );
            },
          );
        }
      } else {
        AppSnackBar.showError(context, state.message);
      }
    } else if (state is SubscriptionError) {
      AppSnackBar.showError(context, state.message);
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) async {
    if (state == AppLifecycleState.resumed && _hasLaunchedCheckout) {
      _hasLaunchedCheckout = false;

      // Show overlay loader while processing webhook update
      if (mounted) {
        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (_) => const Center(child: CircularProgressIndicator()),
        );
      }

      // Trigger Zoho webhook
      final apiService = ApiService();
      await apiService.triggerZohoWebhook();

      // Wait for backend processing
      await Future.delayed(const Duration(seconds: 2));

      if (mounted) {
        Navigator.pop(context); // Close loader

        // Reload subscription info & history
        context.read<SubscriptionBloc>().add(
          const FetchSubscriptionPlansEvent(),
        );

        // Refresh local user permissions/membership status
        AccessControlService.refreshFromServerIfPossible();
      }
    }
  }

  Widget _buildUpgradePlansTab(
    List<SubscriptionPlan> plans,
    SubscriptionHistory? activeSubscription,
    bool isLoading,
  ) {
    if (isLoading && plans.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    return SingleChildScrollView(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Column(
          children: [
            const SizedBox(height: 12),
            const PremiumFeaturesList(),
            const SizedBox(height: 12),
            ...plans.map((plan) {
              final bool isPlanActive =
                  activeSubscription != null &&
                  (plan.name.toLowerCase() ==
                          activeSubscription.planName.toLowerCase() ||
                      plan.code == activeSubscription.id);

              return PostpaidPlanCard(
                plan: plan,
                isActive: isPlanActive,
                onViewDetailsTap: () => _showPlanDetailsDialog(plan),
                onPayTap: () {
                  _selectedPlanCodeNotifier.value = plan.code;
                  context.read<SubscriptionBloc>().add(
                    StartCheckoutEvent(plan.code),
                  );
                },
              );
            }),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  void _showPlanDetailsDialog(SubscriptionPlan plan) {
    final String pText = plan.price == plan.price.roundToDouble()
        ? '₹${plan.price.toInt()}'
        : '₹${plan.price.toStringAsFixed(2)}';

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: Text(
            plan.name.replaceAll('Unity Peer', 'Global Peer'),
            style: AppTypography.h3.copyWith(
              color: AppColor.textHeading,
              fontWeight: FontWeight.bold,
            ),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Price: $pText',
                style: AppTypography.bodyLarge.copyWith(
                  fontWeight: FontWeight.bold,
                  color: AppColor.postpaidRed,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Features included:',
                style: AppTypography.bodyMedium.copyWith(
                  fontWeight: FontWeight.bold,
                  color: AppColor.textPrimary,
                ),
              ),
              const SizedBox(height: 8),
              _buildBulletDetail(
                'All Activities Unlocked: Events, chat request & deal flow',
              ),
              _buildBulletDetail(
                'Scan & Connect Profiles: Instantly sync connections',
              ),
              _buildBulletDetail(
                'Nearby Collaborations: Search peers location-wise',
              ),
              _buildBulletDetail('Premium Badge: Highlights your credibility'),
              const SizedBox(height: 12),
              Text(
                plan.description,
                style: AppTypography.caption.copyWith(
                  color: AppColor.textSecondary,
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(
                'Close',
                style: AppTypography.button.copyWith(
                  color: AppColor.textPrimary,
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildBulletDetail(String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '• ',
            style: AppTypography.bodyMedium.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          Expanded(
            child: Text(
              text,
              style: AppTypography.caption.copyWith(
                color: AppColor.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  List<SubscriptionPlan> _getPlansFromState(SubscriptionState state) {
    List<SubscriptionPlan> plans = const [];
    if (state is SubscriptionPlansLoaded) {
      plans = state.plans;
    } else if (state is SubscriptionCheckoutLoading) {
      plans = state.plans;
    } else if (state is SubscriptionCheckoutSuccess) {
      plans = state.plans;
    } else if (state is SubscriptionCheckoutError) {
      plans = state.plans;
    }
    if (widget.hideMonthlyPlans) {
      plans = plans.where((plan) {
        final nameLower = '${plan.code} ${plan.name} ${plan.description}'
            .toLowerCase();
        return !nameLower.contains('1 month') &&
            !nameLower.contains('1-month') &&
            !nameLower.contains('1month') &&
            !nameLower.contains('monthly');
      }).toList();
    }
    return List<SubscriptionPlan>.from(plans);
  }

  String? _getMiddlePlanCode(List<SubscriptionPlan> plans) {
    for (final plan in plans) {
      if (plan.name.toLowerCase().contains('month') ||
          plan.name.toLowerCase().contains('monthly')) {
        return plan.code;
      }
    }
    return plans.isNotEmpty ? plans[0].code : null;
  }
}
