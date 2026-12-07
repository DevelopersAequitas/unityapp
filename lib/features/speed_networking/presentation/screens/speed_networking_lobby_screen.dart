import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:razorpay_flutter/razorpay_flutter.dart';
import 'package:wakelock_plus/wakelock_plus.dart';
import '../../../../core/di/app_dependencies.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/services/razorpay_service.dart';
import '../../../../core/theme/app_color.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/app_common_bar.dart';
import '../../../../core/widgets/app_error_view.dart';
import '../../../../core/widgets/app_gradient_background.dart';
import '../../../../core/widgets/app_snack_bar.dart';
import '../../../../core/widgets/gst_prompt_sheet.dart';
import '../../../../core/widgets/primary_pill_button.dart';
import '../../../profile/presentation/bloc/profile_bloc.dart';
import '../../domain/entities/speed_networking_event_entity.dart';
import '../../services/speed_collaboration_live_notification_service.dart';
import '../bloc/speed_networking_lobby_bloc.dart';
import '../bloc/speed_networking_lobby_event.dart';
import '../bloc/speed_networking_lobby_state.dart';
import '../widgets/speed_networking_completed_view.dart';
import '../widgets/speed_networking_lobby_card.dart';
import '../widgets/speed_networking_lobby_rules_card.dart';
import '../widgets/speed_networking_top_action_bar.dart';

class SpeedNetworkingLobbyScreen extends StatefulWidget {
  final String? eventId;
  final SpeedNetworkingEventEntity? initialEvent;

  const SpeedNetworkingLobbyScreen({
    super.key,
    this.eventId,
    this.initialEvent,
  });

  @override
  State<SpeedNetworkingLobbyScreen> createState() =>
      _SpeedNetworkingLobbyScreenState();
}

