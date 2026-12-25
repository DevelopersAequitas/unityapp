import 'dart:async';
import 'dart:math' as math;
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/services/activity_limits_service.dart';
import '../../../../core/events/peers_event_bus.dart';
import '../../domain/entities/peer_entity.dart';
import '../../domain/usecases/follow_user_usecase.dart';
import '../../domain/usecases/get_all_peers_usecase.dart';
import '../../domain/usecases/get_bookmarked_peers_usecase.dart';
import '../../domain/usecases/send_connection_request_usecase.dart';
import '../../domain/usecases/toggle_peer_bookmark_usecase.dart';
import '../../domain/usecases/unfollow_user_usecase.dart';
import 'peers_event.dart';
import 'peers_state.dart';
import '../../../../core/utils/peer_name.dart';

class PeersBloc extends Bloc<PeersEvent, PeersState> {
  final GetAllPeersUseCase getAllPeersUseCase;
  final SendConnectionRequestUseCase sendConnectionRequestUseCase;
  final TogglePeerBookmarkUseCase togglePeerBookmarkUseCase;
  final GetBookmarkedPeersUseCase? getBookmarkedPeersUseCase;
  final FollowUserUseCase? followUserUseCase;
  final UnfollowUserUseCase? unfollowUserUseCase;
  StreamSubscription<PeerBusEvent>? _busSubscription;
  bool _isFetching = false;
  bool _pendingRefetch = false;
  final List<PeerEntity> _unfilteredPeersCache = [];
  int _unfilteredPageLoaded = 0;
  int _unfilteredPageLimit = 20;
  bool _unfilteredHasMore = true;
  bool _searchUsingUnfilteredFallback = false;

  PeersBloc({
    required this.getAllPeersUseCase,
    required this.sendConnectionRequestUseCase,
    required this.togglePeerBookmarkUseCase,
    this.getBookmarkedPeersUseCase,
    this.followUserUseCase,
    this.unfollowUserUseCase,
  }) : super(const PeersState()) {
    on<PeersFetchRequested>(_onFetch);
    on<PeersRefreshRequested>(_onRefresh);
    on<BookmarkedPeersFetchRequested>(_onFetchBookmarkedPeers);
    on<BookmarkedPeersRefreshRequested>(_onRefreshBookmarkedPeers);
    on<BookmarkedPeersLoadMoreRequested>(_onLoadMoreBookmarkedPeers);
    on<PeersLoadMoreRequested>(_onLoadMore);
    on<PeersSearchChanged>(_onSearchChanged);
    on<PeersSortChanged>(_onSortChanged);
    on<PeerConnectRequested>(_onConnect);
    on<PeerBookmarkToggled>(_onBookmark);
    on<PeerFollowToggled>(_onFollowToggle);
    on<PeerStatusUpdated>(_onStatusUpdated);
    on<PeerFollowStatusSynced>((event, emit) {
      final updated = state.allPeers.map((p) {
        return p.id == event.peerId
            ? p.copyWith(isFollowing: event.isFollowing)
            : p;
      }).toList();
      final updatedBookmarks = state.bookmarkedPeersList.map((p) {
        return p.id == event.peerId
            ? p.copyWith(isFollowing: event.isFollowing)
            : p;
      }).toList();
      emit(state.copyWith(allPeers: updated, bookmarkedPeersList: updatedBookmarks));
    });
    on<PeerBookmarkStatusSynced>((event, emit) {
      final updated = state.allPeers.map((p) {
        return p.id == event.peerId
            ? p.copyWith(isBookmarked: event.isBookmarked)
            : p;
      }).toList();
      List<PeerEntity> updatedBookmarks;
      if (!event.isBookmarked) {
        updatedBookmarks = state.bookmarkedPeersList
            .where((p) => p.id != event.peerId)
            .toList();
      } else {
        final existingIndex =
            state.bookmarkedPeersList.indexWhere((p) => p.id == event.peerId);
        if (existingIndex >= 0) {
          updatedBookmarks = state.bookmarkedPeersList.map((p) {
            return p.id == event.peerId ? p.copyWith(isBookmarked: true) : p;
          }).toList();
        } else {
          final peerInAll =
              state.allPeers.where((p) => p.id == event.peerId).firstOrNull;
          if (peerInAll != null) {
            updatedBookmarks = [
              ...state.bookmarkedPeersList,
              peerInAll.copyWith(isBookmarked: true),
            ];
          } else {
            updatedBookmarks = state.bookmarkedPeersList;
          }
        }
      }
      final nextTotal = event.isBookmarked
          ? (state.totalBookmarks > 0 ? state.totalBookmarks + 1 : updatedBookmarks.length)
          : math.max(0, state.totalBookmarks > 0 ? state.totalBookmarks - 1 : updatedBookmarks.length);

      emit(state.copyWith(
        allPeers: updated,
        bookmarkedPeersList: updatedBookmarks,
        totalBookmarks: nextTotal,
      ));
    });
    on<PeerBlockedSynced>((event, emit) {
      final updatedAll = state.allPeers.where((p) => p.id != event.peerId).toList();
      final updatedBookmarks = state.bookmarkedPeersList.where((p) => p.id != event.peerId).toList();
      emit(state.copyWith(allPeers: updatedAll, bookmarkedPeersList: updatedBookmarks));
    });

    _busSubscription = PeersEventBus.instance.stream.listen((event) {
      if (event is PeerConnectionAcceptedEvent) {
        add(PeerStatusUpdated(peerId: event.peerId, status: 'connected'));
      } else if (event is PeerConnectionRequestedEvent) {
        add(PeerStatusUpdated(peerId: event.peerId, status: 'pending'));
      } else if (event is PeerConnectionDeclinedEvent ||
          event is PeerConnectionCancelledEvent) {
        add(
          PeerStatusUpdated(
            peerId: event is PeerConnectionDeclinedEvent
                ? event.peerId
                : (event as PeerConnectionCancelledEvent).peerId,
            status: 'none',
          ),
        );
      } else if (event is PeerFollowToggledEvent) {
        add(
          PeerFollowStatusSynced(
            peerId: event.peerId,
            isFollowing: event.isFollowing,
          ),
        );
      } else if (event is PeerBookmarkToggledEvent) {
        add(
          PeerBookmarkStatusSynced(
            peerId: event.peerId,
            isBookmarked: event.isBookmarked,
          ),
        );
      } else if (event is PeerBlockedEvent) {
        add(PeerBlockedSynced(peerId: event.peerId));
      } else if (event is PeersSyncNeededEvent) {
        add(const PeersRefreshRequested());
      }
    });
  }

