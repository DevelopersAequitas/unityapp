import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../bloc/peer_search_bloc.dart';
import '../../bloc/peer_search_event.dart';
import '../../bloc/peer_search_state.dart';
import '../../discussion_colors.dart';

class PeerSearchField extends StatefulWidget {
  const PeerSearchField({super.key});
  @override
  State<PeerSearchField> createState() => _PeerSearchFieldState();
}

class _PeerSearchFieldState extends State<PeerSearchField> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<PeerSearchBloc>();
    OutlineInputBorder border(BorderSide side) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: side,
    );
    return BlocConsumer<PeerSearchBloc, PeerSearchState>(
      // Choosing a Peer clears the search, so clear the text with it.
      listenWhen: (before, now) => before.query.isNotEmpty && now.query.isEmpty,
      listener: (_, _) => _controller.clear(),
      builder: (context, state) => TextField(
        controller: _controller,
        onChanged: (value) => bloc.add(PeerSearchChanged(value)),
        onSubmitted: (value) => bloc.add(PeerSearchSubmitted(value)),
        decoration: InputDecoration(
          labelText: 'Search all Peers',
          prefixIcon: const Icon(Icons.search_rounded),
          filled: true,
          fillColor: Theme.of(context).colorScheme.surface,
          border: border(BorderSide.none),
          enabledBorder: border(
            BorderSide(color: DiscussionColors.of(context).border),
          ),
          suffixIcon: Icon(
            state.isSearching
                ? Icons.hourglass_empty_rounded
                : Icons.people_outline_rounded,
          ),
        ),
      ),
    );
  }
}
