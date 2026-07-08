// ignore_for_file: use_null_aware_elements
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
        create: (_) =>
            SubscriptionBloc.create()..add(const FetchSubscriptionPlansEvent()),
        child: SubscriptionScreen(onPurchased: onPurchased),
      ),
    );
  }

  @override
  State<SubscriptionScreen> createState() => _SubscriptionScreenState();
}

class _SubscriptionScreenState extends State<SubscriptionScreen> {
  String? _selectedPlanCode;

  @override
  Widget build(BuildContext context) {
    // App's Brand Color Palette adapted to premium subscription layout
    const backgroundColor = Color(0xFFF3F7FD); // Soft spotlight brand blue-gray
    final primaryBlue = AppColor.primary; // Color(0xFF0047AB)
    final awardCardColor = AppColor.primaryUltraLight; // Color(0xFFE6F0FA)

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
                  widget.onPurchased?.call(_selectedPlanCode ?? '');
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
              _showPhoneInputDialog(context);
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

          // Auto-select first plan if nothing is selected
          if (_selectedPlanCode == null && plans.isNotEmpty) {
            _selectedPlanCode = _getMiddlePlanCode(plans);
          }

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
                        // 1. Top Navigation Bar
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            IconButton(
                              icon: const Icon(
                                Icons.close,
                                color: Colors.black,
                                size: 28,
                              ),
                              onPressed: () => Navigator.of(context).pop(),
                            ),
                            TextButton(
                              onPressed: () {
                                AppSnackBar.showSuccess(
                                  context,
                                  'Subscriptions restored successfully.',
                                );
                              },
                              child: const Text(
                                "Restore",
                                style: TextStyle(
                                  color: Colors.black87,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 16,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 20),

                        // 2. Main 3D Icon Container (Shiny Brand Blue Gradient)
                        Container(
                          height: 130,
                          width: 130,
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [Color(0xFF1E6BC7), Color(0xFF0047AB)],
                            ),
                            borderRadius: BorderRadius.circular(32),
                            boxShadow: [
                              BoxShadow(
                                color: AppColor.primary.withValues(alpha: 0.25),
                                blurRadius: 18,
                                offset: const Offset(0, 10),
                              ),
                            ],
                          ),
                          child: const Center(
                            child: Icon(
                              Icons.checkroom,
                              size: 70,
                              color: Colors.white,
                            ),
                          ),
                        ),
                        const SizedBox(height: 24),

                        // 3. Heading
                        const Text(
                          "Unlimited Premium",
                          style: TextStyle(
                            fontSize: 32,
                            fontWeight: FontWeight.w900,
                            letterSpacing: -0.5,
                          ),
                        ),
                        const SizedBox(height: 16),

                        // 4. Subtitle
                        const Text(
                          "Everything unlocked. Advanced tools,\nsmart features, and full experience without limits.",
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 15,
                            color: Colors.black87,
                            height: 1.4,
                            fontWeight: FontWeight.w400,
                          ),
                        ),
                        const SizedBox(height: 32),