  List<PeerEntity> _applySort(List<PeerEntity> list, String sort) {
    final sorted = List<PeerEntity>.from(list);
    switch (sort) {
      case 'Alphabetical (A-Z)':
        sorted.sort(
          (a, b) => a.displayName.toLowerCase().compareTo(
            b.displayName.toLowerCase(),
          ),
        );
        break;
      case 'Alphabetical (Z-A)':
        sorted.sort(
          (a, b) => b.displayName.toLowerCase().compareTo(
            a.displayName.toLowerCase(),
          ),
        );
        break;
      case 'Highest Impact':
        sorted.sort(
          (a, b) =>
              (b.lifeImpactedCount ?? 0).compareTo(a.lifeImpactedCount ?? 0),
        );
        break;
      case 'Most Recent':
      default:
        break;
    }
    return sorted;
  }

  /// Excludes broken/anonymous records while retaining any peer with meaningful profile data.
  bool _isRealPeer(PeerEntity p) =>
      p.id.trim().isNotEmpty && hasRealPeerName(p.displayName);

  void _onStatusUpdated(PeerStatusUpdated event, Emitter<PeersState> emit) {
    final updated = state.allPeers.map((p) {
      return p.id == event.peerId
          ? p.copyWith(connectionStatus: event.status)
          : p;
    }).toList();
    final updatedBookmarks = state.bookmarkedPeersList.map((p) {
      return p.id == event.peerId
          ? p.copyWith(connectionStatus: event.status)
          : p;
    }).toList();
    emit(state.copyWith(
      allPeers: updated,
      bookmarkedPeersList: updatedBookmarks,
    ));
  }

  @override
  Future<void> close() {
    _busSubscription?.cancel();
    return super.close();
  }

