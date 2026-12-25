import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/services/activity_limits_service.dart';
import '../../../../core/events/peers_event_bus.dart';
import '../../../peers/domain/usecases/follow_user_usecase.dart';
import '../../../peers/domain/usecases/send_connection_request_usecase.dart';
import '../../../peers/domain/usecases/toggle_peer_bookmark_usecase.dart';
import '../../../peers/domain/usecases/unfollow_user_usecase.dart';
import '../../domain/usecases/get_profile_views_usecase.dart';
import 'profile_views_event.dart';
import 'profile_views_state.dart';
import '../../../../core/utils/peer_name.dart';

class ProfileViewsBloc extends Bloc<ProfileViewsEvent, ProfileViewsState> {
  final GetProfileViewsUseCase getProfileViewsUseCase;
  final FollowUserUseCase followUserUseCase;
  final UnfollowUserUseCase unfollowUserUseCase;
  final TogglePeerBookmarkUseCase togglePeerBookmarkUseCase;
  final SendConnectionRequestUseCase sendConnectionRequestUseCase;
  StreamSubscription<PeerBusEvent>? _busSubscription;

  ProfileViewsBloc({
    required this.getProfileViewsUseCase,
    required this.followUserUseCase,
    required this.unfollowUserUseCase,
    required this.togglePeerBookmarkUseCase,
    required this.sendConnectionRequestUseCase,
  }) : super(const ProfileViewsState()) {
    on<ProfileViewsFetchRequested>(_onFetchRequested);
    on<ProfileViewsLoadMoreRequested>(_onLoadMoreRequested);
    on<ProfileViewsSearchChanged>(_onSearchChanged);
    on<ProfileViewsToggleFollowRequested>(_onToggleFollowRequested);
    on<ProfileViewsToggleBookmarkRequested>(_onToggleBookmarkRequested);
    on<ProfileViewsSendConnectionRequested>(_onSendConnectionRequested);
    on<ProfileViewsPeerFollowSynced>(_onPeerFollowSynced);
    on<ProfileViewsPeerBookmarkSynced>(_onPeerBookmarkSynced);
    on<ProfileViewsPeerConnectionSynced>(_onPeerConnectionSynced);

    _busSubscription = PeersEventBus.instance.stream.listen((event) {
      if (isClosed) return;
      if (event is PeerFollowToggledEvent) {
        add(ProfileViewsPeerFollowSynced(
          peerId: event.peerId,
          isFollowing: event.isFollowing,
        ));
      } else if (event is PeerBookmarkToggledEvent) {
        add(ProfileViewsPeerBookmarkSynced(
          peerId: event.peerId,
          isBookmarked: event.isBookmarked,
        ));
      } else if (event is PeerConnectionRequestedEvent) {
        add(ProfileViewsPeerConnectionSynced(
          peerId: event.peerId,
          connectionStatus: 'pending_sent',
        ));
      } else if (event is PeerConnectionAcceptedEvent) {
        add(ProfileViewsPeerConnectionSynced(
          peerId: event.peerId,
          connectionStatus: 'connected',
        ));
      } else if (event is PeerConnectionDeclinedEvent) {
        add(ProfileViewsPeerConnectionSynced(
          peerId: event.peerId,
          connectionStatus: 'none',
        ));
      } else if (event is PeerConnectionCancelledEvent) {
        add(ProfileViewsPeerConnectionSynced(
          peerId: event.peerId,
          connectionStatus: 'none',
        ));
      }
    });
  }

  Future<void> _onFetchRequested(
    ProfileViewsFetchRequested event,
    Emitter<ProfileViewsState> emit,
  ) async {
    if (!event.refresh && state.status == ProfileViewsStatus.loading) return;

    emit(state.copyWith(
      status: ProfileViewsStatus.loading,
      searchQuery: event.search ?? state.searchQuery,
      errorMessage: null,
    ));

    try {
      final result = await getProfileViewsUseCase(
        page: 1,
        perPage: 20,
      );

      emit(state.copyWith(
        status: ProfileViewsStatus.success,
        views: result.views
            .where((v) => hasRealPeerName(v.viewer.displayName))
            .toList(),
        totalViews: result.totalViews,
        isLocked: result.isLocked,
        currentPage: result.currentPage,
        hasMore: result.hasMore || result.views.length >= 20,
        errorMessage: null,
      ));
    } catch (e) {
      emit(state.copyWith(
        status: ProfileViewsStatus.failure,
        errorMessage: e.toString().replaceAll('ApiException: ', ''),
      ));
    }
  }

  Future<void> _onLoadMoreRequested(
    ProfileViewsLoadMoreRequested event,
    Emitter<ProfileViewsState> emit,
  ) async {
    if (state.isLoadingMore || !state.hasMore || state.status == ProfileViewsStatus.loading) {
      return;
    }

    emit(state.copyWith(isLoadingMore: true));

    try {
      final nextPage = state.currentPage + 1;
      final result = await getProfileViewsUseCase(
        page: nextPage,
        perPage: 20,
      );

      final existingIds = state.views.map((v) => v.id).toSet();
      final newItems = result.views.where((v) => !existingIds.contains(v.id)).toList();

      emit(state.copyWith(
        isLoadingMore: false,
        views: [
          ...state.views,
          ...newItems.where((v) => hasRealPeerName(v.viewer.displayName)),
        ],
        totalViews: result.totalViews > 0 ? result.totalViews : state.totalViews,
        currentPage: nextPage,
        hasMore: result.hasMore && newItems.isNotEmpty,
      ));
    } catch (_) {
      emit(state.copyWith(isLoadingMore: false, hasMore: false));
    }
  }

