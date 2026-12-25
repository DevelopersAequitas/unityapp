part of '../live_rooms.dart';

extension _StageControls on _LiveStageState {
  Widget stageControls(BuildContext context, RaisedHandsState handsState) {
    final colors = DiscussionColors.of(context);
    return Material(
      color: Theme.of(context).colorScheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        side: BorderSide(color: colors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (t.chatAllowed) _chatPeek(context),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: _StageButton(
                      icon: Icons.logout_rounded,
                      label: 'Leave',
                      fill: AppColor.primaryPink.withValues(alpha: .12),
                      ink: AppColor.primaryPink,
                      onTap: () => perform(leaveRoom),
                    ),
                  ),
                  Expanded(child: _voiceButton(context, handsState)),
                  Expanded(
                    child: t.chatAllowed
                        ? _StageButton(
                            icon: Icons.chat_bubble_outline,
                            label: 'Chat',
                            tooltip: 'GD chat',
                            badge: t.unreadMessages,
                            onTap: () => openChat(context),
                          )
                        : const SizedBox.shrink(),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// The latest messages. A tap or a pull upwards opens the whole chat.
  Widget _chatPeek(BuildContext context) => Semantics(
    button: true,
    label: 'Open chat',
    child: InkWell(
      onTap: () => openChat(context),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onVerticalDragEnd: (drag) {
          if ((drag.primaryVelocity ?? 0) < 0) openChat(context);
        },
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
          child: Column(
            children: [
              const SheetHandle(),
              const SizedBox(height: 12),
              _StageMessages(t),
            ],
          ),
        ),
      ),
    ),
  );

  Future<void> openChat(BuildContext context) async {
    if (_chatShown) return;
    _chatShown = true;
    t.showChat(true);
    await ChatSheet.show(context, () => createDiscussionChatBloc(t));
    _chatShown = false;
    if (session == t.session) t.showChat(false);
  }

  /// The one main action: talk, or ask to.
  Widget _voiceButton(BuildContext context, RaisedHandsState handsState) {
    if (t.canSpeak) {
      return _StageButton(
        size: 64,
        icon: t.mic ? Icons.mic_none_outlined : Icons.mic_off_outlined,
        label: t.mic ? 'Mute' : 'Unmute',
        fill: t.mic ? AppColor.primaryBlue : null,
        ink: t.mic ? AppColor.white : null,
        onTap: busy
            ? null
            : () => perform(() => t.setMic(!t.mic, report: true)),
      );
    }
    if (t.role == 'listener' && t.handsAllowed && t.invitation == null) {
      final raised = handsState.snapshot.isRaised;
      return _StageButton(
        size: 64,
        icon: Icons.front_hand_outlined,
        label: raised ? 'Hand raised' : 'Raise hand',
        fill: raised
            ? AppColor.warning.withValues(alpha: .2)
            : AppColor.primaryBlue,
        ink: raised ? null : AppColor.white,
        onTap: busy || t.changingHand || raised
            ? null
            : () => widget.handsBloc.add(const RaisedHandSetRequested(true)),
      );
    }
    final muted = DiscussionColors.of(context).muted;
    return t.waiting
        ? _StageButton(
            size: 64,
            icon: Icons.mic_off_outlined,
            label: 'Mic off',
            ink: muted,
            onTap: null,
          )
        : _StageButton(
            size: 64,
            icon: Icons.headphones_outlined,
            label: 'Listening',
            ink: muted,
            onTap: null,
          );
  }
}