  void _mergeUnfilteredPeers(Iterable<PeerEntity> source) {
    final indexById = <String, int>{
      for (int i = 0; i < _unfilteredPeersCache.length; i++)
        _unfilteredPeersCache[i].id: i,
    };
    for (final p in source) {
      if (!_isRealPeer(p)) continue;
      final existingIdx = indexById[p.id];
      if (existingIdx != null) {
        _unfilteredPeersCache[existingIdx] = p;
      } else {
        indexById[p.id] = _unfilteredPeersCache.length;
        _unfilteredPeersCache.add(p);
      }
    }
  }

  int _countNewRawIds(List<PeerEntity> items, Set<String> seenIds) {
    int count = 0;
    for (final p in items) {
      if (p.id.trim().isNotEmpty && seenIds.add(p.id)) {
        count++;
      }
    }
    return count;
  }

  Future<void> _fetchFirstPages(Emitter<PeersState> emit) async {
    if (_isFetching) {
      _pendingRefetch = true;
      return;
    }
    _isFetching = true;
    try {
      while (true) {
        _pendingRefetch = false;
        final activeQuery = state.searchQuery.trim();
        final List<PeerEntity> accumulated = [];
        final seenAccumulatedIds = <String>{};

        void appendValid(Iterable<PeerEntity> source) {
          for (final p in source) {
            if (_isRealPeer(p) && seenAccumulatedIds.add(p.id)) {
              accumulated.add(p);
            }
          }
        }

        int currentPage = 1;
        bool moreAvailable = false;

        if (activeQuery.isEmpty) {
          _searchUsingUnfilteredFallback = false;
          final rawPage1 = await getAllPeersUseCase(
            page: 1,
            limit: 20,
            search: '',
          );
          if (_pendingRefetch || state.searchQuery.trim() != activeQuery) {
            continue;
          }

          final seenRawIds = <String>{};
          _countNewRawIds(rawPage1, seenRawIds);
          appendValid(rawPage1);
          moreAvailable = rawPage1.isNotEmpty;

          // Auto-fill across consecutive pages when Page 1 has too few unconnected peers
          while (moreAvailable &&
              accumulated.where(PeersState.isNotConnected).length < 12 &&
              currentPage < 5) {
            currentPage++;
            final nextRaw = await getAllPeersUseCase(
              page: currentPage,
              limit: 20,
              search: '',
            );
            if (_pendingRefetch || state.searchQuery.trim() != activeQuery) {
              break;
            }
            if (nextRaw.isEmpty || _countNewRawIds(nextRaw, seenRawIds) == 0) {
              moreAvailable = false;
              break;
            }
            appendValid(nextRaw);
          }

          if (_pendingRefetch || state.searchQuery.trim() != activeQuery) {
            continue;
          }

          _mergeUnfilteredPeers(accumulated);
          _unfilteredPageLoaded = currentPage;
          _unfilteredPageLimit = 20;
          _unfilteredHasMore = moreAvailable;
        } else {
          appendValid(_unfilteredPeersCache);
          appendValid(state.allPeers);

          final rawPage1 = await getAllPeersUseCase(
            page: 1,
            limit: 50,
            search: activeQuery,
          );
          if (_pendingRefetch || state.searchQuery.trim() != activeQuery) {
            continue;
          }

          appendValid(rawPage1);
          final lowerQuery = activeQuery.toLowerCase();
          final backendMatchCount = rawPage1
              .where((p) => _isRealPeer(p) && PeersState.matchesQuery(p, lowerQuery))
              .length;
          int matchCount = accumulated
              .where((p) => PeersState.matchesQuery(p, lowerQuery))
              .length;

          if (matchCount < 5) {
            // Backend search often searches member name only; scan unfiltered pages for city/company/category.
            _searchUsingUnfilteredFallback = true;
            final seenScanRawIds = <String>{};
            int scanPage = 0;
            bool scanHasMore = true;

            while (scanPage < 5 && matchCount < 10) {
              scanPage++;
              final nextRaw = await getAllPeersUseCase(
                page: scanPage,
                limit: 100,
                search: '',
              );
              if (_pendingRefetch || state.searchQuery.trim() != activeQuery) {
                break;
              }
              if (nextRaw.isEmpty ||
                  _countNewRawIds(nextRaw, seenScanRawIds) == 0) {
                scanHasMore = false;
                break;
              }
              _mergeUnfilteredPeers(nextRaw);
              appendValid(nextRaw);
              matchCount = accumulated
                  .where((p) => PeersState.matchesQuery(p, lowerQuery))
                  .length;
            }

            if (_pendingRefetch || state.searchQuery.trim() != activeQuery) {
              continue;
            }

            _unfilteredPageLoaded = scanPage;
            _unfilteredPageLimit = 100;
            _unfilteredHasMore = scanHasMore;
            currentPage = scanPage;
            moreAvailable = _unfilteredHasMore;
          } else if (backendMatchCount == 0 && _unfilteredPeersCache.isNotEmpty) {
            // Matches came from previously cached unfiltered directory pages.
            _searchUsingUnfilteredFallback = true;
            currentPage = _unfilteredPageLoaded > 0 ? _unfilteredPageLoaded : 1;
            moreAvailable = _unfilteredHasMore;
          } else {
            _searchUsingUnfilteredFallback = false;
            currentPage = 1;
            moreAvailable = rawPage1.length >= 20;
          }
        }

        if (_pendingRefetch || state.searchQuery.trim() != activeQuery) {
          continue;
        }

        final sortedPeers = _applySort(accumulated, state.selectedSort);
        if (!emit.isDone) {
          emit(
            state.copyWith(
              status: PeersStatus.success,
              allPeers: sortedPeers,
              hasMore: moreAvailable,
              page: currentPage,
              isLoadingMore: false,
              errorMessage: null,
            ),
          );
        }
        if (!_pendingRefetch && state.searchQuery.trim() == activeQuery) {
          break;
        }
      }
    } catch (e) {
      if (!emit.isDone) {
        if (state.allPeers.isEmpty) {
          emit(
            state.copyWith(
              status: PeersStatus.failure,
              isLoadingMore: false,
              errorMessage: e.toString(),
            ),
          );
        } else {
          emit(
            state.copyWith(
              status: PeersStatus.success,
              isLoadingMore: false,
            ),
          );
        }
      }
    } finally {
      _isFetching = false;
    }
  }

