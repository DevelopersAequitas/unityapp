// ignore_for_file: use_null_aware_elements
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:unity/features/subscription/domain/entities/subscription_plan.dart';
import 'package:unity/features/subscription/presentation/bloc/subscription_bloc.dart';
import 'package:unity/features/subscription/presentation/bloc/subscription_event.dart';
import 'package:unity/features/subscription/presentation/bloc/subscription_state.dart';
import 'package:unity/features/subscription/presentation/widgets/phone_input_dialog.dart';
import 'package:unity/features/subscription/presentation/widgets/subscription_header.dart';
import 'package:unity/features/subscription/presentation/widgets/premium_features_list.dart';
import 'package:unity/features/subscription/presentation/widgets/subscription_plans_options.dart';
import 'package:unity/shared_widgets/app_snackbar.dart';
import 'package:unity/shared_widgets/primary_pill_button.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';

class SubscriptionScreen extends StatelessWidget {
  final void Function(String planCode)? onPurchased;
  final ValueNotifier<String?> _selectedPlanCodeNotifier =
      ValueNotifier<String?>(null);

  SubscriptionScreen({super.key, this.onPurchased});

  static Route<void> route({void Function(String planCode)? onPurchased}) {
    return MaterialPageRoute(
      builder: (_) => BlocProvider(
        create: (_) =>
            SubscriptionBloc.create()..add(const FetchSubscriptionPlansEvent()),
        child: SubscriptionScreen(onPurchased: onPurchased),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    const backgroundColor = Color(0xFFF3F7FD); // Soft spotlight brand blue-gray

    return Scaffold(
      backgroundColor: backgroundColor,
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
                  onPurchased?.call(_selectedPlanCodeNotifier.value ?? '');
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
              SafeArea(
                child: SingleChildScrollView(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24.0,
                      vertical: 12.0,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        const SubscriptionHeader(),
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
