import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/services/activity_limits_service.dart';
import '../../../../core/events/peers_event_bus.dart';
import '../../../peers/domain/usecases/follow_user_usecase.dart';
import '../../../peers/domain/usecases/send_connection_request_usecase.dart';
import '../../../peers/domain/usecases/toggle_peer_bookmark_usecase.dart';
import '../../../peers/domain/usecases/unfollow_user_usecase.dart';
import '../../domain/usecases/get_followers_usecase.dart';
import 'followers_event.dart';
import 'followers_state.dart';
import '../../../../core/utils/peer_name.dart';

class FollowersBloc extends Bloc<FollowersEvent, FollowersState> {
  final GetFollowersUseCase getFollowersUseCase;
  final FollowUserUseCase followUserUseCase;
  final UnfollowUserUseCase unfollowUserUseCase;
  final TogglePeerBookmarkUseCase togglePeerBookmarkUseCase;
  final SendConnectionRequestUseCase sendConnectionRequestUseCase;
  StreamSubscription<PeerBusEvent>? _busSubscription;

  FollowersBloc({
    required this.getFollowersUseCase,
    required this.followUserUseCase,
    required this.unfollowUserUseCase,
    required this.togglePeerBookmarkUseCase,
    required this.sendConnectionRequestUseCase,
  }) : super(const FollowersState()) {
    on<FollowersFetchRequested>(_onFetchRequested);
    on<FollowersLoadMoreRequested>(_onLoadMoreRequested);
    on<FollowersSearchChanged>(_onSearchChanged);
    on<FollowersToggleFollowRequested>(_onToggleFollowRequested);
    on<FollowersToggleBookmarkRequested>(_onToggleBookmarkRequested);
    on<FollowersSendConnectionRequested>(_onSendConnectionRequested);
    on<FollowersPeerFollowSynced>(_onPeerFollowSynced);
    on<FollowersPeerBookmarkSynced>(_onPeerBookmarkSynced);
    on<FollowersPeerConnectionSynced>(_onPeerConnectionSynced);

    _busSubscription = PeersEventBus.instance.stream.listen((event) {
      if (isClosed) return;
      if (event is PeerFollowToggledEvent) {
        add(FollowersPeerFollowSynced(
          peerId: event.peerId,
          isFollowing: event.isFollowing,
        ));
      } else if (event is PeerBookmarkToggledEvent) {
        add(FollowersPeerBookmarkSynced(
          peerId: event.peerId,
          isBookmarked: event.isBookmarked,
        ));
      } else if (event is PeerConnectionRequestedEvent) {
        add(FollowersPeerConnectionSynced(
          peerId: event.peerId,
          connectionStatus: 'pending_sent',
        ));
      } else if (event is PeerConnectionAcceptedEvent) {
        add(FollowersPeerConnectionSynced(
          peerId: event.peerId,
          connectionStatus: 'connected',
        ));
      } else if (event is PeerConnectionDeclinedEvent) {
        add(FollowersPeerConnectionSynced(
          peerId: event.peerId,
          connectionStatus: 'none',
        ));
      } else if (event is PeerConnectionCancelledEvent) {
        add(FollowersPeerConnectionSynced(
          peerId: event.peerId,
          connectionStatus: 'none',
        ));
      }
    });
  }

  Future<void> _onFetchRequested(
    FollowersFetchRequested event,
    Emitter<FollowersState> emit,
  ) async {
    if (!event.refresh && state.status == FollowersStatus.loading) return;

    final targetUserId = event.userId ?? state.userId;
    emit(state.copyWith(
      status: FollowersStatus.loading,
      userId: targetUserId,
      searchQuery: event.search ?? state.searchQuery,
      errorMessage: null,
    ));

    try {
      final items = await getFollowersUseCase(
        userId: targetUserId,
        page: 1,
        search: event.search ?? state.searchQuery,
      );

      emit(state.copyWith(
        status: FollowersStatus.success,
        followers: items.where((f) => hasRealPeerName(f.name)).toList(),
        currentPage: 1,
        hasMore: items.length >= 30,
        errorMessage: null,
      ));
    } catch (e) {
      emit(state.copyWith(
        status: FollowersStatus.failure,
        errorMessage: 'Unable to load followers list. Please try again.',
      ));
    }
  }

  Future<void> _onLoadMoreRequested(
    FollowersLoadMoreRequested event,
    Emitter<FollowersState> emit,
  ) async {
    if (state.isLoadingMore || !state.hasMore || state.status != FollowersStatus.success) {
      return;
    }

    emit(state.copyWith(isLoadingMore: true));
    final nextPage = state.currentPage + 1;

    try {
      final moreItems = await getFollowersUseCase(
        userId: state.userId,
        page: nextPage,
        search: state.searchQuery,
      );

      final existingIds = state.followers.map((f) => f.id).toSet();
      final newUnique = moreItems.where((f) => !existingIds.contains(f.id)).toList();

      emit(state.copyWith(
        followers: [
          ...state.followers,
          ...newUnique.where((f) => hasRealPeerName(f.name)),
        ],
        currentPage: nextPage,
        hasMore: moreItems.length >= 30,
        isLoadingMore: false,
      ));
    } catch (_) {
      emit(state.copyWith(isLoadingMore: false));
    }
  }

  void _onSearchChanged(
    FollowersSearchChanged event,
    Emitter<FollowersState> emit,
  ) {
    emit(state.copyWith(searchQuery: event.query));
  }

