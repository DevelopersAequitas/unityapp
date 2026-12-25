import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/services/activity_limits_service.dart';
import '../../../../core/events/peers_event_bus.dart';
import '../../domain/entities/intro_video_entity.dart';
import '../../domain/repositories/shorts_repository.dart';
import '../../domain/usecases/get_intro_videos_usecase.dart';
import 'shorts_event.dart';
import 'shorts_state.dart';

class ShortsBloc extends Bloc<ShortsEvent, ShortsState> {
  final GetIntroVideosUseCase getIntroVideosUseCase;
  final ShortsRepository repository;

  Timer? _bgSyncTimer;

  ShortsBloc({required this.getIntroVideosUseCase, required this.repository})
    : super(const ShortsState()) {
    on<FetchIntroVideosEvent>(_onFetchIntroVideos);
    on<ShortsPageChangedEvent>(_onPageChanged);
    on<ToggleShortLikeEvent>(_onToggleLike);
    on<ToggleShortBookmarkEvent>(_onToggleBookmark);
    on<ToggleShortFollowEvent>(_onToggleFollow);
    on<_ShortsBackgroundSyncEvent>(_onBackgroundSync);

    // Periodic background sync every 90 seconds to pick up new videos
    _bgSyncTimer = Timer.periodic(const Duration(seconds: 90), (_) {
      if (!isClosed) {
        add(const _ShortsBackgroundSyncEvent());
      }
    });
  }

  @override
  Future<void> close() {
    _bgSyncTimer?.cancel();
    return super.close();
  }

  DateTime? _parseDateTime(String? dateStr) {
    if (dateStr == null || dateStr.trim().isEmpty) return null;
    final trimmed = dateStr.trim();
    final dt = DateTime.tryParse(trimmed);
    if (dt != null) return dt;
    final epoch = int.tryParse(trimmed);
    if (epoch != null) {
      if (trimmed.length > 10) {
        return DateTime.fromMillisecondsSinceEpoch(epoch);
      } else {
        return DateTime.fromMillisecondsSinceEpoch(epoch * 1000);
      }
    }
    return null;
  }

  int _compareVideosByDate(IntroVideoEntity a, IntroVideoEntity b) {
    final aDate = _parseDateTime(a.createdAt) ?? _parseDateTime(a.updatedAt);
    final bDate = _parseDateTime(b.createdAt) ?? _parseDateTime(b.updatedAt);

    if (aDate != null && bDate != null) {
      final comp = bDate.compareTo(aDate); // latest first
      if (comp != 0) return comp;
    } else if (aDate != null) {
      return -1;
    } else if (bDate != null) {
      return 1;
    }

    // Secondary fallback: compare numeric ID descending (higher ID is newer)
    final aDigits = a.id.replaceAll(RegExp(r'\D'), '');
    final bDigits = b.id.replaceAll(RegExp(r'\D'), '');
    final aId = aDigits.isNotEmpty ? int.tryParse(aDigits) : null;
    final bId = bDigits.isNotEmpty ? int.tryParse(bDigits) : null;
    if (aId != null && bId != null && aId != bId) {
      return bId.compareTo(aId);
    }

    return 0;
  }

  Future<void> _onFetchIntroVideos(
    FetchIntroVideosEvent event,
    Emitter<ShortsState> emit,
  ) async {
    // 1. Stale-while-revalidate: load cached videos immediately on initial launch
    if (state.status == ShortsStatus.initial && state.videos.isEmpty) {
      final cached = await getIntroVideosUseCase.getCached();
      if (cached.isNotEmpty) {
        final sortedCached = [...cached]..sort(_compareVideosByDate);
        emit(
          state.copyWith(
            status: ShortsStatus.loaded,
            videos: sortedCached,
            currentPage: 2,
            hasReachedMax: false,
          ),
        );
      } else {
        emit(state.copyWith(status: ShortsStatus.loading));
      }
    } else if (event.isRefresh) {
      if (state.videos.isEmpty) {
        emit(state.copyWith(status: ShortsStatus.loading, currentPage: 1));
      }
    }

    try {
      final page = event.isRefresh ? 1 : state.currentPage;
      final result = await getIntroVideosUseCase(page: page, perPage: 10);
      final newVideos = result.videos;

      final merged = event.isRefresh
          ? newVideos
          : _mergeVideos(state.videos, newVideos);
      final updatedList = [...merged]..sort(_compareVideosByDate);

      // hasReachedMax: if we got fewer than per_page OR total is known and list covers it
      final total = result.total;
      final hasReachedMax = total != null
          ? updatedList.length >= total
          : newVideos.length < 10;

      emit(
        state.copyWith(
          status: ShortsStatus.loaded,
          videos: updatedList,
          hasReachedMax: hasReachedMax,
          currentPage: event.isRefresh ? 2 : page + 1,
          errorMessage: null,
        ),
      );
      if (event.completer != null && !event.completer!.isCompleted) {
        event.completer!.complete();
      }
    } catch (e) {
      if (event.completer != null && !event.completer!.isCompleted) {
        event.completer!.completeError(e);
      }
      if (state.videos.isEmpty) {
        emit(
          state.copyWith(
            status: ShortsStatus.error,
            errorMessage: e.toString(),
          ),
        );
      }
    }
  }

