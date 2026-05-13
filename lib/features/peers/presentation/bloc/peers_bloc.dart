import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/features/peers/domain/repositories/peers_repository.dart';
import 'package:unity/features/peers/presentation/bloc/peers_event.dart';
import 'package:unity/features/peers/presentation/bloc/peers_state.dart';
import 'package:unity/models/connection_model.dart';
import 'package:unity/models/member_model.dart';

import 'package:unity/features/peers/domain/usecases/get_current_user_id_usecase.dart';
import 'package:unity/features/peers/domain/usecases/get_following_user_ids_usecase.dart';
import 'package:unity/features/profile/domain/usecases/follow_user_usecase.dart';
import 'package:unity/services/event_bus_service.dart';
import 'dart:async';

class PeersBloc extends Bloc<PeersEvent, PeersState> {
  final PeersRepository repository;
  final GetCurrentUserIdUseCase getCurrentUserIdUseCase;
  final GetFollowingUserIdsUseCase getFollowingUserIdsUseCase;
  final FollowUserUseCase followUserUseCase;
  StreamSubscription? _eventSubscription;

  PeersBloc({
    required this.repository,
    required this.getCurrentUserIdUseCase,
    required this.getFollowingUserIdsUseCase,
    required this.followUserUseCase,
  }) : super(PeersInitial()) {
    on<LoadPeersData>(_onLoadPeersData);
    on<LoadMoreDiscoverPeers>(_onLoadMoreDiscoverPeers);
    on<SearchPeers>(_onSearchPeers);
    on<AcceptConnectionRequestEvent>(_onAcceptConnectionRequest);
    on<DeclineConnectionRequestEvent>(_onDeclineConnectionRequest);
    on<CancelSentRequestEvent>(_onCancelSentRequest);
    on<BlockPeerEvent>(_onBlockPeer);
    on<UnblockPeerEvent>(_onUnblockPeer);
    on<SyncPeerStatusLocally>(_onSyncPeerStatusLocally);
    on<FollowPeerEvent>(_onFollowPeer);

    _eventSubscription = EventBusService.instance.eventStream.listen((event) {
      if (event.type == AppEventType.newConnectionRequest || 
          event.type == AppEventType.refreshAll) {
        add(const LoadPeersData(forceRefresh: true));
      }
    });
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
    print('DEBUG: Loading Peers Data (forceRefresh: ${event.forceRefresh})');
    if (!event.forceRefresh && state is PeersLoaded) return;

    emit(PeersLoading());

    try {
      final results = await Future.wait([
        repository.getDiscoverPeers(page: 1),
        repository.getMyConnections(),
        repository.getIncomingRequests(),
        repository.getSentRequests(),
        repository.getBlockedUserIds(),
        getFollowingUserIdsUseCase(),
      ]);

      final currentUserId = await getCurrentUserIdUseCase();

      List<MemberListItem> discoverMembers = (results[0] as List).cast<MemberListItem>();
      List<ConnectionModel> connections = (results[1] as List).cast<ConnectionModel>();

      if (currentUserId != null) {
        discoverMembers = discoverMembers.where((m) => m.id != currentUserId).toList();
        connections = connections.where((c) => c.id != currentUserId).toList();
      }

      final followedIds = results[5] as Set<String>;
      final sentRequests = (results[3] as List).cast<SentRequestModel>();
      final blocked = results[4] as Set<String>;

      // Merge IDs from sent requests into followedUserIds for UI consistency
      // As requested: "check to whom request sent already for those users shows following"
      final mergedFollowedIds = Set<String>.from(followedIds);
      for (var req in sentRequests) {
        if (req.memberId.isNotEmpty) {
          mergedFollowedIds.add(req.memberId);
        }
      }

      print('DEBUG: Merged Followed IDs (including sent requests): $mergedFollowedIds');

      emit(PeersLoaded(
        discoverMembers: discoverMembers,
        connections: connections,
        incomingRequests: (results[2] as List).cast<ConnectionRequestModel>(),
        sentRequests: sentRequests,
        blockedUserIds: blocked,
        followedUserIds: mergedFollowedIds,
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
      final currentUserId = await getCurrentUserIdUseCase();
      var filteredNewMembers = newMembers;
      if (currentUserId != null) {
        filteredNewMembers = newMembers.where((m) => m.id != currentUserId).toList();
      }

      emit(currentState.copyWith(
        discoverMembers: [...currentState.discoverMembers, ...filteredNewMembers],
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

  Future<void> _onFollowPeer(
    FollowPeerEvent event,
    Emitter<PeersState> emit,
  ) async {
    print('DEBUG: FollowPeerEvent for userId: ${event.userId}');
    if (state is! PeersLoaded) {
      print('DEBUG: State is not PeersLoaded, ignoring follow event');
      return;
    }
    final currentState = state as PeersLoaded;

    // Check if already following (Follow-only logic)
    if (currentState.followedUserIds.contains(event.userId)) {
      print('DEBUG: User already followed, ignoring follow event');
      return;
    }

    // Optimistic update
    print('DEBUG: Performing optimistic follow update for ${event.userId}');
    final updatedFollowed = Set<String>.from(currentState.followedUserIds)..add(event.userId);
    emit(currentState.copyWith(followedUserIds: updatedFollowed));

    try {
      print('DEBUG: Calling Follow API for ${event.userId}');
      await followUserUseCase(event.userId);
      print('DEBUG: Follow API success for ${event.userId}');
    } catch (e) {
      print('DEBUG: Follow API FAILED for ${event.userId}: $e');
      // Rollback on error
      final rollbackFollowed = Set<String>.from(currentState.followedUserIds)..remove(event.userId);
      emit(currentState.copyWith(
        followedUserIds: rollbackFollowed,
        errorMessage: 'Failed to follow user: $e',
      ));
    }
  }

  @override
  Future<void> close() {
    _eventSubscription?.cancel();
    return super.close();
  }
}