  Future<void> _onToggleFollowRequested(
    FollowersToggleFollowRequested event,
    Emitter<FollowersState> emit,
  ) async {
    final followerId = event.followerId;
    if (followerId.isEmpty) return;

    final isCurrentlyFollowing = event.isCurrentlyFollowing;
    final nextFollowing = !isCurrentlyFollowing;
    if (nextFollowing &&
        !await ActivityLimitsService.instance.allowOrUpgrade('peer.follow')) {
      return;
    }

    // Optimistic update
    final optimisticList = state.followers.map((f) {
      if (f.id == followerId) {
        return f.copyWith(isFollowing: nextFollowing);
      }
      return f;
    }).toList();
    emit(state.copyWith(followers: optimisticList));

    PeersEventBus.instance.emit(
      PeerFollowToggledEvent(
        peerId: followerId,
        isFollowing: nextFollowing,
      ),
    );

    try {
      if (isCurrentlyFollowing) {
        await unfollowUserUseCase(followerId);
      } else {
        await followUserUseCase(followerId);
      }
    } catch (e) {
      // Revert optimistic update
      final reverted = state.followers.map((f) {
        if (f.id == followerId) {
          return f.copyWith(isFollowing: isCurrentlyFollowing);
        }
        return f;
      }).toList();
      emit(state.copyWith(
        followers: reverted,
        errorMessage: isCurrentlyFollowing ? 'Failed to unfollow peer' : 'Failed to follow peer',
      ));
      PeersEventBus.instance.emit(
        PeerFollowToggledEvent(
          peerId: followerId,
          isFollowing: isCurrentlyFollowing,
        ),
      );
    }
  }

  Future<void> _onToggleBookmarkRequested(
    FollowersToggleBookmarkRequested event,
    Emitter<FollowersState> emit,
  ) async {
    final peerId = event.peerId;
    if (peerId.isEmpty) return;

    final nextBookmarked = !event.isCurrentlyBookmarked;
    if (nextBookmarked &&
        !await ActivityLimitsService.instance.allowOrUpgrade('peer.bookmark')) {
      return;
    }

    // Optimistic update
    final optimisticList = state.followers.map((f) {
      if (f.id == peerId) {
        return f.copyWith(isBookmarked: nextBookmarked);
      }
      return f;
    }).toList();
    emit(state.copyWith(followers: optimisticList));

    PeersEventBus.instance.emit(
      PeerBookmarkToggledEvent(
        peerId: peerId,
        isBookmarked: nextBookmarked,
      ),
    );

    try {
      await togglePeerBookmarkUseCase(peerId, event.isCurrentlyBookmarked);
    } catch (e) {
      // Revert
      final reverted = state.followers.map((f) {
        if (f.id == peerId) {
          return f.copyWith(isBookmarked: event.isCurrentlyBookmarked);
        }
        return f;
      }).toList();
      emit(state.copyWith(
        followers: reverted,
        errorMessage: 'Failed to update bookmark',
      ));
      PeersEventBus.instance.emit(
        PeerBookmarkToggledEvent(
          peerId: peerId,
          isBookmarked: event.isCurrentlyBookmarked,
        ),
      );
    }
  }

  Future<void> _onSendConnectionRequested(
    FollowersSendConnectionRequested event,
    Emitter<FollowersState> emit,
  ) async {
    final peerId = event.peerId;
    if (peerId.isEmpty) return;

    if (!await ActivityLimitsService.instance.allowOrUpgrade(
      'connection_request.send',
    )) {
      return;
    }

    // Optimistic update
    final optimisticList = state.followers.map((f) {
      if (f.id == peerId) {
        return f.copyWith(connectionStatus: 'pending_sent');
      }
      return f;
    }).toList();
    emit(state.copyWith(followers: optimisticList));

    PeersEventBus.instance.emit(
      PeerConnectionRequestedEvent(peerId: peerId),
    );

    try {
      await sendConnectionRequestUseCase(peerId);
    } catch (e) {
      final reverted = state.followers.map((f) {
        if (f.id == peerId) {
          return f.copyWith(connectionStatus: 'none');
        }
        return f;
      }).toList();
      emit(state.copyWith(
        followers: reverted,
        errorMessage: 'Failed to send connection request',
      ));
      PeersEventBus.instance.emit(
        PeerConnectionCancelledEvent(peerId: peerId),
      );
    }
  }

  void _onPeerFollowSynced(
    FollowersPeerFollowSynced event,
    Emitter<FollowersState> emit,
  ) {
    final updated = state.followers.map((f) {
      if (f.id == event.peerId) {
        return f.copyWith(isFollowing: event.isFollowing);
      }
      return f;
    }).toList();
    emit(state.copyWith(followers: updated));
  }

  void _onPeerBookmarkSynced(
    FollowersPeerBookmarkSynced event,
    Emitter<FollowersState> emit,
  ) {
    final updated = state.followers.map((f) {
      if (f.id == event.peerId) {
        return f.copyWith(isBookmarked: event.isBookmarked);
      }
      return f;
    }).toList();
    emit(state.copyWith(followers: updated));
  }

  void _onPeerConnectionSynced(
    FollowersPeerConnectionSynced event,
    Emitter<FollowersState> emit,
  ) {
    final updated = state.followers.map((f) {
      if (f.id == event.peerId) {
        return f.copyWith(connectionStatus: event.connectionStatus);
      }
      return f;
    }).toList();
    emit(state.copyWith(followers: updated));
  }

  @override
  Future<void> close() {
    _busSubscription?.cancel();
    return super.close();
  }
}
