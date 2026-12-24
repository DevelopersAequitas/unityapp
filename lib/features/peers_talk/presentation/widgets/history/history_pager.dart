import 'package:flutter/material.dart';

class HistoryPager extends StatelessWidget {
  const HistoryPager({
    super.key,
    required this.page,
    required this.lastPage,
    required this.onPageSelected,
  });
  final int page, lastPage;
  final ValueChanged<int> onPageSelected;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      IconButton(
        tooltip: 'Previous page',
        onPressed: page > 1 ? () => onPageSelected(page - 1) : null,
        icon: const Icon(Icons.chevron_left),
      ),
      Text('$page / $lastPage'),
      IconButton(
        tooltip: 'Next page',
        onPressed: page < lastPage ? () => onPageSelected(page + 1) : null,
        icon: const Icon(Icons.chevron_right),
      ),
    ],
  );
}
