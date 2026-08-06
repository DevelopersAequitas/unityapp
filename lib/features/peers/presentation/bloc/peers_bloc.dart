import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:unity/features/peers/domain/repositories/peers_repository.dart';
import 'package:unity/features/peers/presentation/bloc/peers_event.dart';
import 'package:unity/features/peers/presentation/bloc/peers_state.dart';
import 'package:unity/models/connection_model.dart';
import 'package:unity/models/member_model.dart';

import 'package:unity/features/peers/domain/usecases/get_current_user_id_usecase.dart';
import 'package:unity/features/peers/domain/usecases/get_following_user_ids_usecase.dart';
import 'package:unity/features/profile/domain/usecases/follow_user_usecase.dart';
import 'package:unity/features/profile/domain/usecases/unfollow_user_usecase.dart';
import 'package:unity/services/event_bus_service.dart';
import 'dart:async';

class PeersBloc extends Bloc<PeersEvent, PeersState> {
  final PeersRepository repository;
  final GetCurrentUserIdUseCase getCurrentUserIdUseCase;
  final GetFollowingUserIdsUseCase getFollowingUserIdsUseCase;
  final FollowUserUseCase followUserUseCase;
  final UnfollowUserUseCase unfollowUserUseCase;
  StreamSubscription? _eventSubscription;

