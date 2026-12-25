part of '../peers_talk.dart';

/// The small player that stays while the discussion screen is closed: who is
/// talking, my microphone, and a way out. Tapping it goes back in.
class _Dock extends StatelessWidget {
  static final titleStyle = AppTypography.bodyLarge.copyWith(
    fontWeight: FontWeight.w500,
    height: 1.25,
  );
  static const _wave = 40.0, _button = 44.0, _gap = 8.0;

  static double _scale(BuildContext context) =>
      MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 1.4);

  static double widthFor(BuildContext context, {required bool hasMic}) =>
      _gap * 2 + _wave + 96 * _scale(context) + _button * (hasMic ? 2 : 1) + 4;

  static double heightFor(BuildContext context, String name) {
    final scaler = MediaQuery.textScalerOf(context);
    final title = TextPainter(
      text: TextSpan(text: name, style: titleStyle),
      textDirection: Directionality.of(context),
      textScaler: scaler,
      maxLines: 2,
    )..layout(maxWidth: 96 * _scale(context));
    final height = title.height + scaler.scale(12) * 1.3 + _gap * 2;
    title.dispose();
    return math.max(56, height.ceilToDouble());
  }

  const _Dock(this.model, {this.navigator, this.live, this.handsBloc});
  final TalkSession? live;
  final RaisedHandsBloc? handsBloc;
  final GlobalKey<NavigatorState>? navigator;
  final _Preview model;

  /// Counts for the preview, which has no server behind it.
  String _previewStatus(_Room room) {
    final hidden = model.blocked.where(
      (id) =>
          !room.removed.contains(id) &&
          (!room.mine || room.invited.contains(id) || room.stage.contains(id)),
    );
    return '${room.count + 1 - hidden.length} listening';
  }

  static String _status(TalkSession talk) {
    final talking = talk.speakingName;
    if (talking != null) {
      return talking == 'You'
          ? 'You’re talking'
          : '${talking.split(' ').first} is talking';
    }
    if (talk.waiting) return 'Only you here';
    return '${math.max(1, talk.count)} here';
  }

  @override
  Widget build(BuildContext context) {
    final room = model.active;
    final talk = live;
    final name = talk?.name ?? room!.name;
    final colors = DiscussionColors.of(context);
    return Material(
      key: const ValueKey('peers-talk-wave'),
      color: Theme.of(context).colorScheme.surface,
      elevation: 4,
      shadowColor: AppColor.black.withValues(alpha: .3),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(28),
        side: BorderSide(color: colors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              container: true,
              excludeSemantics: true,
              label: talk != null
                  ? 'Open $name'
                  : name == 'Open Mic'
                  ? 'Open Mic preview'
                  : 'Open $name preview',
              button: true,
              onTap: () => restore(context, room),
              child: InkWell(
                onTap: () => restore(context, room),
                child: Row(
                  children: [
                    const SizedBox(width: _gap),
                    _DockWave(
                      isPlaying: talk == null || talk.speaking != null,
                      unread: talk?.unreadMessages ?? 0,
                    ),
                    const SizedBox(width: _gap),
                    Expanded(
                      child: _DockInfo(
                        name: name,
                        status: talk == null
                            ? _previewStatus(room!)
                            : _status(talk),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (talk != null && talk.canSpeak)
            _control(
              icon: talk.mic ? Icons.mic_none_outlined : Icons.mic_off_outlined,
              label: talk.mic ? 'Mute' : 'Unmute',
              color: talk.mic ? AppColor.primaryBlue : colors.ink,
              onTap: () => talk.setMic(!talk.mic, report: true),
            ),
          _control(
            icon: Icons.close_rounded,
            label: 'Leave discussion',
            color: AppColor.primaryPink,
            onTap: talk == null ? model.leave : talk.leave,
          ),
          const SizedBox(width: 4),
        ],
      ),
    );
  }

  Widget _control({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) => SizedBox.square(
    dimension: _button,
    child: IconButton(
      onPressed: onTap,
      icon: Icon(icon, size: 24, color: color, semanticLabel: label),
    ),
  );
}