  Future<void> _onFetch(
    PeersFetchRequested event,
    Emitter<PeersState> emit,
  ) async {
    // 1. Instant Cache-first load if empty
    if (state.allPeers.isEmpty && state.searchQuery.trim().isEmpty) {
      final cached = await getAllPeersUseCase.getCached();
      if (cached.isNotEmpty && state.searchQuery.trim().isEmpty) {
        final valid = cached.where(_isRealPeer).toList();
        _mergeUnfilteredPeers(valid);
        final sorted = _applySort(valid, state.selectedSort);
        emit(
          state.copyWith(
            status: PeersStatus.success,
            allPeers: sorted,
            page: 1,
            hasMore: true,
          ),
        );
      } else if (state.allPeers.isEmpty) {
        emit(state.copyWith(status: PeersStatus.loading, page: 1));
      }
    } else if (state.allPeers.isEmpty) {
      emit(state.copyWith(status: PeersStatus.loading, page: 1));
    }

    // 2. Background fresh remote fetch with auto-fill pagination
    await _fetchFirstPages(emit);
  }

  Future<void> _onRefresh(
    PeersRefreshRequested event,
    Emitter<PeersState> emit,
  ) async {
    await _fetchFirstPages(emit);
  }

  Future<void> _onLoadMore(
    PeersLoadMoreRequested event,
    Emitter<PeersState> emit,
  ) async {
    if (state.isLoadingMore || !state.hasMore || _isFetching) return;
    _isFetching = true;
    emit(state.copyWith(isLoadingMore: true));

    final activeQuery = state.searchQuery.trim();
    final lowerQuery = activeQuery.toLowerCase();
    final useUnfilteredFallback =
        activeQuery.isNotEmpty && _searchUsingUnfilteredFallback;
    final fetchSearch = useUnfilteredFallback ? '' : activeQuery;
    final fetchLimit = useUnfilteredFallback ? _unfilteredPageLimit : 20;

    final existingIds = state.allPeers.map((p) => p.id).toSet();
    final seenRawIds = <String>{...existingIds};
    final List<PeerEntity> newlyAddedAll = [];
    int visibleAddedCount = 0;
    int currentPage = state.page;
    int lastSuccessfulPage = state.page;
    bool moreAvailable = true;

    try {
      for (int step = 0; step < 4; step++) {
        currentPage++;
        final newPeers = await getAllPeersUseCase(
          page: currentPage,
          limit: fetchLimit,
          search: fetchSearch,
        );
        if (_pendingRefetch || state.searchQuery.trim() != activeQuery) {
          _pendingRefetch = true;
          break;
        }
        lastSuccessfulPage = currentPage;

        if (newPeers.isEmpty || _countNewRawIds(newPeers, seenRawIds) == 0) {
          moreAvailable = false;
          break;
        }

        if (fetchSearch.isEmpty) {
          _mergeUnfilteredPeers(newPeers);
        }

        final validNewPeers = newPeers.where(_isRealPeer).toList();
        for (final p in validNewPeers) {
          if (existingIds.add(p.id)) {
            newlyAddedAll.add(p);
            final isVisible = lowerQuery.isEmpty
                ? PeersState.isNotConnected(p)
                : PeersState.matchesQuery(p, lowerQuery);
            if (isVisible) {
              visibleAddedCount++;
            }
          }
        }

        if (visibleAddedCount >= 6) {
          break;
        }
      }

      if (fetchSearch.isEmpty && !_pendingRefetch) {
        _unfilteredPageLoaded = lastSuccessfulPage;
        _unfilteredPageLimit = fetchLimit;
        _unfilteredHasMore = moreAvailable;
      }

      if (!emit.isDone) {
        if (_pendingRefetch || state.searchQuery.trim() != activeQuery) {
          emit(state.copyWith(isLoadingMore: false));
        } else {
          final combined = [...state.allPeers, ...newlyAddedAll];
          emit(
            state.copyWith(
              allPeers: _applySort(combined, state.selectedSort),
              page: lastSuccessfulPage,
              hasMore: moreAvailable,
              isLoadingMore: false,
            ),
          );
        }
      }
    } catch (_) {
      final combined = [...state.allPeers, ...newlyAddedAll];
      if (!emit.isDone) {
        emit(
          state.copyWith(
            allPeers: newlyAddedAll.isNotEmpty
                ? _applySort(combined, state.selectedSort)
                : state.allPeers,
            page: lastSuccessfulPage,
            isLoadingMore: false,
          ),
        );
      }
    } finally {
      _isFetching = false;
      if (_pendingRefetch && !isClosed) {
        add(const PeersFetchRequested());
      }
    }
  }

