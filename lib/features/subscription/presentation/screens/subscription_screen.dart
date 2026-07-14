// ignore_for_file: use_null_aware_elements
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:intl/intl.dart';

import 'package:unity/features/subscription/domain/entities/subscription_plan.dart';
import 'package:unity/features/subscription/domain/entities/subscription_history.dart';
import 'package:unity/features/subscription/presentation/bloc/subscription_bloc.dart';
import 'package:unity/features/subscription/presentation/bloc/subscription_event.dart';
import 'package:unity/features/subscription/presentation/bloc/subscription_state.dart';
import 'package:unity/features/subscription/presentation/widgets/phone_input_dialog.dart';
import 'package:unity/features/subscription/presentation/widgets/premium_features_list.dart';
import 'package:unity/features/subscription/presentation/widgets/subscription_plans_options.dart';
import 'package:unity/shared_widgets/app_snackbar.dart';
import 'package:unity/shared_widgets/primary_pill_button.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';

class SubscriptionScreen extends StatefulWidget {
  final void Function(String planCode)? onPurchased;

  const SubscriptionScreen({super.key, this.onPurchased});

  static Route<void> route({void Function(String planCode)? onPurchased}) {
    return MaterialPageRoute(
      builder: (_) => BlocProvider(
        create: (_) => SubscriptionBloc.create()
          ..add(const FetchSubscriptionPlansEvent()),
        child: SubscriptionScreen(onPurchased: onPurchased),
      ),
    );
  }

  @override
  State<SubscriptionScreen> createState() => _SubscriptionScreenState();
}

class _SubscriptionScreenState extends State<SubscriptionScreen> {
  late final ValueNotifier<String?> _selectedPlanCodeNotifier;

  @override
  void initState() {
    super.initState();
    _selectedPlanCodeNotifier = ValueNotifier<String?>(null);
  }

