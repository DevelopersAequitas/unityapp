part of '../peers_talk.dart';

class _DockInfo extends StatelessWidget {
  const _DockInfo({required this.name, required this.count});
  final String name;
  final int count;
  @override
  Widget build(BuildContext context) => Column(
    mainAxisAlignment: MainAxisAlignment.center,
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        name,
        maxLines: 3,
        overflow: TextOverflow.ellipsis,
        style: _Dock.titleStyle,
      ),
      const SizedBox(height: 4),
      Row(
        children: [
          const StatusDot(AppColor.success),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              '$count listening',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.bodySmall.copyWith(
                color: AppColor.white,
                height: 1.3,
              ),
            ),
          ),
        ],
      ),
    ],
  );
}