  PeersBloc({
    required this.repository,
    required this.getCurrentUserIdUseCase,
    required this.getFollowingUserIdsUseCase,
    required this.followUserUseCase,
    required this.unfollowUserUseCase,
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
    on<UnfollowPeerEvent>(_onUnfollowPeer);
    on<DismissMatchEvent>(_onDismissMatch);

    _eventSubscription = EventBusService.instance.eventStream.listen((event) {
      if (event.type == AppEventType.newConnectionRequest ||
          event.type == AppEventType.refreshAll) {
        add(const LoadPeersData(forceRefresh: true));
      }
    });
  }

  Future<List<MemberListItem>> _loadLocallyBookmarkedPeers() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final bookmarksJsonList =
          prefs.getStringList('locally_bookmarked_peers_data') ?? [];
      final List<MemberListItem> list = [];
      for (final jsonStr in bookmarksJsonList) {
        try {
          final map = jsonDecode(jsonStr);
          if (map is Map<String, dynamic>) {
            map['is_bookmark'] = true;
            list.add(MemberListItem.fromJson(map));
          }
        } catch (_) {}
      }
      return list;
    } catch (_) {
      return [];
    }
  }

  Future<void> _saveLocallyBookmarkedPeers(List<MemberListItem> peers) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final List<String> jsonList = [];
      final Set<String> seenIds = {};
      for (final peer in peers) {
        if (peer.isBookmark && !seenIds.contains(peer.id)) {
          seenIds.add(peer.id);
          jsonList.add(jsonEncode(peer.toJson()));
        }
      }
      await prefs.setStringList('locally_bookmarked_peers_data', jsonList);
    } catch (_) {}
  }

  Future<void> _onSyncPeerStatusLocally(
    SyncPeerStatusLocally event,
    Emitter<PeersState> emit,
  ) async {
    if (state is! PeersLoaded) return;
    final currentState = state as PeersLoaded;

    List<SentRequestModel> updatedSentRequests = List.from(
      currentState.sentRequests,
    );

    if (event.status == 'pending') {
      final exists = updatedSentRequests.any(
        (r) => r.memberId == event.memberId,
      );
      if (!exists) {
        updatedSentRequests.add(
          SentRequestModel(
            id: 'temp_${DateTime.now().millisecondsSinceEpoch}',
            name: '',
            avatar: '',
            status: 'Pending',
            timestamp: DateTime.now(),
            memberId: event.memberId,
          ),
        );
      }
    }

    Set<String> updatedFollowedUserIds = Set.from(currentState.followedUserIds);

    if (event.isFollowing != null) {
      if (event.isFollowing == true) {
        updatedFollowedUserIds.add(event.memberId);
        try {
          final prefs = await SharedPreferences.getInstance();
          final followedList =
              prefs.getStringList('locally_followed_ids') ?? [];
          if (!followedList.contains(event.memberId)) {
            followedList.add(event.memberId);
            await prefs.setStringList('locally_followed_ids', followedList);
          }
          final unfollowedList =
              prefs.getStringList('locally_unfollowed_ids') ?? [];
          if (unfollowedList.contains(event.memberId)) {
            unfollowedList.remove(event.memberId);
            await prefs.setStringList('locally_unfollowed_ids', unfollowedList);
          }
        } catch (_) {}
      } else {
        updatedFollowedUserIds.remove(event.memberId);
        try {
          final prefs = await SharedPreferences.getInstance();
          final followedList =
              prefs.getStringList('locally_followed_ids') ?? [];
          if (followedList.contains(event.memberId)) {
            followedList.remove(event.memberId);
            await prefs.setStringList('locally_followed_ids', followedList);
          }
          final unfollowedList =
              prefs.getStringList('locally_unfollowed_ids') ?? [];
          if (!unfollowedList.contains(event.memberId)) {
            unfollowedList.add(event.memberId);
            await prefs.setStringList('locally_unfollowed_ids', unfollowedList);
          }
        } catch (_) {}
      }
    }

    List<MemberListItem> updatedBookmarkedPeers = List.from(
      currentState.bookmarkedPeers,
    );

    if (event.isBookmarked != null) {
      final bookmarks = await _loadLocallyBookmarkedPeers();
      final exists = bookmarks.any((m) => m.id == event.memberId);

      if (event.isBookmarked == true) {
        if (!exists) {
          MemberListItem? targetMember = event.member;
          if (targetMember == null) {
            for (final list in [
              currentState.discoverMembers,
              currentState.searchResults,
              currentState.matches,
            ]) {
              final found = list.where((m) => m.id == event.memberId);
              if (found.isNotEmpty) {
                targetMember = found.first;
                break;
              }
            }
          }
          if (targetMember == null) {
            final connFound = currentState.connections.where(
              (c) => c.id == event.memberId,
            );
            if (connFound.isNotEmpty) {
              final c = connFound.first;
              targetMember = MemberListItem(
                id: c.id,
                displayName: c.name,
                companyName: c.company,
                city: null,
                profilePhotoUrl: c.avatar,
                designation: c.position,
                isBookmark: true,
              );
            }
          }
          targetMember ??= MemberListItem(
            id: event.memberId,
            displayName: 'Bookmarked User',
            isBookmark: true,
          );

          final updatedTarget = MemberListItem(
            id: targetMember.id,
            displayName: targetMember.displayName,
            companyName: targetMember.companyName,
            city: targetMember.city,
            profilePhotoUrl: targetMember.profilePhotoUrl,
            medalRank: targetMember.medalRank,
            profileMatch: targetMember.profileMatch,
            designation: targetMember.designation,
            category: targetMember.category,
            lifeImpactedCount: targetMember.lifeImpactedCount,
            isBookmark: true,
          );
          bookmarks.add(updatedTarget);
          await _saveLocallyBookmarkedPeers(bookmarks);
        }
      } else {
        bookmarks.removeWhere((m) => m.id == event.memberId);
        await _saveLocallyBookmarkedPeers(bookmarks);
      }
      updatedBookmarkedPeers = bookmarks;
    }

    final bookmarkedIds = updatedBookmarkedPeers.map((m) => m.id).toSet();

    List<MemberListItem> updatedDiscoverMembers = currentState.discoverMembers
        .map((m) {
          final isBook = bookmarkedIds.contains(m.id);
          if (m.isBookmark != isBook) {
            return MemberListItem(
              id: m.id,
              displayName: m.displayName,
              companyName: m.companyName,
              city: m.city,
              profilePhotoUrl: m.profilePhotoUrl,
              medalRank: m.medalRank,
              profileMatch: m.profileMatch,
              designation: m.designation,
              category: m.category,
              lifeImpactedCount: m.lifeImpactedCount,
              isBookmark: isBook,
            );
          }
          return m;
        })
        .toList();

    List<MemberListItem> updatedSearchResults = currentState.searchResults.map((
      m,
    ) {
      final isBook = bookmarkedIds.contains(m.id);
      if (m.isBookmark != isBook) {
        return MemberListItem(
          id: m.id,
          displayName: m.displayName,
          companyName: m.companyName,
          city: m.city,
          profilePhotoUrl: m.profilePhotoUrl,
          medalRank: m.medalRank,
          profileMatch: m.profileMatch,
          designation: m.designation,
          category: m.category,
          lifeImpactedCount: m.lifeImpactedCount,
          isBookmark: isBook,
        );
      }
      return m;
    }).toList();

    List<MemberListItem> updatedMatches = currentState.matches.map((m) {
      final isBook = bookmarkedIds.contains(m.id);
      if (m.isBookmark != isBook) {
        return MemberListItem(
          id: m.id,
          displayName: m.displayName,
          companyName: m.companyName,
          city: m.city,
          profilePhotoUrl: m.profilePhotoUrl,
          medalRank: m.medalRank,
          profileMatch: m.profileMatch,
          designation: m.designation,
          category: m.category,
          lifeImpactedCount: m.lifeImpactedCount,
          isBookmark: isBook,
        );
      }
      return m;
    }).toList();

    emit(
      currentState.copyWith(
        sentRequests: updatedSentRequests,
        followedUserIds: updatedFollowedUserIds,
        discoverMembers: updatedDiscoverMembers,
        searchResults: updatedSearchResults,
        matches: updatedMatches,
        bookmarkedPeers: updatedBookmarkedPeers,
      ),
    );
  }

  void _onDismissMatch(DismissMatchEvent event, Emitter<PeersState> emit) {
    // We don't remove from matches list here to avoid UI jumping in Swiper.
    // The card is already swiped away visually.
    // On next full reload/pagination, it will be filtered out.
  }

  Future<void> _onLoadPeersData(
    LoadPeersData event,
    Emitter<PeersState> emit,
  ) async {
    debugPrint(
      'DEBUG: Loading Peers Data (forceRefresh: ${event.forceRefresh})',
    );
    if (!event.forceRefresh && state is PeersLoaded) return;

    // 1. Initial Load from Cache
    if (!event.forceRefresh && state is PeersInitial) {
      try {
        final cachedMembers = await repository.getCachedDiscoverPeers();
        if (cachedMembers.isNotEmpty) {
          final Set<String> seenCacheIds = {};
          final List<MemberListItem> initialList = [];
          for (final m in cachedMembers) {
            if (m.id.isNotEmpty && seenCacheIds.add(m.id)) {
              initialList.add(m);
            }
          }
          debugPrint(
            '\x1B[33m[DEBUG] PeersBloc: Initial load from cache yielded ${initialList.length} unique items\x1B[0m',
          );
          final currentUserId = await getCurrentUserIdUseCase();
          final bookmarkedPeers = await _loadLocallyBookmarkedPeers();
          final bookmarkedIds = bookmarkedPeers.map((m) => m.id).toSet();

          var filteredInitialList = initialList.map((m) {
            return MemberListItem(
              id: m.id,
              displayName: m.displayName,
              companyName: m.companyName,
              city: m.city,
              profilePhotoUrl: m.profilePhotoUrl,
              medalRank: m.medalRank,
              profileMatch: m.profileMatch,
              designation: m.designation,
              category: m.category,
              lifeImpactedCount: m.lifeImpactedCount,
              isBookmark: bookmarkedIds.contains(m.id),
            );
          }).toList();

          if (currentUserId != null) {
            filteredInitialList = filteredInitialList
                .where((m) => m.id != currentUserId)
                .toList();
          }
          final Set<String> seenMatchIds = {};
          final matches = filteredInitialList.where((m) {
            return (m.profileMatch == null || m.profileMatch!.percentage >= 10) &&
                seenMatchIds.add(m.id);
          }).toList();

          emit(
            PeersLoaded(
              discoverMembers: filteredInitialList,
              connections: const [],
              incomingRequests: const [],
              sentRequests: const [],
              blockedUserIds: const {},
              matches: matches,
              currentUserId: currentUserId,
              bookmarkedPeers: bookmarkedPeers,
              hasMoreDiscover: cachedMembers.isNotEmpty,
              isLoadingMore: false,
              discoverPage: (cachedMembers.length / 20).ceil().clamp(1, 9999),
            ),
          );
        }
      } catch (_) {}
    }

    if ((event.forceRefresh && state is! PeersLoaded) ||
        state is PeersInitial) {
      emit(PeersLoading());
    }

    try {
      final results = await Future.wait([
        repository.getDiscoverPeers(page: 1, limit: 20),
        repository.getMyConnections(),
        repository.getIncomingRequests(),
        repository.getSentRequests(),
        repository.getBlockedUserIds(),
        getFollowingUserIdsUseCase(),
        repository.getNearbyPeersCount(),
      ]);

      final currentUserId = await getCurrentUserIdUseCase();

      final rawDiscover = (results[0] as List).cast<MemberListItem>();
      final Set<String> discoverIds = {};
      List<MemberListItem> discoverMembers = [];
      for (final m in rawDiscover) {
        if (m.id.isNotEmpty && discoverIds.add(m.id)) {
          discoverMembers.add(m);
        }
      }

      int newDiscoverPage = 1;

      // If we are not force refreshing and already had cached members, merge the fresh page 1 with the rest of the cache
      if (!event.forceRefresh && state is PeersLoaded) {
        final oldMembers = (state as PeersLoaded).discoverMembers;
        if (oldMembers.length > discoverMembers.length) {
          final remainingOld = oldMembers
              .where((m) => m.id.isNotEmpty && discoverIds.add(m.id))
              .toList();
          discoverMembers = [...discoverMembers, ...remainingOld];
          newDiscoverPage = (state as PeersLoaded).discoverPage;
        }
      }

      final rawConnections = (results[1] as List).cast<ConnectionModel>();
      final Set<String> seenConnIds = {};
      List<ConnectionModel> connections = [];
      for (final c in rawConnections) {
        if (c.id.isNotEmpty && seenConnIds.add(c.id)) {
          connections.add(c);
        }
      }

      if (currentUserId != null) {
        discoverMembers = discoverMembers
            .where((m) => m.id != currentUserId)
            .toList();
        connections = connections.where((c) => c.id != currentUserId).toList();
      }

      final followedIds = results[5] as Set<String>;
      final sentRequests = (results[3] as List).cast<SentRequestModel>();
      final blocked = results[4] as Set<String>;
      final nearbyCount = results[6] as int?;

      final mergedFollowedIds = Set<String>.from(followedIds);

      final existingConnectionIds = connections.map((c) => c.id).toSet();
      final incomingRequestsRaw = (results[2] as List)
          .cast<ConnectionRequestModel>();
      final incomingRequests = <ConnectionRequestModel>[];
      final seenIncomingMemberIds = <String>{};
      for (final req in incomingRequestsRaw) {
        if (seenIncomingMemberIds.add(req.memberId)) {
          incomingRequests.add(req);
        }
      }
      final incomingIds = incomingRequests.map((r) => r.memberId).toSet();

      final excludedIds = {
        ?currentUserId,
        ...existingConnectionIds,
        ...incomingIds,
        ...blocked,
      };

      final bookmarkedPeers = await _loadLocallyBookmarkedPeers();
      final bookmarkedIds = bookmarkedPeers.map((m) => m.id).toSet();

      discoverMembers = discoverMembers.map((m) {
        return MemberListItem(
          id: m.id,
          displayName: m.displayName,
          companyName: m.companyName,
          city: m.city,
          profilePhotoUrl: m.profilePhotoUrl,
          medalRank: m.medalRank,
          profileMatch: m.profileMatch,
          designation: m.designation,
          category: m.category,
          lifeImpactedCount: m.lifeImpactedCount,
          isBookmark: bookmarkedIds.contains(m.id),
        );
      }).toList();

      // Locally filter discover members for matches (>= 10%) and exclude existing connections
      final Set<String> seenMatchIds = {};
      final matches = discoverMembers.where((m) {
        return (m.profileMatch == null || m.profileMatch!.percentage >= 10) &&
            !excludedIds.contains(m.id) &&
            seenMatchIds.add(m.id);
      }).toList();

      emit(
        PeersLoaded(
          discoverMembers: discoverMembers,
          connections: connections,
          incomingRequests: incomingRequests,
          sentRequests: sentRequests,
          matches: matches,
          blockedUserIds: blocked,
          followedUserIds: mergedFollowedIds,
          discoverPage: newDiscoverPage,
          hasMoreDiscover: (results[0] as List).isNotEmpty,
          currentUserId: currentUserId,
          nearbyPeersCount: nearbyCount,
          bookmarkedPeers: bookmarkedPeers,
        ),
      );
    } catch (e) {
      if (state is PeersLoaded) {
        emit((state as PeersLoaded).copyWith(
          errorMessage: e.toString(),
          isLoadingMore: false,
        ));
      } else {
        emit(PeersError(e.toString()));
      }
    }
  }

  Future<void> _onLoadMoreDiscoverPeers(
    LoadMoreDiscoverPeers event,
    Emitter<PeersState> emit,
  ) async {
    if (state is! PeersLoaded) return;
    final currentState = state as PeersLoaded;
    if (!currentState.hasMoreDiscover || currentState.isLoadingMore) return;

    emit(currentState.copyWith(isLoadingMore: true));

    final nextPage = currentState.discoverPage + 1;

    try {
      final newMembers = await repository.getDiscoverPeers(
        page: nextPage,
        limit: 20,
      );
      final currentUserId = await getCurrentUserIdUseCase();
      final bookmarkedIds = currentState.bookmarkedPeers
          .map((m) => m.id)
          .toSet();

      final existingDiscoverIds = currentState.discoverMembers.map((m) => m.id).toSet();
      final Set<String> seenNewIds = {};

      var filteredNewMembers = newMembers.map((m) {
        return MemberListItem(
          id: m.id,
          displayName: m.displayName,
          companyName: m.companyName,
          city: m.city,
          profilePhotoUrl: m.profilePhotoUrl,
          medalRank: m.medalRank,
          profileMatch: m.profileMatch,
          designation: m.designation,
          category: m.category,
          lifeImpactedCount: m.lifeImpactedCount,
          isBookmark: bookmarkedIds.contains(m.id),
        );
      }).where((m) {
        return m.id.isNotEmpty &&
            !existingDiscoverIds.contains(m.id) &&
            seenNewIds.add(m.id);
      }).toList();

      if (currentUserId != null) {
        filteredNewMembers = filteredNewMembers
            .where((m) => m.id != currentUserId)
            .toList();
      }

      final excludedIds = {
        ...currentState.connections.map((c) => c.id),
        ...currentState.incomingRequests.map((r) => r.memberId),
        ...currentState.blockedUserIds,
      };

      // Update matches from new members as well, excluding existing connections
      final existingMatchIds = currentState.matches.map((m) => m.id).toSet();
      final Set<String> seenMatchIds = {};
      final newMatches = filteredNewMembers.where((m) {
        return (m.profileMatch == null || m.profileMatch!.percentage >= 10) &&
            !excludedIds.contains(m.id) &&
            !existingMatchIds.contains(m.id) &&
            seenMatchIds.add(m.id);
      }).toList();

      debugPrint(
        '\x1B[33m[DEBUG] PeersBloc: Appending ${filteredNewMembers.length} new members (Total: ${currentState.discoverMembers.length + filteredNewMembers.length})\x1B[0m',
      );

      emit(
        currentState.copyWith(
          discoverMembers: [
            ...currentState.discoverMembers,
            ...filteredNewMembers,
          ],
          matches: [...currentState.matches, ...newMatches],
          discoverPage: nextPage,
          hasMoreDiscover: newMembers.isNotEmpty,
          isLoadingMore: false,
        ),
      );
    } catch (e) {
      // Keep existing data but show error
      emit(
        currentState.copyWith(errorMessage: e.toString(), isLoadingMore: false),
      );
    }
  }

  Future<void> _onSearchPeers(
    SearchPeers event,
    Emitter<PeersState> emit,
  ) async {
    if (state is! PeersLoaded) return;
    final currentState = state as PeersLoaded;

    final query = event.query.trim();
    if (query.isEmpty) {
      emit(currentState.copyWith(isSearching: false, searchResults: []));
      return;
    }

    emit(currentState.copyWith(isSearching: true));

    try {
      final results = await repository.searchPeers(query);
      final filteredResults = results.where((m) {
        if (currentState.currentUserId != null &&
            m.id == currentState.currentUserId) {
          return false;
        }
        final q = query.toLowerCase();

        final name = m.displayName.toLowerCase();
        final company = (m.companyName ?? '').toLowerCase();
        final city = (m.city ?? '').toLowerCase();
        final designation = (m.designation ?? '').toLowerCase();
        final category = (m.category ?? '').toLowerCase();

        if (event.isLocationSearch) {
          // If explicitly location search, we can prioritize matches in city,
          // but allow falling back to other fields to avoid empty lists.
          return city.contains(q) ||
              q.contains(city) ||
              name.contains(q) ||
              company.contains(q) ||
              designation.contains(q) ||
              category.contains(q);
        } else {
          return name.contains(q) ||
              company.contains(q) ||
              city.contains(q) ||
              designation.contains(q) ||
              category.contains(q);
        }
      }).toList();

      final bookmarkedIds = currentState.bookmarkedPeers
          .map((m) => m.id)
          .toSet();
      final markedResults = filteredResults.map((m) {
        return MemberListItem(
          id: m.id,
          displayName: m.displayName,
          companyName: m.companyName,
          city: m.city,
          profilePhotoUrl: m.profilePhotoUrl,
          medalRank: m.medalRank,
          profileMatch: m.profileMatch,
          designation: m.designation,
          category: m.category,
          lifeImpactedCount: m.lifeImpactedCount,
          isBookmark: bookmarkedIds.contains(m.id),
        );
      }).toList();

      emit(
        currentState.copyWith(isSearching: false, searchResults: markedResults),
      );
    } catch (e) {
      debugPrint('Error searching peers in bloc: $e');
      emit(
        currentState.copyWith(isSearching: false, errorMessage: e.toString()),
      );
    }
  }

  Future<void> _onAcceptConnectionRequest(
    AcceptConnectionRequestEvent event,
    Emitter<PeersState> emit,
  ) async {
    if (state is! PeersLoaded) return;
    final currentState = state as PeersLoaded;

    try {
      await repository.acceptConnectionRequest(event.requesterId);
      final updatedIncoming = List<ConnectionRequestModel>.from(
        currentState.incomingRequests,
      )..removeWhere((req) => req.memberId == event.requesterId);
      emit(currentState.copyWith(incomingRequests: updatedIncoming));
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
    debugPrint('DEBUG: FollowPeerEvent for userId: ${event.userId}');
    if (state is! PeersLoaded) {
      debugPrint('DEBUG: State is not PeersLoaded, ignoring follow event');
      return;
    }
    final currentState = state as PeersLoaded;

    // Check if already following (Follow-only logic)
    if (currentState.followedUserIds.contains(event.userId)) {
      debugPrint('DEBUG: User already followed, ignoring follow event');
      return;
    }

    // Optimistic update
    debugPrint(
      'DEBUG: Performing optimistic follow update for ${event.userId}',
    );
    final updatedFollowed = Set<String>.from(currentState.followedUserIds)
      ..add(event.userId);
    emit(currentState.copyWith(followedUserIds: updatedFollowed));

    try {
      debugPrint('DEBUG: Calling Follow API for ${event.userId}');
      await followUserUseCase(event.userId);
      debugPrint('DEBUG: Follow API success for ${event.userId}');
    } catch (e) {
      debugPrint('DEBUG: Follow API FAILED for ${event.userId}: $e');
      // Rollback on error
      final rollbackFollowed = Set<String>.from(currentState.followedUserIds)
        ..remove(event.userId);
      emit(
        currentState.copyWith(
          followedUserIds: rollbackFollowed,
          errorMessage: 'Could not follow user. Please try again.',
        ),
      );
    }
  }

  Future<void> _onUnfollowPeer(
    UnfollowPeerEvent event,
    Emitter<PeersState> emit,
  ) async {
    debugPrint('DEBUG: UnfollowPeerEvent for userId: ${event.userId}');
    if (state is! PeersLoaded) {
      debugPrint('DEBUG: State is not PeersLoaded, ignoring unfollow event');
      return;
    }
    final currentState = state as PeersLoaded;

    if (!currentState.followedUserIds.contains(event.userId)) {
      debugPrint('DEBUG: User not followed, ignoring unfollow event');
      return;
    }

    // Optimistic update
    debugPrint(
      'DEBUG: Performing optimistic unfollow update for ${event.userId}',
    );
    final updatedFollowed = Set<String>.from(currentState.followedUserIds)
      ..remove(event.userId);
    emit(currentState.copyWith(followedUserIds: updatedFollowed));

    try {
      debugPrint('DEBUG: Calling Unfollow API for ${event.userId}');
      await unfollowUserUseCase(event.userId);
      debugPrint('DEBUG: Unfollow API success for ${event.userId}');
    } catch (e) {
      debugPrint('DEBUG: Unfollow API FAILED for ${event.userId}: $e');
      // Rollback on error
      final rollbackFollowed = Set<String>.from(currentState.followedUserIds)
        ..add(event.userId);
      emit(
        currentState.copyWith(
          followedUserIds: rollbackFollowed,
          errorMessage: 'Could not unfollow user. Please try again.',
        ),
      );
    }
  }

  @override
  Future<void> close() {
    _eventSubscription?.cancel();
    return super.close();
  }
}