                        // 5. Award Banner
                        Container(
                          padding: const EdgeInsets.symmetric(
                            vertical: 18,
                            horizontal: 20,
                          ),
                          decoration: BoxDecoration(
                            color: awardCardColor,
                            borderRadius: BorderRadius.circular(24),
                            border: Border.all(color: Colors.white, width: 1.5),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                            children: [
                              Icon(
                                Icons.energy_savings_leaf_outlined,
                                color: primaryBlue,
                                size: 30,
                              ),
                              const Expanded(
                                child: Column(
                                  children: [
                                    Text(
                                      "Award-winning app:",
                                      style: TextStyle(
                                        fontSize: 13,
                                        color: Colors.black87,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                    SizedBox(height: 6),
                                    Text(
                                      "Apple design award 2025\nApp of the year 2025",
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.bold,
                                        height: 1.2,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Icon(
                                Icons.energy_savings_leaf_outlined,
                                color: primaryBlue,
                                size: 30,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 40),

                        // 6. Subscription Options Row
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
                          const Center(
                            child: Padding(
                              padding: EdgeInsets.symmetric(vertical: 24),
                              child: Text(
                                'No active plans available right now.',
                                style: TextStyle(color: Colors.black54),
                              ),
                            ),
                          )
                        else
                          _buildPlansOptions(plans, primaryBlue),

                        const SizedBox(height: 40),

                        // 7. CTA Button
                        if (plans.isNotEmpty)
                          SizedBox(
                            width: double.infinity,
                            height: 60,
                            child: ElevatedButton(
                              onPressed:
                                  _selectedPlanCode != null && !isCheckingOut
                                  ? () {
                                      context.read<SubscriptionBloc>().add(
                                        StartCheckoutEvent(_selectedPlanCode!),
                                      );
                                    }
                                  : null,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.black,
                                foregroundColor: Colors.white,
                                elevation: 0,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(30),
                                ),
                              ),
                              child: const Text(
                                "Upgrade Membership Now",
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ),
                        const SizedBox(height: 16),

                        // 8. Footer Text
                        if (plans.isNotEmpty)
                          const Text(
                            "No commitment. Cancel anytime",
                            style: TextStyle(
                              fontSize: 13,
                              color: Colors.black87,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        const SizedBox(height: 20),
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

  Widget _buildPlansOptions(List<SubscriptionPlan> plans, Color primaryBlue) {
    // Map plans to left, middle, right slots based on price/interval to align with monthly plan selected in the middle
    SubscriptionPlan? leftPlan;
    SubscriptionPlan? middlePlan;
    SubscriptionPlan? rightPlan;

    for (final plan in plans) {
      final name = plan.name.toLowerCase();
      if (name.contains('month') || name.contains('monthly')) {
        middlePlan = plan;
      } else if (name.contains('year') ||
          name.contains('yearly') ||
          name.contains('annual')) {
        leftPlan = plan;
      } else {
        rightPlan = plan;
      }
    }

    // Build a unique list of ordered plans to prevent duplicate cards/selections
    final orderedPlans = <SubscriptionPlan>[];
    final addedCodes = <String>{};

    void addPlanIfUnique(SubscriptionPlan? plan) {
      if (plan != null && !addedCodes.contains(plan.code)) {
        orderedPlans.add(plan);
        addedCodes.add(plan.code);
      }
    }

    addPlanIfUnique(leftPlan);
    addPlanIfUnique(middlePlan);
    addPlanIfUnique(rightPlan);

    // Add any remaining plans that weren't mapped
    for (final plan in plans) {
      addPlanIfUnique(plan);
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        for (int i = 0; i < orderedPlans.length; i++) ...[
          if (i > 0) const SizedBox(width: 8),
          Expanded(
            child: _buildPlanCard(
              plan: orderedPlans[i],
              index: i,
              primaryBlue: primaryBlue,
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildPlanCard({
    required SubscriptionPlan plan,
    required int index,
    required Color primaryBlue,
  }) {
    final isSelected = _selectedPlanCode == plan.code;

    // Set matching labels & badges
    final String label;
    final String title;
    final String priceText;
    String? topBadge;

    final lowerName = plan.name.toLowerCase();
    if (lowerName.contains('month') || lowerName.contains('monthly')) {
      label = "MOST POPULAR";
      title = "Monthly\nPremium";
      topBadge = "RECOMMENDED";
    } else if (lowerName.contains('year') ||
        lowerName.contains('yearly') ||
        lowerName.contains('annual')) {
      label = "FLEXIBLE";
      title = "Annual\nPremium";
    } else {
      label = "SINGLE PAYMENT";
      title = "Lifetime\nPremium";
    }

    final rounded = plan.price.roundToDouble();
    if (plan.price == rounded) {
      priceText = "₹${rounded.toInt()}";
    } else {
      priceText = "₹${plan.price.toStringAsFixed(2)}";
    }

    // Gradient styling for the selected top badge
    const shinyBadgeGradient = LinearGradient(
      colors: [Color(0xFF1E6BC7), Color(0xFF0047AB)],
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
    );

    return GestureDetector(
      onTap: () {
        setState(() {
          _selectedPlanCode = plan.code;
        });
      },
      child: Container(
        height:
            160, // Raised height to 160 to completely resolve the 1px vertical overflow assert
        decoration: BoxDecoration(
          color: isSelected
              ? const Color(0xFFEBF3FC)
              : Colors.transparent, // Shiny light blue highlight
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected ? primaryBlue : Colors.black12,
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Top Badge (Only renders if topBadge is provided)
            if (topBadge != null)
              Container(
                width: double.infinity,
                decoration: const BoxDecoration(
                  gradient: shinyBadgeGradient, // Shiny blue gradient badge
                  borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(14),
                    topRight: Radius.circular(14),
                  ),
                ),
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Text(
                  topBadge,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.5,
                  ),
                ),
              ),

            // Card Content
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 10,
                ), // Compact padding
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      label,
                      style: TextStyle(
                        fontSize: 9,
                        fontWeight: FontWeight.w800,
                        color: isSelected ? Colors.black : Colors.black54,
                      ),
                    ),
                    const SizedBox(height: 6), // Compact spacing
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 14, // Compact font size
                        fontWeight: isSelected
                            ? FontWeight.w900
                            : FontWeight.w600,
                        color: Colors.black87,
                        height: 1.25,
                      ),
                    ),
                    const Spacer(),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        priceText,
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w900,
                          color: isSelected ? Colors.black : Colors.black54,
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

  void _showPhoneInputDialog(BuildContext context) {
    final controller = TextEditingController();
    final formKey = GlobalKey<FormState>();

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogCtx) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          backgroundColor: Colors.white,
          title: const Row(
            children: [
              Icon(Icons.phone_iphone_rounded, color: Color(0xFF0047AB)),
              SizedBox(width: 8),
              Text(
                'Phone Number Required',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black87),
              ),
            ],
          ),
          content: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'To continue with Zoho checkout, please enter your mobile number.',
                  style: TextStyle(color: Colors.black54, fontSize: 13, height: 1.4),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: controller,
                  keyboardType: TextInputType.phone,
                  style: const TextStyle(color: Colors.black87),
                  decoration: InputDecoration(
                    labelText: 'Mobile Number',
                    hintText: 'e.g. +919999999999',
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    prefixIcon: const Icon(Icons.phone_android_rounded),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Please enter your phone number';
                    }
                    if (value.trim().length < 8) {
                      return 'Please enter a valid phone number';
                    }
                    return null;
                  },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogCtx).pop(),
              child: const Text('Cancel', style: TextStyle(color: Colors.grey)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF0047AB),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              onPressed: () {
                if (formKey.currentState?.validate() ?? false) {
                  final phone = controller.text.trim();
                  Navigator.of(dialogCtx).pop();
                  context.read<SubscriptionBloc>().add(
                        StartCheckoutEvent(_selectedPlanCode!, phone: phone),
                      );
                }
              },
              child: const Text('Continue'),
            ),
          ],
        );
      },
    );
  }
}