  Future<void> _onSearchChanged(
    PeersSearchChanged event,
    Emitter<PeersState> emit,
  ) async {
    emit(
      state.copyWith(
        searchQuery: event.query,
        status: PeersStatus.loading,
        page: 1,
      ),
    );
    await _fetchFirstPages(emit);
  }

  Future<void> _onSortChanged(
    PeersSortChanged event,
    Emitter<PeersState> emit,
  ) async {
    final sortedPeers = _applySort(state.allPeers, event.sort);
    emit(state.copyWith(selectedSort: event.sort, allPeers: sortedPeers));
  }

  Future<void> _onConnect(
    PeerConnectRequested event,
    Emitter<PeersState> emit,
  ) async {
    if (!await ActivityLimitsService.instance.allowOrUpgrade(
      'connection_request.send',
    )) {
      return;
    }
    add(PeerStatusUpdated(peerId: event.peerId, status: 'pending'));
    PeersEventBus.instance.emit(
      PeerConnectionRequestedEvent(peerId: event.peerId),
    );
    try {
      await sendConnectionRequestUseCase(event.peerId);
    } catch (_) {
      // Every screen that shows this Peer puts the button back.
      PeersEventBus.instance.emit(
        PeerConnectionCancelledEvent(peerId: event.peerId),
      );
    }
  }

