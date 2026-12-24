part of '../live_rooms.dart';

extension _StagePager on _LiveStageState {
  Widget stagePager() => Row(
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      IconButton(
        onPressed: t.page > 1
            ? () {
                t.page--;
                t.sync();
              }
            : null,
        icon: const Icon(Icons.chevron_left),
      ),
      Text('${t.page} / ${t.lastPage}'),
      IconButton(
        onPressed: t.page < t.lastPage
            ? () {
                t.page++;
                t.sync();
              }
            : null,
        icon: const Icon(Icons.chevron_right),
      ),
    ],
  );

  Widget _countPill(BuildContext context, Object count) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
    decoration: BoxDecoration(
      color: DiscussionColors.of(context).accentFill,
      borderRadius: BorderRadius.circular(999),
    ),
    child: Text(
      '$count',
      style: TextStyle(
        color: DiscussionColors.of(context).ink,
        fontWeight: FontWeight.w500,
      ),
    ),
  );
}