  /// Merges newly fetched page into the existing list, deduplicating by id.
  List<IntroVideoEntity> _mergeVideos(
    List<IntroVideoEntity> existing,
    List<IntroVideoEntity> incoming,
  ) {
    final ids = existing.map((v) => v.id).toSet();
    final fresh = incoming.where((v) => !ids.contains(v.id)).toList();
    return [...existing, ...fresh];
  }

  /// Background sync: silently refresh page 1 and prepend any new videos.
  Future<void> _onBackgroundSync(
    _ShortsBackgroundSyncEvent event,
    Emitter<ShortsState> emit,
  ) async {
    if (state.status != ShortsStatus.loaded) return;
    try {
      final result = await getIntroVideosUseCase(page: 1, perPage: 10);
      final incoming = result.videos;
      if (incoming.isEmpty) return;

      final existingIds = state.videos.map((v) => v.id).toSet();
      final brandNew = incoming
          .where((v) => !existingIds.contains(v.id))
          .toList();

      if (brandNew.isNotEmpty) {
        // Prepend new videos to the front and ensure latest on top
        final merged = [...brandNew, ...state.videos]
          ..sort(_compareVideosByDate);
        emit(state.copyWith(videos: merged));
      }
    } catch (_) {
      // Silently ignore background sync errors
    }
  }

  void _onPageChanged(ShortsPageChangedEvent event, Emitter<ShortsState> emit) {
    emit(state.copyWith(currentIndex: event.index));
    if (event.index >= state.videos.length - 2 && !state.hasReachedMax) {
      add(const FetchIntroVideosEvent());
    }
  }

  Future<void> _onToggleLike(
    ToggleShortLikeEvent event,
    Emitter<ShortsState> emit,
  ) async {
    final index = state.videos.indexWhere(
      (v) => v.id == event.videoId || v.introVideoId == event.videoId,
    );
    if (index == -1) return;

    final current = state.videos[index];
    final newStatus = !current.isLiked;
    final newCount = newStatus
        ? current.likesCount + 1
        : (current.likesCount > 0 ? current.likesCount - 1 : 0);

    final updated = List.of(state.videos);
    updated[index] = current.copyWith(isLiked: newStatus, likesCount: newCount);
    emit(state.copyWith(videos: updated));

    try {
      final targetId = current.introVideoId ?? current.id;
      await repository.toggleLike(targetId, current.isLiked);
    } catch (_) {
      updated[index] = current;
      emit(state.copyWith(videos: updated));
    }
  }

  Future<void> _onToggleBookmark(
    ToggleShortBookmarkEvent event,
    Emitter<ShortsState> emit,
  ) async {
    final index = state.videos.indexWhere(
      (v) => v.userId == event.memberId || v.id == event.memberId,
    );
    if (index == -1) return;

    final current = state.videos[index];
    final newStatus = !current.isBookmarked;
    if (newStatus &&
        !await ActivityLimitsService.instance.allowOrUpgrade('peer.bookmark')) {
      return;
    }

    final updated = List.of(state.videos);
    updated[index] = current.copyWith(isBookmarked: newStatus);
    emit(state.copyWith(videos: updated));
    PeersEventBus.instance.emit(
      PeerBookmarkToggledEvent(peerId: event.memberId, isBookmarked: newStatus),
    );

    try {
      await repository.toggleBookmark(event.memberId, current.isBookmarked);
    } catch (_) {
      updated[index] = current;
      emit(state.copyWith(videos: updated));
      PeersEventBus.instance.emit(
        PeerBookmarkToggledEvent(
          peerId: event.memberId,
          isBookmarked: current.isBookmarked,
        ),
      );
    }
  }

  Future<void> _onToggleFollow(
    ToggleShortFollowEvent event,
    Emitter<ShortsState> emit,
  ) async {
    final index = state.videos.indexWhere(
      (v) => v.userId == event.memberId || v.id == event.memberId,
    );
    if (index == -1) return;

    final current = state.videos[index];
    final newStatus = !current.isFollowing;
    if (newStatus &&
        !await ActivityLimitsService.instance.allowOrUpgrade('peer.follow')) {
      return;
    }

    final updated = List.of(state.videos);
    updated[index] = current.copyWith(isFollowing: newStatus);
    emit(state.copyWith(videos: updated));

    try {
      await repository.toggleFollow(event.memberId, current.isFollowing);
    } catch (_) {
      updated[index] = current;
      emit(state.copyWith(videos: updated));
    }
  }
}

/// Internal event for background sync — not user-initiated.
class _ShortsBackgroundSyncEvent extends ShortsEvent {
  const _ShortsBackgroundSyncEvent();
}