  void _onSearchChanged(
    ProfileViewsSearchChanged event,
    Emitter<ProfileViewsState> emit,
  ) {
    emit(state.copyWith(searchQuery: event.query));
  }

  Future<void> _onToggleFollowRequested(
    ProfileViewsToggleFollowRequested event,
    Emitter<ProfileViewsState> emit,
  ) async {
    final nextFollowing = !event.isCurrentlyFollowing;
    if (nextFollowing &&
        !await ActivityLimitsService.instance.allowOrUpgrade('peer.follow')) {
      return;
    }

    // Optimistic local update
    final updated = state.views.map((item) {
      if (item.viewer.id == event.peerId) {
        return item.copyWith(
          viewer: item.viewer.copyWith(isFollowing: nextFollowing),
        );
      }
      return item;
    }).toList();
    emit(state.copyWith(views: updated));

    try {
      if (nextFollowing) {
        await followUserUseCase(event.peerId);
      } else {
        await unfollowUserUseCase(event.peerId);
      }
      PeersEventBus.instance.emit(PeerFollowToggledEvent(
        peerId: event.peerId,
        isFollowing: nextFollowing,
      ));
    } catch (e) {
      // Revert on error
      final reverted = state.views.map((item) {
        if (item.viewer.id == event.peerId) {
          return item.copyWith(
            viewer: item.viewer.copyWith(isFollowing: event.isCurrentlyFollowing),
          );
        }
        return item;
      }).toList();
      emit(state.copyWith(
        views: reverted,
        errorMessage: 'Failed to update follow status',
      ));
    }
  }

  Future<void> _onToggleBookmarkRequested(
    ProfileViewsToggleBookmarkRequested event,
    Emitter<ProfileViewsState> emit,
  ) async {
    final nextBookmarked = !event.isCurrentlyBookmarked;
    if (nextBookmarked &&
        !await ActivityLimitsService.instance.allowOrUpgrade('peer.bookmark')) {
      return;
    }

    // Optimistic local update
    final updated = state.views.map((item) {
      if (item.viewer.id == event.peerId) {
        return item.copyWith(
          viewer: item.viewer.copyWith(isBookmarked: nextBookmarked),
        );
      }
      return item;
    }).toList();
    emit(state.copyWith(views: updated));

    try {
      await togglePeerBookmarkUseCase(
        event.peerId,
        event.isCurrentlyBookmarked,
      );
      PeersEventBus.instance.emit(PeerBookmarkToggledEvent(
        peerId: event.peerId,
        isBookmarked: nextBookmarked,
      ));
    } catch (e) {
      // Revert on error
      final reverted = state.views.map((item) {
        if (item.viewer.id == event.peerId) {
          return item.copyWith(
            viewer: item.viewer.copyWith(isBookmarked: event.isCurrentlyBookmarked),
          );
        }
        return item;
      }).toList();
      emit(state.copyWith(
        views: reverted,
        errorMessage: 'Failed to update bookmark',
      ));
    }
  }

  Future<void> _onSendConnectionRequested(
    ProfileViewsSendConnectionRequested event,
    Emitter<ProfileViewsState> emit,
  ) async {
    if (!await ActivityLimitsService.instance.allowOrUpgrade(
      'connection_request.send',
    )) {
      return;
    }

    // Optimistic local update
    final updated = state.views.map((item) {
      if (item.viewer.id == event.peerId) {
        return item.copyWith(
          viewer: item.viewer.copyWith(connectionStatus: 'pending_sent'),
        );
      }
      return item;
    }).toList();
    emit(state.copyWith(views: updated));

    try {
      await sendConnectionRequestUseCase(event.peerId);
      PeersEventBus.instance.emit(PeerConnectionRequestedEvent(
        peerId: event.peerId,
      ));
    } catch (e) {
      // Revert on error
      final reverted = state.views.map((item) {
        if (item.viewer.id == event.peerId) {
          return item.copyWith(
            viewer: item.viewer.copyWith(connectionStatus: 'none'),
          );
        }
        return item;
      }).toList();
      emit(state.copyWith(
        views: reverted,
        errorMessage: 'Failed to send connection request',
      ));
    }
  }

  void _onPeerFollowSynced(
    ProfileViewsPeerFollowSynced event,
    Emitter<ProfileViewsState> emit,
  ) {
    final updated = state.views.map((item) {
      if (item.viewer.id == event.peerId && item.viewer.isFollowing != event.isFollowing) {
        return item.copyWith(
          viewer: item.viewer.copyWith(isFollowing: event.isFollowing),
        );
      }
      return item;
    }).toList();
    emit(state.copyWith(views: updated));
  }

  void _onPeerBookmarkSynced(
    ProfileViewsPeerBookmarkSynced event,
    Emitter<ProfileViewsState> emit,
  ) {
    final updated = state.views.map((item) {
      if (item.viewer.id == event.peerId && item.viewer.isBookmarked != event.isBookmarked) {
        return item.copyWith(
          viewer: item.viewer.copyWith(isBookmarked: event.isBookmarked),
        );
      }
      return item;
    }).toList();
    emit(state.copyWith(views: updated));
  }

  void _onPeerConnectionSynced(
    ProfileViewsPeerConnectionSynced event,
    Emitter<ProfileViewsState> emit,
  ) {
    final updated = state.views.map((item) {
      if (item.viewer.id == event.peerId && item.viewer.connectionStatus != event.connectionStatus) {
        return item.copyWith(
          viewer: item.viewer.copyWith(connectionStatus: event.connectionStatus),
        );
      }
      return item;
    }).toList();
    emit(state.copyWith(views: updated));
  }

  @override
  Future<void> close() {
    _busSubscription?.cancel();
    return super.close();
  }
}