class _SpeedNetworkingLobbyScreenState
    extends State<SpeedNetworkingLobbyScreen> {
  late final SpeedNetworkingLobbyBloc _lobbyBloc;
  bool _isJoining = false;
  bool _isVerifyingPayment = false;
  bool _isLoadingSummary = false;
  Timer? _expiryCheckTimer;

  @override
  void initState() {
    super.initState();
    try {
      WakelockPlus.enable();
    } catch (_) {}
    _lobbyBloc = AppDependencies.speedNetworkingLobbyBloc;
    _fetchLobbyEvent();
    _expiryCheckTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (mounted) {
        setState(() {});
      }
    });
  }

  void _fetchLobbyEvent() {
    final id = widget.eventId?.trim() ?? '';
    if (id.isNotEmpty) {
      _lobbyBloc.add(FetchSpeedNetworkingEventDetails(id));
    } else {
      _lobbyBloc.add(const FetchActiveSpeedNetworkingEvent());
    }
  }

  @override
  void dispose() {
    _expiryCheckTimer?.cancel();
    _lobbyBloc.close();
    try {
      WakelockPlus.disable();
    } catch (_) {}
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textPrimary = isDark
        ? AppColor.darkTextPrimary
        : AppColor.lightTextPrimary;

    return BlocProvider<SpeedNetworkingLobbyBloc>.value(
      value: _lobbyBloc,
      child: AppGradientBackground(
        child: Scaffold(
          backgroundColor: Colors.transparent,
          appBar: const AppCommonBar(
            title: 'Speed Networking',
            showBack: true,
            showSearch: false,
            showFilter: false,
            showChat: false,
            showNotifications: false,
            showProfile: false,
          ),
          body: SafeArea(
            child:
                BlocBuilder<
                  SpeedNetworkingLobbyBloc,
                  SpeedNetworkingLobbyState
                >(
                  bloc: _lobbyBloc,
                  builder: (context, state) {
                    if (state is SpeedNetworkingLobbyLoading ||
                        state is SpeedNetworkingLobbyInitial) {
                      if (widget.initialEvent != null) {
                        return _buildContent(widget.initialEvent!);
                      }
                      return Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const SizedBox(
                              width: 28,
                              height: 28,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.2,
                                color: AppColor.primaryBlue,
                              ),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              'Loading Speed Networking details...',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w400,
                                color: textPrimary,
                              ),
                            ),
                          ],
                        ),
                      );
                    }

                    if (state is SpeedNetworkingLobbyError) {
                      if (widget.initialEvent != null) {
                        return _buildContent(widget.initialEvent!);
                      }
                      return AppErrorView(
                        message: state.message,
                        onRetry: _fetchLobbyEvent,
                      );
                    }

                    if (state is SpeedNetworkingLobbyLoaded) {
                      final event = state.event ?? widget.initialEvent;
                      if (event == null) {
                        return _buildEmptyView(
                          context,
                          message:
                              'No Speed Networking details found at the moment.',
                        );
                      }
                      return _buildContent(event);
                    }
                    return const SizedBox.shrink();
                  },
                ),
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyView(BuildContext context, {required String message}) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textPrimary = isDark
        ? AppColor.darkTextPrimary
        : AppColor.lightTextPrimary;
    final textSecondary = isDark
        ? AppColor.darkTextSecondary
        : AppColor.lightTextSecondary;

    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 68,
              height: 68,
              decoration: BoxDecoration(
                color: AppColor.primaryBlue.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.event_busy_rounded,
                size: 32,
                color: AppColor.primaryBlue,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'No Live Speed Networking Right Now',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: textPrimary,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              message,
              style: TextStyle(
                fontSize: 13.5,
                color: textSecondary,
                height: 1.4,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            OutlinedButton.icon(
              onPressed: _fetchLobbyEvent,
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: const Text('Refresh'),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColor.primaryBlue,
                side: BorderSide(
                  color: AppColor.primaryBlue.withValues(alpha: 0.5),
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildContent(SpeedNetworkingEventEntity event) {
    final isCircleRestricted = event.circleRestricted && !event.canJoin;
    final isPaymentNeeded =
        (event.paymentRequired || event.isPaidEvent) && !event.userHasPaid;
    final isEnded = event.isEndedByTimeOrStatus;
    final isUpcoming = !isEnded && !event.isStartedByTime;
    final isRegistered = event.isPaidEvent
        ? (event.isRegistered && event.userHasPaid)
        : event.isRegistered;
    bool isButtonEnabled = !isEnded && event.actionButtonEnabled;
    String helperText = event.actionButtonHelperText ?? '';

    final String buttonLabel;
    final IconData buttonIcon;
    if (isEnded) {
      buttonLabel = _isLoadingSummary ? 'Loading Summary...' : 'View Summary';
      buttonIcon = Icons.summarize_rounded;
      isButtonEnabled = !_isLoadingSummary;
      helperText =
          'This Speed Networking has ended. Tap to view your summary and connections.';
    } else if (_isVerifyingPayment) {
      buttonLabel = 'Verifying Payment...';
      buttonIcon = Icons.hourglass_top_rounded;
    } else if (_isJoining) {
      buttonLabel = (isUpcoming || !isRegistered || isPaymentNeeded)
          ? 'Registering...'
          : 'Connecting...';
      buttonIcon = Icons.sync_rounded;
    } else if (isCircleRestricted) {
      buttonLabel = 'Circle Members Only';
      buttonIcon = Icons.lock_outline_rounded;
      isButtonEnabled = true;
    } else if (isUpcoming) {
      if (isPaymentNeeded) {
        buttonLabel = 'Register Now';
        buttonIcon = Icons.how_to_reg_rounded;
        isButtonEnabled = true;
        helperText =
            'Pre-register now to secure your spot for this Speed Networking.';
      } else if (isRegistered) {
        buttonLabel = 'Registered';
        buttonIcon = Icons.check_circle_outline_rounded;
        isButtonEnabled = false;
        helperText =
            'You are registered for this Speed Networking. Direct join unlocks when live.';
      } else {
        buttonLabel = 'Register Now';
        buttonIcon = Icons.how_to_reg_rounded;
        helperText =
            'Pre-register now to receive a notification and join when Speed Networking goes live.';
      }
    } else {
      // Event is LIVE: require registration (and payment if paid) before joining
      if (!isRegistered || isPaymentNeeded) {
        buttonLabel = 'Register Now';
        buttonIcon = Icons.how_to_reg_rounded;
        isButtonEnabled = true;
        helperText = isPaymentNeeded
            ? 'Speed Networking is live. Complete registration and payment to join.'
            : 'Speed Networking is live. Register first to join the event.';
      } else {
        buttonLabel = 'Join Speed Networking';
        buttonIcon = Icons.bolt_rounded;
        helperText =
            'Speed Networking is live now. Tap to enter the matchmaking pool.';
      }
    }

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textSecondary = isDark
        ? AppColor.darkTextSecondary
        : AppColor.lightTextSecondary;

    return Column(
      children: [
        const SpeedNetworkingTopActionBar(
          padding: EdgeInsets.fromLTRB(16, 12, 16, 4),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            children: [
              SpeedNetworkingLobbyCard(event: event),
              const SizedBox(height: 16),
              SpeedNetworkingLobbyRulesCard(event: event),
              const SizedBox(height: 8),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              PrimaryPillButton(
                label: buttonLabel,
                iconData: buttonIcon,
                height: 48,
                isLoading:
                    _isJoining || _isVerifyingPayment || _isLoadingSummary,
                onPressed: isButtonEnabled ? () => _handleJoinTap(event) : null,
              ),
              if (helperText.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  helperText,
                  style: AppTypography.bodySmall.copyWith(
                    color: textSecondary,
                    height: 1.3,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _openEndedEventSummary(SpeedNetworkingEventEntity event) async {
    if (_isLoadingSummary || event.id.isEmpty) return;
    setState(() => _isLoadingSummary = true);
    try {
      final summary = await AppDependencies.instance
          .getSpeedNetworkingSummaryUseCase(event.id);
      if (!mounted) return;
      setState(() => _isLoadingSummary = false);
      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => SpeedNetworkingCompletedView(
            eventId: event.id,
            eventTitle: event.title.isNotEmpty
                ? event.title
                : 'Speed Networking',
            message: summary.message.isNotEmpty
                ? summary.message
                : 'Speed Networking summary and connections made.',
            roundsCompleted: summary.roundsCompleted > 0
                ? summary.roundsCompleted
                : summary.interactedPeers.length,
            interactedPeers: summary.interactedPeers,
            qualifyingPeersCount: summary.qualifyingPeersCount,
            lifeImpactEarned: summary.lifeImpactEarned,
            coinsEarned: summary.coinsEarned,
            peersMetCount: summary.peersMetCount,
            onExit: () => Navigator.of(context).pop(),
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoadingSummary = false);
      AppSnackBar.showError(context, e);
    }
  }

  Future<void> _handleJoinTap(SpeedNetworkingEventEntity event) async {
    final isEnded = event.isEndedByTimeOrStatus;
    if (isEnded) {
      await _openEndedEventSummary(event);
      return;
    }

    final isUpcoming = !isEnded && !event.isStartedByTime;

    final isCircleRestricted = event.circleRestricted && !event.canJoin;
    if (isCircleRestricted) {
      _showCircleRestrictionNotice(event);
      return;
    }

    final isActionPay = event.actionButtonType?.toUpperCase() == 'PAY_AND_JOIN';
    final isPaidUnpaid =
        isActionPay ||
        event.paymentRequired ||
        (event.isPaidEvent && !event.userHasPaid);
    final isRegistered = event.isPaidEvent
        ? (event.isRegistered && event.userHasPaid)
        : event.isRegistered;
    final needsRegistration = isUpcoming || !isRegistered || isPaidUnpaid;

    bool gstChecked = false;
    if (isPaidUnpaid) {
      final gstResult = await GstPromptSheet.ensureBeforePayment(
        context,
        amount: event.ticketPrice > 0 ? event.ticketPrice : null,
      );
      if (!gstResult.proceed || !mounted) return;
      gstChecked = true;
    }

    setState(() => _isJoining = true);

    if (isPaidUnpaid && event.razorpayPayload != null) {
      _openRazorpayCheckout(
        event,
        event.razorpayPayload!,
        isUpcoming: isUpcoming,
        gstChecked: gstChecked,
      );
      return;
    }

    if (needsRegistration) {
      try {
        final regResult = await AppDependencies.instance
            .registerSpeedNetworkingUseCase(event.id);
        if (!mounted) return;
        setState(() => _isJoining = false);

        final data = regResult['data'] is Map<String, dynamic>
            ? regResult['data'] as Map<String, dynamic>
            : regResult;
        Map<String, dynamic>? rz = data['razorpay'] is Map<String, dynamic>
            ? Map<String, dynamic>.from(data['razorpay'] as Map)
            : event.razorpayPayload;
        if (rz == null &&
            (data['razorpay_order_id'] != null || data['order_id'] != null)) {
          rz = <String, dynamic>{
            'order_id': (data['razorpay_order_id'] ?? data['order_id'])
                .toString(),
            if (data['razorpay_key'] != null ||
                data['key_id'] != null ||
                data['key'] != null)
              'key_id': (data['razorpay_key'] ?? data['key_id'] ?? data['key'])
                  .toString(),
            if (data['amount'] != null) 'amount': data['amount'],
          };
        }

        final needsPay =
            data['requires_payment'] == true ||
            data['payment_required'] == true ||
            data['status']?.toString().toLowerCase() == 'pending_payment' ||
            (event.isPaidEvent && !event.userHasPaid);

        if (needsPay) {
          if (rz != null) {
            _openRazorpayCheckout(
              event,
              rz,
              isUpcoming: isUpcoming,
              gstChecked: gstChecked,
            );
            return;
          }
          // Try fetching Razorpay order via join endpoint if not included in register response
          try {
            final match = await AppDependencies.instance
                .joinSpeedNetworkingUseCase(event.id);
            if (!mounted) return;
            if (match.razorpayPayload != null) {
              _openRazorpayCheckout(
                event,
                match.razorpayPayload!,
                isUpcoming: isUpcoming,
                gstChecked: gstChecked,
              );
              return;
            }
          } catch (_) {}
          AppSnackBar.showError(
            context,
            'Payment is required for this event, but payment order could not be initialized.',
          );
          return;
        }

        AppSnackBar.showSuccess(
          context,
          isUpcoming
              ? 'Successfully registered for Speed Networking!'
              : 'Registered! Tap Join Speed Networking to enter now.',
        );
        if (event.id.isNotEmpty) {
          unawaited(
            SpeedCollaborationLiveNotificationService.instance
                .markEventRegistered(event.id),
          );
          _lobbyBloc.add(FetchSpeedNetworkingEventDetails(event.id));
        } else {
          _fetchLobbyEvent();
        }
        return;
      } catch (e) {
        if (!mounted) return;
        setState(() => _isJoining = false);
        AppSnackBar.showError(context, e);
        return;
      }
    }

    try {
      final match = await AppDependencies.instance.joinSpeedNetworkingUseCase(
        event.id,
      );

      if (!mounted) return;

      if (match.requiresPayment ||
          (!event.userHasPaid && event.ticketPrice > 0)) {
        final rz = match.razorpayPayload ?? event.razorpayPayload;
        if (rz != null) {
          _openRazorpayCheckout(
            event,
            rz,
            isUpcoming: isUpcoming,
            gstChecked: gstChecked,
          );
          return;
        }
      }

      if (match.circleRestricted || !match.canJoin) {
        setState(() => _isJoining = false);
        _showCircleRestrictionNotice(event);
        return;
      }

      setState(() => _isJoining = false);

      // If event is live, proceed into call screen directly
      AppRouter.toSpeedNetworkingCall(
        context,
        eventId: event.id,
        eventTitle: event.title,
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _isJoining = false);
      if (event.ticketPrice > 0 &&
          !event.userHasPaid &&
          event.razorpayPayload != null) {
        _openRazorpayCheckout(
          event,
          event.razorpayPayload!,
          isUpcoming: isUpcoming,
          gstChecked: gstChecked,
        );
      } else {
        AppSnackBar.showError(context, e);
      }
    }
  }

  Future<void> _openRazorpayCheckout(
    SpeedNetworkingEventEntity event,
    Map<String, dynamic> rz, {
    bool isUpcoming = false,
    bool gstChecked = false,
  }) async {
    setState(() => _isJoining = false);

    if (!gstChecked) {
      final gstResult = await GstPromptSheet.ensureBeforePayment(
        context,
        amount:
            (rz['amount'] as num?) ??
            (event.ticketPrice > 0 ? event.ticketPrice : null),
      );
      if (!gstResult.proceed || !mounted) return;
    }

    final key = rz['key_id']?.toString() ?? rz['key']?.toString() ?? '';
    final orderId = rz['order_id']?.toString() ?? '';
    final amount = (rz['amount'] as num?) ?? (event.ticketPrice * 100).toInt();
    final name = rz['name']?.toString() ?? 'Peers Global Unity';
    final desc =
        rz['description']?.toString() ??
        'Speed Networking Event Fee - ${event.title}';

    final profile = context.read<ProfileBloc>().state.profile;

    RazorpayService.instance.openCheckout(
      key: key,
      amount: amount,
      name: name,
      description: desc,
      orderId: orderId,
      prefillName: profile?.displayName,
      prefillEmail: profile?.email,
      prefillContact: profile?.phone,
      onSuccess: (paymentResp) async {
        if (!mounted) return;
        await _handlePaymentSuccess(
          event,
          paymentResp,
          orderId,
          isUpcoming: isUpcoming,
        );
      },
      onError: (errResp) {
        if (!mounted) return;
        AppSnackBar.showError(
          context,
          errResp.message ?? 'Payment cancelled or failed. Please try again.',
        );
      },
    );
  }

  Future<void> _handlePaymentSuccess(
    SpeedNetworkingEventEntity event,
    PaymentSuccessResponse response,
    String defaultOrderId, {
    bool isUpcoming = false,
  }) async {
    setState(() => _isVerifyingPayment = true);

    try {
      final ok = await AppDependencies.instance
          .verifySpeedNetworkingPaymentUseCase(
            eventId: event.id,
            razorpayOrderId: response.orderId ?? defaultOrderId,
            razorpayPaymentId: response.paymentId ?? '',
            razorpaySignature: response.signature ?? '',
          );

      if (!mounted) return;
      setState(() => _isVerifyingPayment = false);

      if (ok) {
        if (event.id.isNotEmpty) {
          unawaited(
            SpeedCollaborationLiveNotificationService.instance
                .markEventRegistered(event.id),
          );
          _lobbyBloc.add(FetchSpeedNetworkingEventDetails(event.id));
        } else {
          _fetchLobbyEvent();
        }
        AppSnackBar.showSuccess(
          context,
          isUpcoming
              ? 'Payment verified! You are registered for Speed Networking.'
              : 'Payment verified! You are registered. Tap Join Speed Networking to enter.',
        );
      } else {
        AppSnackBar.showError(
          context,
          'Payment verification failed. Please contact support.',
        );
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _isVerifyingPayment = false);
      AppSnackBar.showError(context, 'Error verifying payment: $e');
    }
  }

  void _showCircleRestrictionNotice(SpeedNetworkingEventEntity event) {
    final circle = event.circleName?.isNotEmpty == true
        ? event.circleName!
        : 'this Circle';
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text(
          'Circle Exclusive',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
        ),
        content: Text(
          'This Speed Networking is exclusive to active members of $circle. Please join the circle to participate.',
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w400,
            height: 1.4,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text(
              'Understood',
              style: TextStyle(
                fontWeight: FontWeight.w500,
                color: AppColor.primaryBlue,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
