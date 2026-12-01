import 'package:flutter/material.dart';
import '../../../../core/services/agora_rtc_service.dart';
import '../../services/speed_networking_pip_service.dart';
import '../bloc/speed_networking_state.dart';
import 'speed_networking_call_controls.dart';
import 'speed_networking_call_top_bar.dart';
import 'speed_networking_local_pip_view.dart';
import 'speed_networking_peer_info_sheet.dart';
import 'speed_networking_remote_video_view.dart';

class SpeedNetworkingActiveViewport extends StatelessWidget {
  final SpeedNetworkingInCall state;
  final AgoraRtcService agoraService;
  final VoidCallback onToggleMic;
  final VoidCallback onToggleVideo;
  final VoidCallback onSwitchCamera;
  final VoidCallback onNextPeer;
  final VoidCallback onLeave;
  final VoidCallback? onExtend;
  final VoidCallback? onPip;

  const SpeedNetworkingActiveViewport({
    super.key,
    required this.state,
    required this.agoraService,
    required this.onToggleMic,
    required this.onToggleVideo,
    required this.onSwitchCamera,
    required this.onNextPeer,
    required this.onLeave,
    this.onExtend,
    this.onPip,
  });

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: SpeedNetworkingPipService.instance.isInPipNotifier,
      builder: (context, isInPip, _) {
        final media = MediaQuery.sizeOf(context);
        // Instant dimensions check: catches PiP mode immediately regardless of screen size
        final isMiniWindow = media.height < 520 && media.width < 340;
        final inPipMode = isInPip || isMiniWindow;

        if (inPipMode) {
          // Proportionally scale the floating local thumbnail to whatever size the PiP window is
          final localPipWidth = (media.width * 0.26).clamp(34.0, 72.0);
          final localPipHeight = localPipWidth * 1.42;
          final localRadius = (localPipWidth * 0.16).clamp(5.0, 10.0);

          // In Picture-in-Picture mode, render clean video feed with remote peer in background
          // and local user preview in floating corner thumbnail (WhatsApp style).
          return Stack(
            fit: StackFit.expand,
            children: [
              // Remote peer's video / placeholder
              SpeedNetworkingRemoteVideoView(
                remoteUid: state.remoteUid,
                isRemoteVideoMuted: state.isRemoteVideoMuted,
                isRemoteAudioMuted: state.isRemoteAudioMuted,
                channelId: state.match.channelId,
                peer: state.match.peer,
                agoraService: agoraService,
              ),

              // Local user's camera preview in the corner thumbnail
              Positioned(
                bottom: 8,
                right: 8,
                child: SpeedNetworkingLocalPipView(
                  isVideoDisabled: state.isVideoDisabled,
                  agoraService: agoraService,
                  width: localPipWidth,
                  height: localPipHeight,
                  borderRadius: localRadius,
                ),
              ),

              // Remote audio muted indicator badge
              if (state.isRemoteAudioMuted && state.remoteUid != null)
                Positioned(
                  top: 6,
                  left: 6,
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: const BoxDecoration(
                      color: Color(0xFFEF4444),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.mic_off_rounded,
                      size: 11,
                      color: Colors.white,
                    ),
                  ),
                ),
            ],
          );
        }

        final screenHeight = media.height;
        final isCompact = screenHeight < 680;
        final gap = isCompact ? 8.0 : 12.0;
        final bottomPad = isCompact ? 8.0 : 16.0;

        return Stack(
          children: [
            Positioned.fill(
              child: SpeedNetworkingRemoteVideoView(
                remoteUid: state.remoteUid,
                isRemoteVideoMuted: state.isRemoteVideoMuted,
                isRemoteAudioMuted: state.isRemoteAudioMuted,
                channelId: state.match.channelId,
                peer: state.match.peer,
                agoraService: agoraService,
              ),
            ),
            Positioned(
              top: 68,
              right: 16,
              child: SafeArea(
                child: SpeedNetworkingLocalPipView(
                  isVideoDisabled: state.isVideoDisabled,
                  agoraService: agoraService,
                ),
              ),
            ),
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: SafeArea(
                child: SpeedNetworkingCallTopBar(
                  currentRound: state.currentRound,
                  totalRounds: state.match.totalRounds,
                  secondsRemaining: state.secondsRemaining,
                  onLeave: onLeave,
                  onPip: onPip,
                  showExtendButton:
                      state.secondsRemaining <= 60 &&
                      state.secondsRemaining > 0 &&
                      state.canExtend,
                  isExtending: state.isExtending,
                  onExtend: onExtend,
                ),
              ),
            ),
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: SafeArea(
                top: false,
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 500),
                    child: Padding(
                      padding: EdgeInsets.only(bottom: bottomPad),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          SpeedNetworkingPeerInfoSheet(
                            peer: state.match.peer,
                            isRemoteAudioMuted: state.isRemoteAudioMuted,
                          ),
                          SizedBox(height: gap),
                          SpeedNetworkingCallControls(
                            isMicMuted: state.isMicMuted,
                            isVideoDisabled: state.isVideoDisabled,
                            isNextPeerLoading: state.isLeavingOrAdvancing,
                            secondsRemaining: state.secondsRemaining,
                            showExtendButton: false,
                            canExtend: state.canExtend,
                            extendCooldownSeconds: state.extendCooldownSeconds,
                            isExtending: state.isExtending,
                            onToggleMic: onToggleMic,
                            onToggleVideo: onToggleVideo,
                            onSwitchCamera: onSwitchCamera,
                            onNextPeer: onNextPeer,
                            onExtend: onExtend,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
