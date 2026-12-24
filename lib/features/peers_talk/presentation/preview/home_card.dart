part of '../peers_talk.dart';

extension _HomeCard on _HomeState {
  Widget card(_Room r) {
    final global = r.global;
    final ink = global
        ? AppColor.white
        : Theme.of(context).colorScheme.onSurface;
    final sub = global
        ? AppColor.white.withValues(alpha: .7)
        : Theme.of(context).colorScheme.onSurfaceVariant;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: Theme.of(context).colorScheme.surface,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: Theme.of(context).colorScheme.outlineVariant),
        ),
        child: Ink(
          decoration: BoxDecoration(
            color: global ? AppColor.creativeNavy : null,
          ),
          child: InkWell(
            onTap: () {
              if (model.active != null && model.active != r) {
                _notice(
                  context,
                  'Leave your current preview before opening another discussion.',
                );
                return;
              }
              _open(Navigator.of(context), model, r);
            },
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  cardHeader(r, sub),
                  const SizedBox(height: 8),
                  Text(
                    r.name,
                    style: AppTypography.titleLarge.copyWith(color: ink),
                  ),
                  const SizedBox(height: 4),
                  Text(r.topic, style: TextStyle(color: sub)),
                  const SizedBox(height: 12),
                  Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      for (final i
                          in [r.host, ...r.stage.where((i) => i != r.host)]
                              .where(
                                (i) =>
                                    !r.removed.contains(i) &&
                                    !model.blocked.contains(i),
                              )
                              .take(3))
                        _Face(i, size: 32),
                      Text(
                        r.ended
                            ? 'Ended'
                            : r.date != null
                            ? _when(context, r.date!)
                            : '${r.count + (r.mine || model.active == r ? 1 : 0)} peers',
                        style: TextStyle(
                          color: ink,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      Icon(Icons.arrow_forward_rounded, color: ink, size: 20),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