  @override
  void dispose() {
    _selectedPlanCodeNotifier.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const backgroundColor = Color(0xFFF3F7FD); // Soft spotlight brand blue-gray

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        backgroundColor: backgroundColor,
        appBar: AppBar(
          backgroundColor: backgroundColor,
          elevation: 0,
          iconTheme: const IconThemeData(color: Colors.black),
          title: const Text(
            'Subscription',
            style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold),
          ),
          bottom: const TabBar(
            labelColor: Colors.black,
            unselectedLabelColor: Colors.grey,
            indicatorColor: Colors.black,
            tabs: [
              Tab(text: 'Upgrade Plans'),
              Tab(text: 'Billing Logs'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            BlocConsumer<SubscriptionBloc, SubscriptionState>(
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
                  widget.onPurchased?.call(_selectedPlanCodeNotifier.value ?? '');
                } else {
                  if (context.mounted) {
                    AppSnackBar.showError(
                      context,
                      'Unable to open checkout page.',
                    );
                  }
                }
              } else {
                if (context.mounted) {
                  AppSnackBar.showError(
                    context,
                    'No browser app available to open checkout page.',
                  );
                }
              }
            } else {
              AppSnackBar.showError(context, 'Invalid checkout URL.');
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
        },
        builder: (context, state) {
          final plans = _getPlansFromState(state);
          final isLoading = state is SubscriptionLoading;
          final isCheckingOut = state is SubscriptionCheckoutLoading;

          return Stack(
            children: [
              SingleChildScrollView(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24.0,
                    vertical: 12.0,
                  ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        // const SizedBox(height: 24),
                        // const PremiumBadgeWidget(),
                        // const SizedBox(height: 32),
                        // const AwardBanner(),
                        const SizedBox(height: 16),
                        const PremiumFeaturesList(),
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
                                    style: AppTypography.bodySmall.copyWith(
                                      color: AppColor.error,
                                    ),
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
                                style: AppTypography.bodyMedium.copyWith(
                                  color: AppColor.textSecondary,
                                ),
                              ),
                            ),
                          )
                        else
                          ValueListenableBuilder<String?>(
                            valueListenable: _selectedPlanCodeNotifier,
                            builder: (context, selectedPlanCode, _) {
                              if (selectedPlanCode == null &&
                                  plans.isNotEmpty) {
                                final initialCode = _getMiddlePlanCode(plans);
                                WidgetsBinding.instance.addPostFrameCallback((
                                  _,
                                ) {
                                  if (_selectedPlanCodeNotifier.value == null) {
                                    _selectedPlanCodeNotifier.value =
                                        initialCode;
                                  }
                                });
                              }

                              return Column(
                                children: [
                                  SubscriptionPlansOptions(
                                    plans: plans,
                                    selectedPlanCode: selectedPlanCode,
                                    onPlanSelected: (code) {
                                      _selectedPlanCodeNotifier.value = code;
                                    },
                                  ),
                                  const SizedBox(height: 16),
                                  if (selectedPlanCode != null)
                                    SizedBox(
                                      width: double.infinity,
                                      height: 60,
                                      child: PrimaryPillButton(
                                        label: "Upgrade Membership Now",
                                        isAnimated: false,
                                        isLoading: isCheckingOut,
                                        borderRadius: 30.0,
                                        height: 60.0,
                                        backgroundColor: Colors.black,
                                        textStyle: AppTypography.button
                                            .copyWith(color: Colors.white),
                                        onPressed: () {
                                          context.read<SubscriptionBloc>().add(
                                            StartCheckoutEvent(
                                              selectedPlanCode,
                                            ),
                                          );
                                        },
                                      ),
                                    ),
                                ],
                              );
                            },
                          ),
                        // const SizedBox(height: 16),
                        // if (plans.isNotEmpty)
                        //   Text(
                        //     "No commitment. Cancel anytime",
                        //     style: AppTypography.bodySmall.copyWith(
                        //       color: AppColor.textSecondary,
                        //     ),
                        //   ),
                        const SizedBox(height: 24),
                      ],
                    ),
                  ),
                ),
              if (isCheckingOut)
                Container(
                  color: Colors.black.withValues(alpha: 0.3),
                  child: const Center(child: CircularProgressIndicator()),
                ),
            ],
          );
        },
      ),
      _buildBillingLogsTab(),
      ],
    ),
    ),
    );
  }

  Widget _buildBillingLogsTab() {
    return BlocBuilder<SubscriptionBloc, SubscriptionState>(
      builder: (context, state) {
        List<SubscriptionHistory>? history;
        if (state is SubscriptionPlansLoaded) {
          history = state.history;
        } else if (state is SubscriptionCheckoutLoading) {
          history = (state as dynamic).history; // if added, otherwise null
        }
        
        if (state is SubscriptionLoading && history == null) {
          return const Center(child: CircularProgressIndicator());
        }
        
        if (history == null) {
          return const Center(child: CircularProgressIndicator());
        }

        if (history.isEmpty) {
          return Center(
            child: Text(
              'No billing history found.',
              style: AppTypography.bodyMedium.copyWith(color: AppColor.textSecondary),
            ),
          );
        }

        return ListView.separated(
          padding: const EdgeInsets.all(24.0),
          itemCount: history.length,
          separatorBuilder: (_, __) => const SizedBox(height: 12),
          itemBuilder: (context, index) {
            final item = history![index];
            final dateFormat = DateFormat('MMM d, yyyy');
            
            final purchaseDate = item.startsAt != null 
                ? dateFormat.format(item.startsAt!) 
                : 'Unknown';
            
            String validityStr = '';
            if (item.startsAt != null && item.endsAt != null) {
              validityStr = 'Valid: ${dateFormat.format(item.startsAt!)} - ${dateFormat.format(item.endsAt!)}';
            } else if (item.status.isNotEmpty) {
              validityStr = 'Status: ${item.status.toUpperCase()}';
            }

            return _buildHistoryLogItem(
              item.planName,
              purchaseDate,
              validityStr,
              isCircle: item.isCirclePayment,
            );
          },
        );
      },
    );
  }

  Widget _buildHistoryLogItem(String planName, String purchaseDate, String validityStr, {bool isCircle = false}) {
    return Container(
      padding: const EdgeInsets.all(16.0),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColor.borderLight),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: isCircle ? Colors.purple.shade50 : AppColor.primary.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(
              isCircle ? Icons.groups_rounded : Icons.workspace_premium_rounded, 
              size: 24, 
              color: isCircle ? Colors.purple : AppColor.primary,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        planName,
                        style: TextStyle(
                          color: AppColor.textHeading,
                          fontWeight: FontWeight.w600,
                          fontSize: 15,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      purchaseDate,
                      style: TextStyle(
                        color: AppColor.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: isCircle ? Colors.purple.shade50 : Colors.blue.shade50,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        isCircle ? 'Circle' : 'Plan',
                        style: TextStyle(
                          color: isCircle ? Colors.purple.shade700 : Colors.blue.shade700,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        validityStr,
                        style: TextStyle(
                          color: AppColor.textSecondary,
                          fontSize: 12,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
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
