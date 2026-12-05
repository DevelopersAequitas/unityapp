import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/services/razorpay_service.dart';
import '../../../../core/theme/app_color.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/app_common_bar.dart';
import '../../../../core/widgets/app_snack_bar.dart';
import '../../../../core/widgets/responsive_container.dart';
import '../../../profile/presentation/bloc/profile_bloc.dart';
import '../../../profile/presentation/bloc/profile_event.dart';
import '../../domain/entities/autopay_entities.dart';
import '../bloc/autopay_bloc.dart';
import '../bloc/autopay_event.dart';
import '../bloc/autopay_state.dart';

class AutoPayConsentScreen extends StatefulWidget {
  const AutoPayConsentScreen({
    super.key,
    required this.initialQuote,
  });

  final AutoPayPlanEntity initialQuote;

  @override
  State<AutoPayConsentScreen> createState() => _AutoPayConsentScreenState();
}

class _AutoPayConsentScreenState extends State<AutoPayConsentScreen> {
  late AutoPayPlanEntity _quote;
  String? _openedSessionId;

  @override
  void initState() {
    super.initState();
    _quote = widget.initialQuote;
  }

  void _launchCheckout(AutoPayCheckoutSessionEntity session) {
    if (_openedSessionId == session.razorpaySubscriptionId) return;
    _openedSessionId = session.razorpaySubscriptionId;

    RazorpayService.instance.openSubscriptionCheckout(
      key: session.razorpayKeyId,
      subscriptionId: session.razorpaySubscriptionId,
      name: 'Peers Global Unity',
      description:
          '${session.planName}: ${session.recurringAmountText} ${session.frequencyText}',
      allowedMethods: session.allowedMethods,
      prefillName: session.prefillName,
      prefillEmail: session.prefillEmail,
      prefillContact: session.prefillContact,
      onSuccess: (response) {
        _openedSessionId = null;
        if (!mounted) return;
        context.read<AutoPayBloc>().add(
              AutoPayCheckoutSucceeded(
                subscriptionId: session.subscriptionId,
                razorpayPaymentId: response.paymentId ?? '',
                razorpaySubscriptionId: session.razorpaySubscriptionId,
                razorpaySignature: response.signature ?? '',
              ),
            );
      },
      onError: (response) {
        _openedSessionId = null;
        if (!mounted) return;
        context.read<AutoPayBloc>().add(
              AutoPayCheckoutFailed(
                subscriptionId: session.subscriptionId,
                errorCode: response.code,
                errorMessage: response.message,
              ),
            );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor =
        isDark ? AppColor.darkBackground : AppColor.lightScaffoldBg;
    final surfaceColor = isDark ? AppColor.darkSurface : AppColor.lightSurface;
    final borderColor = isDark ? AppColor.darkBorder : AppColor.lightBorder;
    final textPrimary =
        isDark ? AppColor.darkTextPrimary : AppColor.lightTextPrimary;
    final textSecondary =
        isDark ? AppColor.darkTextSecondary : AppColor.lightTextSecondary;

    return BlocConsumer<AutoPayBloc, AutoPayState>(
      listener: (context, state) {
        if (state.termsChangedQuote != null &&
            state.termsChangedQuote != _quote) {
          setState(() {
            _quote = state.termsChangedQuote!;
            _openedSessionId = null;
          });
          AppSnackBar.showInfo(
            context,
            state.errorMessage ??
                'The AutoPay terms have changed. Please review them again.',
          );
          return;
        }

        if (state.checkoutSession != null) {
          _launchCheckout(state.checkoutSession!);
        }

        if (state.justUpdatedSubscription) {
          try {
            context.read<ProfileBloc>().add(const ProfileRefreshRequested());
          } catch (_) {}
          if (mounted) {
            Navigator.of(context).pop(true);
          }
          return;
        }

        if (state.errorMessage != null && state.errorMessage!.isNotEmpty) {
          AppSnackBar.showError(context, state.errorMessage!);
        }
      },
      builder: (context, state) {
        final isBusy = state.status == AutoPayStatus.busy || state.isVerifying;

        return Scaffold(
          backgroundColor: bgColor,
          appBar: AppCommonBar(
            title: _quote.planName,
            showBack: true,
          ),
          body: ResponsiveContainer(
            child: Stack(
              children: [
                ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: surfaceColor,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: borderColor),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _quote.planName,
                            style: AppTypography.labelLarge.copyWith(
                              color: textSecondary,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            '${_quote.recurringAmountText} ${_quote.frequencyText}',
                            style: AppTypography.displaySmall.copyWith(
                              color: textPrimary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: FilledButton(
                        onPressed: isBusy
                            ? null
                            : () {
                                context
                                    .read<AutoPayBloc>()
                                    .add(AutoPayAuthorizeRequested(_quote));
                              },
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColor.primaryBlue,
                          foregroundColor: AppColor.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: const Text('Authorize AutoPay'),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'By continuing, you agree to our AutoPay policy. Automatic payments will be charged ${_quote.frequencyText} until cancelled.',
                      textAlign: TextAlign.center,
                      style: AppTypography.bodySmall.copyWith(
                        color: textSecondary,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
                if (isBusy)
                  Container(
                    color: Theme.of(context)
                        .colorScheme
                        .scrim
                        .withValues(alpha: 0.35),
                    child: Center(
                      child: Card(
                        color: surfaceColor,
                        child: Padding(
                          padding: const EdgeInsets.all(20),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const CircularProgressIndicator(),
                              const SizedBox(height: 12),
                              Text(
                                state.isVerifying
                                    ? 'Confirming your authorization...'
                                    : 'Please wait...',
                                style: AppTypography.bodyMedium.copyWith(
                                  color: textPrimary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}