  Future<void> _onFollowToggle(
    PeerFollowToggled event,
    Emitter<PeersState> emit,
  ) async {
    final nextFollowing = !event.isCurrentlyFollowing;
    if (nextFollowing &&
        !await ActivityLimitsService.instance.allowOrUpgrade('peer.follow')) {
      return;
    }
    final updated = state.allPeers.map((p) {
      if (p.id == event.peerId) {
        return p.copyWith(isFollowing: nextFollowing);
      }
      return p;
    }).toList();
    final updatedBookmarks = state.bookmarkedPeersList.map((p) {
      if (p.id == event.peerId) {
        return p.copyWith(isFollowing: nextFollowing);
      }
      return p;
    }).toList();
    emit(state.copyWith(
      allPeers: updated,
      bookmarkedPeersList: updatedBookmarks,
    ));
    PeersEventBus.instance.emit(
      PeerFollowToggledEvent(peerId: event.peerId, isFollowing: nextFollowing),
    );

    try {
      if (event.isCurrentlyFollowing) {
        await unfollowUserUseCase?.call(event.peerId);
      } else {
        await followUserUseCase?.call(event.peerId);
      }
    } catch (_) {
      final reverted = state.allPeers.map((p) {
        if (p.id == event.peerId) {
          return p.copyWith(isFollowing: event.isCurrentlyFollowing);
        }
        return p;
      }).toList();
      final revertedBookmarks = state.bookmarkedPeersList.map((p) {
        if (p.id == event.peerId) {
          return p.copyWith(isFollowing: event.isCurrentlyFollowing);
        }
        return p;
      }).toList();
      emit(state.copyWith(
        allPeers: reverted,
        bookmarkedPeersList: revertedBookmarks,
      ));
      PeersEventBus.instance.emit(
        PeerFollowToggledEvent(
          peerId: event.peerId,
          isFollowing: event.isCurrentlyFollowing,
        ),
      );
    }
  }

  Future<void> _onFetchBookmarkedPeers(
    BookmarkedPeersFetchRequested event,
    Emitter<PeersState> emit,
  ) async {
    if (getBookmarkedPeersUseCase == null) return;

    // Instant cache-first load if empty
    if (state.bookmarkedPeersList.isEmpty) {
      final cached = await getBookmarkedPeersUseCase!.getCached();
      if (cached.isNotEmpty) {
        emit(state.copyWith(
          bookmarkedPeersList: cached,
          totalBookmarks: cached.length,
          isLoadingBookmarks: false,
          bookmarksPage: 1,
        ));
      } else {
        emit(state.copyWith(isLoadingBookmarks: true, bookmarksPage: 1));
      }
    }

    try {
      final result = await getBookmarkedPeersUseCase!(page: 1, limit: 15);
      final hasMore = result.currentPage < result.lastPage || result.peers.length >= 15;
      emit(state.copyWith(
        bookmarkedPeersList: result.peers
            .where((p) => hasRealPeerName(p.displayName))
            .toList(),
        totalBookmarks: result.total,
        isLoadingBookmarks: false,
        bookmarksPage: 1,
        hasMoreBookmarks: hasMore,
        errorMessage: null,
      ));
      PeersEventBus.instance.emit(
        PeerBookmarkCountSyncedEvent(totalCount: result.total),
      );
    } catch (e) {
      if (state.bookmarkedPeersList.isEmpty) {
        emit(state.copyWith(
          isLoadingBookmarks: false,
          errorMessage: e.toString(),
        ));
      } else {
        emit(state.copyWith(isLoadingBookmarks: false));
      }
    }
  }

  Future<void> _onRefreshBookmarkedPeers(
    BookmarkedPeersRefreshRequested event,
    Emitter<PeersState> emit,
  ) async {
    if (getBookmarkedPeersUseCase == null) return;
    try {
      final result = await getBookmarkedPeersUseCase!(page: 1, limit: 15);
      final hasMore = result.currentPage < result.lastPage || result.peers.length >= 15;
      emit(state.copyWith(
        bookmarkedPeersList: result.peers
            .where((p) => hasRealPeerName(p.displayName))
            .toList(),
        totalBookmarks: result.total,
        isLoadingBookmarks: false,
        bookmarksPage: 1,
        hasMoreBookmarks: hasMore,
      ));
      PeersEventBus.instance.emit(
        PeerBookmarkCountSyncedEvent(totalCount: result.total),
      );
    } catch (_) {}
  }

