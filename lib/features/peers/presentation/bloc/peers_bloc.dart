import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/features/peers/domain/repositories/peers_repository.dart';
import 'package:unity/features/peers/presentation/bloc/peers_event.dart';
import 'package:unity/features/peers/presentation/bloc/peers_state.dart';
import 'package:unity/models/connection_model.dart';
import 'package:unity/models/member_model.dart';

class PeersBloc extends Bloc<PeersEvent, PeersState> {
  final PeersRepository repository;

  PeersBloc({required this.repository}) : super(PeersInitial()) {
    on<LoadPeersData>(_onLoadPeersData);
    on<LoadMoreDiscoverPeers>(_onLoadMoreDiscoverPeers);
    on<SearchPeers>(_onSearchPeers);
    on<AcceptConnectionRequestEvent>(_onAcceptConnectionRequest);
    on<DeclineConnectionRequestEvent>(_onDeclineConnectionRequest);
    on<CancelSentRequestEvent>(_onCancelSentRequest);
    on<BlockPeerEvent>(_onBlockPeer);
    on<UnblockPeerEvent>(_onUnblockPeer);
    on<SyncPeerStatusLocally>(_onSyncPeerStatusLocally);
  }

  void _onSyncPeerStatusLocally(
    SyncPeerStatusLocally event,
    Emitter<PeersState> emit,
  ) {
    if (state is! PeersLoaded) return;
    final currentState = state as PeersLoaded;

    List<SentRequestModel> updatedSentRequests = List.from(currentState.sentRequests);
    
    if (event.status == 'pending') {
      // Check if already in sentRequests
      final exists = updatedSentRequests.any((r) => r.memberId == event.memberId);
      if (!exists) {
        // Add a dummy sent request to mark as pending in UI
        updatedSentRequests.add(SentRequestModel(
          id: 'temp_${DateTime.now().millisecondsSinceEpoch}',
          name: '', 
          avatar: '',
          status: 'Pending',
          timestamp: DateTime.now(),
          memberId: event.memberId,
        ));
      }
    }

    if (event.isFollowing == true) {
      Set<String> updatedFollowedUserIds = Set.from(currentState.followedUserIds);
      updatedFollowedUserIds.add(event.memberId);
      emit(currentState.copyWith(
        sentRequests: updatedSentRequests,
        followedUserIds: updatedFollowedUserIds,
      ));
    } else {
      emit(currentState.copyWith(
        sentRequests: updatedSentRequests,
      ));
    }
  }

  Future<void> _onLoadPeersData(
    LoadPeersData event,
    Emitter<PeersState> emit,
  ) async {
    if (!event.forceRefresh && state is PeersLoaded) return;

    emit(PeersLoading());

    try {
      final results = await Future.wait([
        repository.getDiscoverPeers(page: 1),
        repository.getMyConnections(),
        repository.getIncomingRequests(),
        repository.getSentRequests(),
        repository.getBlockedUserIds(),
      ]);

      emit(PeersLoaded(
        discoverMembers: (results[0] as List).cast<MemberListItem>(),
        connections: (results[1] as List).cast<ConnectionModel>(),
        incomingRequests: (results[2] as List).cast<ConnectionRequestModel>(),
        sentRequests: (results[3] as List).cast<SentRequestModel>(),
        blockedUserIds: results[4] as Set<String>,
        discoverPage: 1,
        hasMoreDiscover: (results[0] as List).length >= 20,
      ));
    } catch (e) {
      emit(PeersError(e.toString()));
    }
  }

  Future<void> _onLoadMoreDiscoverPeers(
    LoadMoreDiscoverPeers event,
    Emitter<PeersState> emit,
  ) async {
    if (state is! PeersLoaded) return;
    final currentState = state as PeersLoaded;
    if (!currentState.hasMoreDiscover) return;

    final nextPage = currentState.discoverPage + 1;

    try {
      final newMembers = await repository.getDiscoverPeers(page: nextPage);
      emit(currentState.copyWith(
        discoverMembers: [...currentState.discoverMembers, ...newMembers],
        discoverPage: nextPage,
        hasMoreDiscover: newMembers.length >= 20,
      ));
    } catch (e) {
      // Keep existing data but show error
      emit(currentState.copyWith(errorMessage: e.toString()));
    }
  }

  Future<void> _onSearchPeers(
    SearchPeers event,
    Emitter<PeersState> emit,
  ) async {
    // Current implementation uses local search in UI for connections
    // For discover, it might need API search. 
    // For now, we rely on the UI filtering for connections.
  }

  Future<void> _onAcceptConnectionRequest(
    AcceptConnectionRequestEvent event,
    Emitter<PeersState> emit,
  ) async {
    if (state is! PeersLoaded) return;
    final currentState = state as PeersLoaded;

    try {
      await repository.acceptConnectionRequest(event.requesterId);
      add(const LoadPeersData(forceRefresh: true));
    } catch (e) {
      emit(currentState.copyWith(errorMessage: e.toString()));
    }
  }

  Future<void> _onDeclineConnectionRequest(
    DeclineConnectionRequestEvent event,
    Emitter<PeersState> emit,
  ) async {
    if (state is! PeersLoaded) return;
    final currentState = state as PeersLoaded;

    try {
      await repository.declineConnectionRequest(event.requestId);
      add(const LoadPeersData(forceRefresh: true));
    } catch (e) {
      emit(currentState.copyWith(errorMessage: e.toString()));
    }
  }

  Future<void> _onCancelSentRequest(
    CancelSentRequestEvent event,
    Emitter<PeersState> emit,
  ) async {
    if (state is! PeersLoaded) return;
    final currentState = state as PeersLoaded;

    try {
      await repository.cancelSentRequest(event.requestId);
      add(const LoadPeersData(forceRefresh: true));
    } catch (e) {
      emit(currentState.copyWith(errorMessage: e.toString()));
    }
  }

  Future<void> _onBlockPeer(
    BlockPeerEvent event,
    Emitter<PeersState> emit,
  ) async {
    if (state is! PeersLoaded) return;
    final currentState = state as PeersLoaded;

    try {
      await repository.blockPeer(event.userId);
      add(const LoadPeersData(forceRefresh: true));
    } catch (e) {
      emit(currentState.copyWith(errorMessage: e.toString()));
    }
  }

  Future<void> _onUnblockPeer(
    UnblockPeerEvent event,
    Emitter<PeersState> emit,
  ) async {
    if (state is! PeersLoaded) return;
    final currentState = state as PeersLoaded;

    try {
      await repository.unblockPeer(event.userId);
      add(const LoadPeersData(forceRefresh: true));
    } catch (e) {
      emit(currentState.copyWith(errorMessage: e.toString()));
    }
  }
}
