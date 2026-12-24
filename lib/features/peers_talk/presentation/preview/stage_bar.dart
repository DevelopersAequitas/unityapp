part of '../peers_talk.dart';

extension _StageBar on _StageState {
  Widget stageBar(BuildContext context) => Material(
    elevation: 12,
    child: SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (joined) stageTools(context),
            const SizedBox(height: 8),
            FilledButton(
              style: joined
                  ? FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(48),
                      backgroundColor: Theme.of(context).colorScheme.error,
                      foregroundColor: AppColor.white,
                    )
                  : discussionActionStyle,
              onPressed: () {
                if (joined || r.date != null || r.ended) {
                  exit();
                } else {
                  change(() => m.join(r));
                }
              },
              child: Text(
                joined
                    ? 'Leave preview'
                    : r.date != null || r.ended
                    ? 'Back to discussions'
                    : r.mine
                    ? 'Start preview'
                    : 'Join as listener',
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
