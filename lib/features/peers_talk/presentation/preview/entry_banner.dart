part of '../peers_talk.dart';

extension _EntryBanner on _EntryState {
  Widget banner(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
    child: Material(
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: Ink(
        decoration: const BoxDecoration(color: AppColor.creativeNavy),
        child: InkWell(
          onTap: () => PeersTalkEntry._open(context, model),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                const DecoratedBox(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColor.primaryBlue,
                  ),
                  child: Padding(
                    padding: EdgeInsets.all(12),
                    child: Icon(
                      Icons.graphic_eq_rounded,
                      color: AppColor.white,
                      size: 24,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Group Discussion',
                        style: AppTypography.titleLarge.copyWith(
                          color: AppColor.white,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Open Mic · Open to all Peers',
                        style: AppTypography.bodySmall.copyWith(
                          color: AppColor.white,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right_rounded, color: AppColor.white),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
