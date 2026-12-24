import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/entities/discussion_failure.dart';
import '../../../peers/domain/entities/peer_entity.dart';
import '../../domain/usecases/search_discussion_peers_use_case.dart';
import 'peer_search_event.dart';
import 'peer_search_state.dart';

/// Peer search shared by the form and the Add Peers sheet.
class PeerSearchBloc extends Bloc<PeerSearchEvent, PeerSearchState> {
  PeerSearchBloc({
    required SearchDiscussionPeersUseCase searchPeers,
    required Duration debounce,
    bool listsAllWhenEmpty = false,
  }) : _searchPeers = searchPeers,
       _pause = debounce,
       _listsAllWhenEmpty = listsAllWhenEmpty,
       super(const PeerSearchState()) {
    on<PeerSearchChanged>(_onChanged);
    on<PeerSearchSubmitted>((event, emit) => _search(event.query.trim(), emit));
    on<PeerSearchCleared>((event, emit) => _clear(emit));
  }

  final SearchDiscussionPeersUseCase _searchPeers;
  final Duration _pause;
  final bool _listsAllWhenEmpty;
  Timer? _debounce;
  int _generation = 0;

  void _onChanged(PeerSearchChanged event, Emitter<PeerSearchState> emit) {
    final query = event.query.trim();
    if (query.isEmpty && !_listsAllWhenEmpty) return _clear(emit);
    _generation++;
    _debounce?.cancel();
    emit(PeerSearchState(status: PeerSearchStatus.loading, query: query));
    _debounce = Timer(_pause, () => add(PeerSearchSubmitted(query)));
  }

  void _clear(Emitter<PeerSearchState> emit) {
    _generation++;
    _debounce?.cancel();
    emit(const PeerSearchState());
  }

  Future<void> _search(String query, Emitter<PeerSearchState> emit) async {
    _debounce?.cancel();
    if (query.isEmpty && !_listsAllWhenEmpty) return;
    final generation = ++_generation;
    PeerSearchState next(PeerSearchStatus status, List<PeerEntity> results) =>
        PeerSearchState(status: status, query: query, results: results);
    emit(next(PeerSearchStatus.loading, state.results));
    try {
      final results = await _searchPeers(query);
      if (generation != _generation) return;
      emit(next(PeerSearchStatus.success, results));
    } on DiscussionFailure catch (failure) {
      if (generation != _generation) return;
      emit(
        PeerSearchState(
          status: PeerSearchStatus.success,
          query: query,
          notice: failure.message,
        ),
      );
    } catch (_) {
      if (generation != _generation) return;
      emit(next(PeerSearchStatus.error, state.results));
    }
  }

  @override
  Future<void> close() {
    _debounce?.cancel();
    return super.close();
  }
}
