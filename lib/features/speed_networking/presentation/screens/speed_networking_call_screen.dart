import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:wakelock_plus/wakelock_plus.dart';
import '../../../../core/di/app_dependencies.dart';
import '../../../../core/services/agora_rtc_service.dart';
import '../../../../core/services/razorpay_service.dart';
import '../../../../core/theme/app_color.dart';
import '../../../../core/widgets/app_error_view.dart';
import '../../../../core/widgets/app_snack_bar.dart';
import '../../../../core/widgets/gst_prompt_sheet.dart';
import 'package:unity_app/features/profile/presentation/bloc/profile_bloc.dart';
import '../bloc/speed_networking_bloc.dart';
import '../bloc/speed_networking_event.dart';
import '../bloc/speed_networking_state.dart';
import '../../services/speed_collaboration_live_notification_service.dart';
import '../../services/speed_networking_pip_service.dart';
import '../widgets/speed_networking_active_viewport.dart';
import '../widgets/speed_networking_blocked_peers_sheet.dart';
import '../widgets/speed_networking_call_loading_view.dart';
import '../widgets/speed_networking_completed_view.dart';
import '../widgets/speed_networking_leave_sheet.dart';
import '../widgets/speed_networking_match_preview_view.dart';
import '../widgets/speed_networking_next_peer_view.dart';
import '../widgets/speed_networking_payment_pending_view.dart';
import '../widgets/speed_networking_restricted_view.dart';
import '../widgets/speed_networking_round_finished_view.dart';
import '../widgets/speed_networking_waiting_view.dart';

class SpeedNetworkingCallScreen extends StatefulWidget {
  final String eventId;
  final String eventTitle;

  const SpeedNetworkingCallScreen({
    super.key,
    required this.eventId,
    required this.eventTitle,
  });

  @override
  State<SpeedNetworkingCallScreen> createState() =>
      _SpeedNetworkingCallScreenState();
}

class _SpeedNetworkingCallScreenState extends State<SpeedNetworkingCallScreen>
    with WidgetsBindingObserver {
  late final SpeedNetworkingBloc _bloc;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    SpeedCollaborationLiveNotificationService.instance
        .setInsideSpeedCollaboration(true);
    _keepScreenAwake(true);
    _bloc = AppDependencies.speedNetworkingBloc
      ..add(JoinSpeedNetworkingSession(widget.eventId));
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _keepScreenAwake(true);
      _bloc.add(const AppLifecycleResumed());
    }
  }

  Future<void> _keepScreenAwake(bool enable) async {
    try {
      if (enable) {
        await WakelockPlus.enable();
      } else {
        await WakelockPlus.disable();
      }
    } catch (_) {}
  }

  @override
  void dispose() {
    SpeedNetworkingPipService.instance.disableAutoPip();
    SpeedCollaborationLiveNotificationService.instance
        .setInsideSpeedCollaboration(false);
    WidgetsBinding.instance.removeObserver(this);
    _keepScreenAwake(false);
    _bloc.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider<SpeedNetworkingBloc>.value(
      value: _bloc,
      child: _SpeedNetworkingCallView(
        eventId: widget.eventId,
        eventTitle: widget.eventTitle,
        agoraService: AppDependencies.instance.agoraRtcService,
      ),
    );
  }
}

class _SpeedNetworkingCallView extends StatelessWidget {
  final String eventId;
  final String eventTitle;
  final AgoraRtcService agoraService;

