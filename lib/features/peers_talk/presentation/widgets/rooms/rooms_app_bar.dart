import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../../core/widgets/app_common_bar.dart';
import '../../bloc/discussion_rooms_bloc.dart';
import '../../bloc/discussion_rooms_event.dart';

class RoomsAppBar extends StatefulWidget implements PreferredSizeWidget {
  const RoomsAppBar({super.key, required this.onHistory});
  final VoidCallback? onHistory;
  @override
  Size get preferredSize => const AppCommonBar(title: '').preferredSize;
  @override
  State<RoomsAppBar> createState() => _RoomsAppBarState();
}

class _RoomsAppBarState extends State<RoomsAppBar> {
  final _controller = TextEditingController();
  bool _searching = false;

  void _search(String value) => context.read<DiscussionRoomsBloc>().add(
    DiscussionRoomsSearchChanged(value),
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AppCommonBar(
    title: 'Group Discussion',
    showBack: Navigator.canPop(context),
    showSearch: true,
    searchBeforeActions: true,
    isSearching: _searching,
    searchController: _controller,
    searchHint: 'What do you want to talk about?',
    onSearchTap: () => setState(() => _searching = true),
    onSearchChanged: _search,
    onSearchClose: () {
      _controller.clear();
      setState(() => _searching = false);
      _search('');
    },
    actions: [
      IconButton(
        tooltip: 'History',
        onPressed: widget.onHistory,
        icon: const Icon(Icons.history),
      ),
    ],
  );
}