  Future<void> _onLoadMoreBookmarkedPeers(
    BookmarkedPeersLoadMoreRequested event,
    Emitter<PeersState> emit,
  ) async {
    if (getBookmarkedPeersUseCase == null) return;
    if (state.isLoadingBookmarks || state.isLoadingMoreBookmarks || !state.hasMoreBookmarks) {
      return;
    }
    emit(state.copyWith(isLoadingMoreBookmarks: true));
    try {
      final nextPage = state.bookmarksPage + 1;
      final result = await getBookmarkedPeersUseCase!(page: nextPage, limit: 15);
      if (result.peers.isEmpty) {
        emit(state.copyWith(hasMoreBookmarks: false, isLoadingMoreBookmarks: false));
        return;
      }
      final existingIds = state.bookmarkedPeersList.map((p) => p.id).toSet();
      final uniqueNewPeers = result.peers.where((p) => !existingIds.contains(p.id)).toList();
      final combined = [...state.bookmarkedPeersList, ...uniqueNewPeers];
      final hasMore = result.currentPage < result.lastPage && uniqueNewPeers.isNotEmpty;
      final total = result.total > combined.length ? result.total : combined.length;
      emit(
        state.copyWith(
          bookmarkedPeersList: combined,
          totalBookmarks: total,
          bookmarksPage: nextPage,
          hasMoreBookmarks: hasMore,
          isLoadingMoreBookmarks: false,
        ),
      );
      PeersEventBus.instance.emit(
        PeerBookmarkCountSyncedEvent(totalCount: total),
      );
    } catch (_) {
      emit(state.copyWith(isLoadingMoreBookmarks: false));
    }
  }

  Future<void> _onBookmark(
    PeerBookmarkToggled event,
    Emitter<PeersState> emit,
  ) async {
    final nextBookmark = !event.isCurrentlyBookmarked;
    if (nextBookmark &&
        !await ActivityLimitsService.instance.allowOrUpgrade('peer.bookmark')) {
      return;
    }
    final updated = state.allPeers.map((p) {
      if (p.id == event.peerId) {
        return p.copyWith(isBookmarked: nextBookmark);
      }
      return p;
    }).toList();

    List<PeerEntity> updatedBookmarks;
    if (!nextBookmark) {
      updatedBookmarks = state.bookmarkedPeersList
          .where((p) => p.id != event.peerId)
          .toList();
    } else {
      final exists = state.bookmarkedPeersList.any((p) => p.id == event.peerId);
      if (exists) {
        updatedBookmarks = state.bookmarkedPeersList
            .map((p) => p.id == event.peerId ? p.copyWith(isBookmarked: true) : p)
            .toList();
      } else {
        final peerInAll =
            state.allPeers.where((p) => p.id == event.peerId).firstOrNull;
        if (peerInAll != null) {
          updatedBookmarks = [
            ...state.bookmarkedPeersList,
            peerInAll.copyWith(isBookmarked: true),
          ];
        } else {
          updatedBookmarks = state.bookmarkedPeersList;
        }
      }
    }

    final nextTotal = nextBookmark
        ? (state.totalBookmarks > 0 ? state.totalBookmarks + 1 : updatedBookmarks.length)
        : math.max(0, state.totalBookmarks > 0 ? state.totalBookmarks - 1 : updatedBookmarks.length);

    emit(state.copyWith(
      allPeers: updated,
      bookmarkedPeersList: updatedBookmarks,
      totalBookmarks: nextTotal,
    ));

    PeersEventBus.instance.emit(
      PeerBookmarkToggledEvent(
        peerId: event.peerId,
        isBookmarked: nextBookmark,
      ),
    );
    PeersEventBus.instance.emit(
      PeerBookmarkCountSyncedEvent(totalCount: nextTotal),
    );

    try {
      await togglePeerBookmarkUseCase(
        event.peerId,
        event.isCurrentlyBookmarked,
      );
    } catch (_) {
      PeersEventBus.instance.emit(
        PeerBookmarkToggledEvent(
          peerId: event.peerId,
          isBookmarked: event.isCurrentlyBookmarked,
        ),
      );
    }
  }
}