  const _SpeedNetworkingCallView({
    required this.eventId,
    required this.eventTitle,
    required this.agoraService,
  });

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          final currentState = context.read<SpeedNetworkingBloc>().state;
          if (currentState is SpeedNetworkingCompleted ||
              currentState is SpeedNetworkingMeetingLeft) {
            Navigator.of(context).pop();
            return;
          }
          _confirmLeave(context);
        }
      },
      child: Scaffold(
        resizeToAvoidBottomInset: false,
        backgroundColor: AppColor.darkBackground,
        body: SafeArea(
          top: false,
          bottom: false,
          child: BlocConsumer<SpeedNetworkingBloc, SpeedNetworkingState>(
            listener: (context, state) {
              try {
                WakelockPlus.enable();
              } catch (_) {}
              if (state is SpeedNetworkingInCall) {
                SpeedNetworkingPipService.instance.enableAutoPip();
              } else {
                SpeedNetworkingPipService.instance.disableAutoPip();
              }
              if (state is SpeedNetworkingMeetingLeft) {
                Navigator.of(context).pop();
                return;
              }
              if (state is SpeedNetworkingPaymentRequired) {
                _triggerPayment(context, state);
              }
              if (state is SpeedNetworkingBlockProcessing &&
                  state.peer.name.isNotEmpty) {
                AppSnackBar.showSuccess(
                  context,
                  '${state.peer.name} blocked for Speed Networking events.',
                );
              }
              if (state is SpeedNetworkingNextPeerRequired &&
                  state.reason == NextPeerRequiredReason.blocked &&
                  (state.previousPeerName?.isNotEmpty ?? false) &&
                  !state.isSearching &&
                  state.errorMessage == null &&
                  !state.noPeersAvailable) {
                AppSnackBar.showSuccess(
                  context,
                  '${state.previousPeerName} blocked for Speed Networking events.',
                );
              }
            },
            builder: (context, state) {
              if (state is SpeedNetworkingLoading) {
                return SpeedNetworkingCallLoadingView(message: state.message);
              }
              if (state is SpeedNetworkingSkipProcessing) {
                return SpeedNetworkingCallLoadingView(message: state.message);
              }
              if (state is SpeedNetworkingBlockProcessing) {
                return SpeedNetworkingCallLoadingView(message: state.message);
              }
              if (state is SpeedNetworkingMeetingLeft) {
                return const SpeedNetworkingCallLoadingView(
                  message: 'Leaving event...',
                );
              }
              if (state is SpeedNetworkingPaymentRequired) {
                return SpeedNetworkingPaymentPendingView(
                  message: state.message,
                  onRetryPayment: () => _triggerPayment(context, state),
                  onCancel: () => Navigator.of(context).pop(),
                );
              }
              if (state is SpeedNetworkingAccessRestricted) {
                return SpeedNetworkingRestrictedView(
                  message: state.message,
                  isCircleRestricted: state.isCircleRestricted,
                  onBack: () => Navigator.of(context).pop(),
                );
              }
              if (state is SpeedNetworkingNextPeerRequired) {
                return SpeedNetworkingNextPeerView(
                  reason: state.reason,
                  previousPeerName: state.previousPeerName,
                  noPeersAvailable: state.noPeersAvailable,
                  errorMessage: state.errorMessage,
                  isSearching: state.isSearching,
                  onFindNextPeer: () => context
                      .read<SpeedNetworkingBloc>()
                      .add(const NextMatchRequested()),
                  onOpenBlockedPeers: () => _openBlockedPeers(context),
                  onLeave: () => context.read<SpeedNetworkingBloc>().add(
                    const LeaveSpeedNetworkingSession(showSummary: true),
                  ),
                );
              }
              if (state is SpeedNetworkingWaitingRoom) {
                return SpeedNetworkingWaitingView(
                  attendeesCount: state.activeAttendeesCount,
                  peersInMeetingsCount: state.peersInMeetingsCount,
                  availablePeersCount: state.availablePeersCount,
                  isPaused: state.isPaused,
                  message: state.message,
                  onOpenBlockedPeers: () => _openBlockedPeers(context),
                  onLeave: () => context.read<SpeedNetworkingBloc>().add(
                    const LeaveSpeedNetworkingSession(showSummary: true),
                  ),
                );
              }
              if (state is SpeedNetworkingMatchPreview) {
                return SpeedNetworkingMatchPreviewView(
                  peer: state.peer,
                  secondsRemaining: state.secondsRemaining,
                  isAcceptedByMe: state.isAcceptedByMe,
                  peerAccepted: state.peerAccepted,
                  isConnecting: state.isConnecting,
                  onAccept: () => context.read<SpeedNetworkingBloc>().add(
                    const AcceptMatchedPeer(),
                  ),
                  onDecline: () => context.read<SpeedNetworkingBloc>().add(
                    const DeclineMatchedPeer(),
                  ),
                  onBlock: () => context.read<SpeedNetworkingBloc>().add(
                    BlockAndSkipPeer(peer: state.peer),
                  ),
                  onOpenBlockedPeers: () => _openBlockedPeers(context),
                  onLeave: () => context.read<SpeedNetworkingBloc>().add(
                    const LeaveSpeedNetworkingSession(showSummary: true),
                  ),
                );
              }
              if (state is SpeedNetworkingInCall) {
                return SpeedNetworkingActiveViewport(
                  state: state,
                  agoraService: agoraService,
                  onToggleMic: () => context.read<SpeedNetworkingBloc>().add(
                    const ToggleMicrophone(),
                  ),
                  onToggleVideo: () => context.read<SpeedNetworkingBloc>().add(
                    const ToggleVideoCamera(),
                  ),
                  onSwitchCamera: () => context.read<SpeedNetworkingBloc>().add(
                    const SwitchCameraDevice(),
                  ),
                  onNextPeer: () => context.read<SpeedNetworkingBloc>().add(
                    const NextPeerDuringCallRequested(),
                  ),
                  onExtend: () => context.read<SpeedNetworkingBloc>().add(
                    const ExtendCallRequested(),
                  ),
                  onLeave: () => context.read<SpeedNetworkingBloc>().add(
                    const LeaveSpeedNetworkingSession(showSummary: true),
                  ),
                  onPip: () => SpeedNetworkingPipService.instance.enterPip(),
                );
              }
              if (state is SpeedNetworkingRoundFinished) {
                return SpeedNetworkingRoundFinishedView(
                  lastMetPeer: state.lastMetPeer,
                  currentRound: state.currentRound,
                  totalRounds: state.totalRounds,
                  onFindNextMatch: () => context
                      .read<SpeedNetworkingBloc>()
                      .add(const NextMatchRequested()),
                  onTakeBreak: (mins) => context
                      .read<SpeedNetworkingBloc>()
                      .add(StartBreak(durationMinutes: mins)),
                  onLeave: () => context.read<SpeedNetworkingBloc>().add(
                    const LeaveSpeedNetworkingSession(showSummary: true),
                  ),
                );
              }
              if (state is SpeedNetworkingOnBreak) {
                return SpeedNetworkingWaitingView(
                  attendeesCount: 0,
                  peersInMeetingsCount: 0,
                  message:
                      "We're looking for an available peer so you can continue building meaningful connections.",
                  onOpenBlockedPeers: () => _openBlockedPeers(context),
                  onLeave: () => context.read<SpeedNetworkingBloc>().add(
                    const LeaveSpeedNetworkingSession(showSummary: true),
                  ),
                );
              }
              if (state is SpeedNetworkingCompleted) {
                return SpeedNetworkingCompletedView(
                  eventId: state.eventId.isNotEmpty ? state.eventId : eventId,
                  eventTitle: eventTitle,
                  message: state.message,
                  roundsCompleted: state.roundsCompleted,
                  interactedPeers: state.interactedPeers,
                  qualifyingPeersCount: state.qualifyingPeersCount,
                  lifeImpactEarned: state.lifeImpactEarned,
                  coinsEarned: state.coinsEarned,
                  peersMetCount: state.peersMetCount,
                  isLoadingSummary: state.isLoadingSummary,
                  summaryError: state.summaryError,
                  onRetrySummary: () => context
                      .read<SpeedNetworkingBloc>()
                      .add(const RetrySummaryRequested()),
                  onExit: () => Navigator.of(context).pop(),
                );
              }
              if (state is SpeedNetworkingError) {
                return AppErrorView(
                  isDark: true,
                  title: 'Connection Error',
                  message: state.message.contains('MissingPluginException')
                      ? 'The live video plugin requires a full app rebuild. Please stop the app and run it again (flutter run).'
                      : state.message,
                  onRetry: () => context.read<SpeedNetworkingBloc>().add(
                    JoinSpeedNetworkingSession(eventId),
                  ),
                  screenName: 'SpeedNetworkingCall',
                );
              }
              return const SizedBox.shrink();
            },
          ),
        ),
      ),
    );
  }

  void _triggerPayment(
    BuildContext context,
    SpeedNetworkingPaymentRequired state,
  ) {
    final p = state.razorpayPayload;
    final orderId = p['order_id']?.toString() ?? '';
    final key = p['key_id']?.toString() ?? p['key']?.toString() ?? '';
    final amount = (p['amount'] as num?) ?? 0;

    GstPromptSheet.ensureGstNumber(
      context,
      amount: amount > 0 ? amount : null,
      onProceed: (_) {
        if (!context.mounted) return;
        final profile = context.read<ProfileBloc>().state.profile;
        final prefill = p['prefill'] is Map ? (p['prefill'] as Map) : null;

        RazorpayService.instance.openCheckout(
          key: key,
          amount: amount,
          name: p['name']?.toString() ?? 'Peers Global',
          description:
              p['description']?.toString() ??
              'Speed Networking Event Fee - $eventTitle',
          orderId: orderId,
          prefillName: prefill?['name']?.toString() ?? profile?.displayName,
          prefillEmail: prefill?['email']?.toString() ?? profile?.email,
          prefillContact: prefill?['contact']?.toString() ?? profile?.phone,
          onSuccess: (resp) {
            if (!context.mounted) return;
            context.read<SpeedNetworkingBloc>().add(
              VerifyPaymentAndJoin(
                eventId: state.eventId,
                orderId: resp.orderId ?? orderId,
                paymentId: resp.paymentId ?? '',
                signature: resp.signature ?? '',
              ),
            );
          },
          onError: (resp) {
            if (!context.mounted) return;
            AppSnackBar.showError(
              context,
              resp.message ?? 'Payment cancelled or failed. Please try again.',
            );
          },
        );
      },
    );
  }

  Future<void> _openBlockedPeers(BuildContext context) async {
    await SpeedNetworkingBlockedPeersSheet.show(
      context,
      onPeerUnblocked: (peerId) {
        if (context.mounted) {
          context.read<SpeedNetworkingBloc>().add(
            UnblockPeerFromMatching(peerId),
          );
        }
      },
    );
    if (context.mounted) {
      context.read<SpeedNetworkingBloc>().add(const SyncBlockedPeers());
    }
  }

  void _confirmLeave(BuildContext context) {
    SpeedNetworkingLeaveBottomSheet.show(context).then((action) {
      if (!context.mounted || action == null) return;
      switch (action) {
        case SpeedNetworkingLeaveAction.leaveSession:
          context.read<SpeedNetworkingBloc>().add(
            const LeaveSpeedNetworkingSession(showSummary: false),
          );
          break;
        case SpeedNetworkingLeaveAction.viewSummary:
          context.read<SpeedNetworkingBloc>().add(
            const LeaveSpeedNetworkingSession(showSummary: true),
          );
          break;
        case SpeedNetworkingLeaveAction.close:
          break;
      }
    });
  }
}
