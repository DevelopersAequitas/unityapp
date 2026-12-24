part of '../peers_talk.dart';

class _Dock extends StatelessWidget {
  static final titleStyle = AppTypography.titleMedium.copyWith(
    inherit: false,
    color: AppColor.white,
    height: 1.25,
  );

  static double heightFor(BuildContext context, String name, double width) {
    final scaler = MediaQuery.textScalerOf(context);
    // Reserve space for the waveform, separators, gaps and close button.
    final title = TextPainter(
      text: TextSpan(text: name, style: titleStyle),
      textDirection: Directionality.of(context),
      textScaler: scaler,
      maxLines: 3,
    )..layout(maxWidth: math.max(1.0, width - 134));
    final height = title.height + scaler.scale(12) * 1.3 + 20;
    title.dispose();
    return math.max(62.0, height.ceilToDouble());
  }

  const _Dock(this.model, {this.navigator, this.live, this.handsBloc});
  final TalkSession? live;
  final RaisedHandsBloc? handsBloc;
  final GlobalKey<NavigatorState>? navigator;
  final _Preview model;
  @override
  Widget build(BuildContext context) {
    final room = model.active;
    final name = live?.name ?? room!.name;
    final count =
        live?.count ??
        (room!.count +
            1 -
            model.blocked
                .where(
                  (id) =>
                      !room.removed.contains(id) &&
                      (!room.mine ||
                          room.invited.contains(id) ||
                          room.stage.contains(id)),
                )
                .length);
    final divider = SizedBox(
      height: 32,
      child: VerticalDivider(
        width: 1,
        color: AppColor.white.withValues(alpha: .24),
      ),
    );
    return Material(
      key: const ValueKey('peers-talk-wave'),
      color: AppColor.creativeNavy,
      elevation: 8,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: AppColor.secondaryBlue),
      ),
      clipBehavior: Clip.antiAlias,
      child: Ink(
        decoration: const BoxDecoration(color: AppColor.creativeNavy),
        child: Row(
          children: [
            Expanded(
              child: Semantics(
                container: true,
                excludeSemantics: true,
                label: live == null
                    ? (name == 'Open Mic'
                          ? 'Open Mic preview'
                          : 'Open $name preview')
                    : 'Open $name',
                button: true,
                onTap: () => restore(context, room),
                child: InkWell(
                  onTap: () => restore(context, room),
                  child: Row(
                    children: [
                      const SizedBox(
                        width: 68,
                        child: Center(child: _TalkWave()),
                      ),
                      divider,
                      const SizedBox(width: 12),
                      Expanded(
                        child: _DockInfo(name: name, count: count),
                      ),
                      const SizedBox(width: 4),
                    ],
                  ),
                ),
              ),
            ),
            divider,
            IconButton(
              onPressed: live == null ? model.leave : () => live!.leave(),
              icon: const Icon(
                Icons.close_rounded,
                color: AppColor.white,
                semanticLabel: 'Leave discussion',
              ),
            ),
          ],
        ),
      ),
    );
  }
}
