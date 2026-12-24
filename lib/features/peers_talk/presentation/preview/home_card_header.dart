part of '../peers_talk.dart';

extension _HomeCardHeader on _HomeState {
  Widget cardHeader(_Room r, Color sub) => Row(
    children: [
      Icon(
        r.global ? Icons.public : Icons.groups_outlined,
        color: sub,
        size: 20,
      ),
      const SizedBox(width: 8),
      Expanded(
        child: Text(
          r.scope,
          style: AppTypography.bodySmall.copyWith(color: sub),
        ),
      ),
      if (r.date == null && !r.ended)
        Chip(
          visualDensity: VisualDensity.compact,
          avatar: const Icon(
            Icons.graphic_eq_rounded,
            size: 20,
            color: AppColor.success,
          ),
          label: Text(
            'LIVE',
            style: AppTypography.labelSmall.copyWith(
              color: AppColor.lightTextPrimary,
            ),
          ),
          side: BorderSide.none,
          backgroundColor: AppColor.lightSurfaceSubtle,
        ),
    ],
  );
}
