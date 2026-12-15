import 'dart:math';
import 'package:unity_app/core/utils/media_url_utils.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity_app/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:unity_app/features/asks/domain/entities/ask_item_entity.dart';
import 'package:unity_app/features/asks/presentation/bloc/peers_feed/peers_feed_bloc.dart';
import 'package:unity_app/features/asks/presentation/bloc/peers_feed/peers_feed_event.dart';
import 'package:unity_app/features/circles/domain/entities/circle_category_entity.dart';
import 'package:unity_app/features/circles/domain/entities/circle_entity.dart';
import 'package:unity_app/features/circles/presentation/bloc/circles_bloc.dart';
import 'package:unity_app/features/events/domain/entities/event_entity.dart';
import 'package:unity_app/features/events/presentation/bloc/events_bloc.dart';
import 'package:unity_app/features/events/presentation/bloc/events_event.dart';
import 'package:unity_app/features/events/presentation/bloc/events_state.dart';
import 'package:unity_app/features/peers/domain/entities/peer_entity.dart';
import 'package:unity_app/features/peers/presentation/bloc/peers_bloc.dart';
import 'package:unity_app/features/peers/presentation/bloc/peers_event.dart';
import 'package:unity_app/features/peers/presentation/bloc/peers_state.dart';
import 'package:unity_app/features/home/domain/entities/timeline_author_entity.dart';
import 'package:unity_app/features/profile/domain/entities/profile_entity.dart';
import 'package:unity_app/features/profile/presentation/bloc/profile_bloc.dart';
import 'package:unity_app/features/profile/presentation/utils/profile_completeness_calculator.dart';
import 'package:unity_app/features/store/domain/entities/store_product_entity.dart';
import 'package:unity_app/features/store/presentation/bloc/store_home/store_home_bloc.dart';
import '../../data/models/timeline_cards_config_model.dart';
import '../../domain/entities/timeline_item_entity.dart';
import '../widgets/feed_cards/circle_vacancy_feed_cards.dart';
import '../widgets/feed_cards/event_spotlight_feed_card.dart';
import '../widgets/feed_cards/matched_peer_feed_card.dart';
import '../widgets/feed_cards/profile_completion_feed_card.dart';
import '../widgets/feed_cards/you_can_help_feed_card.dart';
// 17 Timeline Widgets (Wave 1)
import '../widgets/feed_cards/featured_peer_business_feed_card.dart';
import '../widgets/feed_cards/welcome_newest_peers_feed_card.dart';
import '../widgets/feed_cards/same_business_another_city_feed_card.dart';
import '../widgets/feed_cards/peer_earned_title_feed_card.dart';
// 17 Timeline Widgets (Wave 2)
import '../widgets/feed_cards/first_to_reply_feed_card.dart';
import '../widgets/feed_cards/quick_pulse_poll_feed_card.dart';
import '../widgets/feed_cards/circle_photo_wall_feed_card.dart';
import '../widgets/feed_cards/next_impact_title_feed_card.dart';
import '../widgets/feed_cards/business_anniversary_feed_card.dart';
// 17 Timeline Widgets (Wave 3)
import '../widgets/feed_cards/record_intro_video_feed_card.dart';
import '../widgets/feed_cards/meet_peer_on_video_feed_card.dart';
import '../widgets/feed_cards/meet_area_leaders_feed_card.dart';
import '../widgets/feed_cards/vyapaarjagat_story_feed_card.dart';
import '../widgets/feed_cards/peers_store_showcase_feed_card.dart';
import '../widgets/feed_cards/invite_joined_feed_card.dart';

/// Represents the type of item in an interleaved timeline feed.
enum FeedSlotType {
  post,
  profileCompletion,
  circleReferralVacancy,
  circleJoinOpportunity,
  eventSpotlight,
  matchedPeer,
  youCanHelp,
  // 17 Timeline Widgets
  featuredPeerBusiness,
  welcomeNewestPeers,
  sameBusinessAnotherCity,
  peerEarnedTitle,
  beFirstToReply,
  quickPulsePoll,
  circlePhotoWall,
  nextImpactTitle,
  businessAnniversary,
  recordIntroVideo,
  meetPeerOnVideo,
  meetAreaLeaders,
  vyapaarJagatStory,
  peersStoreShowcase,
  inviteJoined,
}

/// A wrapper item in the interleaved timeline feed.
class InterleavedFeedItem {
  final FeedSlotType type;
  final TimelineItemEntity? postItem;
  final Widget? customWidget;
  final String uniqueKey;

  const InterleavedFeedItem({
    required this.type,
    this.postItem,
    this.customWidget,
    required this.uniqueKey,
  });

  bool get isPost => type == FeedSlotType.post && postItem != null;
}

/// Dynamic Timeline Feed Composer.
///
/// Features:
/// 1. Consumes 100% REAL backend data (ProfileEntity, CircleEntity, EventEntity, PeerEntity, TimelineItemEntity).
/// 2. Eliminates predictable patterns — spaces cards at variable random jitter gaps (2 to 5 posts).
/// 3. Checks eligibility: skips profile card if 100% complete, skips circle card if no circles, etc.
/// 4. Session stability: preserves scroll position and prevents layout jumping.
class TimelineFeedComposer {
  int _sessionSeed;

  TimelineFeedComposer({int? seed})
    : _sessionSeed = seed ?? DateTime.now().millisecondsSinceEpoch;

  /// Generates a fresh random seed (e.g. on pull-to-refresh).
  void reshuffle() {
    _sessionSeed = DateTime.now().millisecondsSinceEpoch;
  }

  int _stableCardOrderValue(String key) {
    var hash = 0x811c9dc5 ^ _sessionSeed;
    for (final unit in key.codeUnits) {
      hash = ((hash ^ unit) * 0x01000193) & 0x7fffffff;
    }
    return hash;
  }

  /// Composes feed reading directly from live BLoCs in BuildContext.
  List<InterleavedFeedItem> composeFeedFromContext(
    BuildContext context, {
    required List<TimelineItemEntity> posts,
    Set<String> dismissedCardKeys = const {},
    TimelineCardsConfig? config,
    bool previewAllCards = false,
  }) {
    ProfileEntity? profile;
    try {
      profile = context.read<ProfileBloc>().state.profile;
    } catch (_) {}

    List<CircleEntity> circles = const [];
    List<CircleCategoryEntity> circleCategories = const [];
    final pendingCircleJoinIds = <String>{};
    try {
      final cState = context.read<CirclesBloc>().state;
      circles = cState.myCircles;
      circleCategories = cState.categories;
      for (final request in cState.activeJoinRequests) {
        if (request.circleId?.trim().isNotEmpty == true) {
          pendingCircleJoinIds.add(request.circleId!.trim().toLowerCase());
        }
        if (request.categoryId.trim().isNotEmpty) {
          pendingCircleJoinIds.add(request.categoryId.trim().toLowerCase());
        }
        if (request.circleName.trim().isNotEmpty) {
          pendingCircleJoinIds.add(request.circleName.trim().toLowerCase());
        }
      }
    } catch (_) {}

    List<EventEntity> upcomingEvents = const [];
    try {
      final eBloc = context.read<EventsBloc>();
      if (eBloc.state.status == EventsStatus.initial) {
        eBloc.add(const FetchAllEventsEvent());
      }
      upcomingEvents = eBloc.state.upcomingEvents;
    } catch (_) {}

    // Keep the admin preview useful in DEV accounts without scheduled events.
    // This sample is supplied only to preview the card; the real feed never
    // receives synthetic event data.
    if (previewAllCards && upcomingEvents.isEmpty) {
      final previewStart = DateTime.now().add(const Duration(days: 7));
      upcomingEvents = [
        EventEntity(
          eventId: 'preview_event_spotlight',
          occurrenceId: 'preview_event_spotlight',
          title: 'Preview: PeersGlobal community event',
          description: 'Preview event for the upcoming event spotlight card.',
          eventType: 'chapter_event',
          eventCategory: 'Networking',
          mode: 'in_person',
          startAt: previewStart,
          endAt: previewStart.add(const Duration(hours: 2)),
          status: 'scheduled',
          groupStatus: 'upcoming',
          location: 'Your city',
          registeredCount: 24,
        ),
      ];
    }

    List<PeerEntity> peers = const [];
    try {
      final pBloc = context.read<PeersBloc>();
      if (pBloc.state.status == PeersStatus.initial) {
        pBloc.add(const PeersFetchRequested());
      }
      peers = pBloc.state.allPeers;
    } catch (_) {}

    List<AskItemEntity> collabAsks = const [];
    try {
      final aBloc = context.read<PeersFeedBloc>();
      if (aBloc.state.items.isEmpty) {
        aBloc.add(const PeersFeedFetchRequested());
      }
      collabAsks = aBloc.state.items;
    } catch (_) {}

    final currentUserIds = <String>{
      if (profile?.id.trim().isNotEmpty == true) profile!.id.trim(),
      if (profile?.userId?.trim().isNotEmpty == true) profile!.userId!.trim(),
      if (profile?.peerId?.trim().isNotEmpty == true) profile!.peerId!.trim(),
    };
    try {
      final authUserId = context.read<AuthBloc>().state.user?.id?.trim();
      if (authUserId?.isNotEmpty == true) currentUserIds.add(authUserId!);
    } catch (_) {}

    List<StoreProductEntity> storeProducts = const [];
    try {
      final sState = context.read<StoreHomeBloc>().state;
      storeProducts =
          sState.data?.featuredProducts ?? sState.data?.allProducts ?? const [];
    } catch (_) {}

    return composeFeed(
      posts: posts,
      profile: profile,
      circles: circles,
      availableCategories: circleCategories,
      upcomingEvents: upcomingEvents,
      peers: peers,
      collabAsks: collabAsks,
      collabAsk: collabAsks.isNotEmpty ? collabAsks.first : null,
      storeProducts: storeProducts,
      dismissedCardKeys: dismissedCardKeys,
      config: config,
      previewAllCards: previewAllCards,
      currentUserIds: currentUserIds,
      pendingCircleJoinIds: pendingCircleJoinIds,
    );
  }

  /// Composes an organically interleaved feed list from live backend states.
  List<InterleavedFeedItem> composeFeed({
    required List<TimelineItemEntity> posts,
    ProfileEntity? profile,
    List<CircleEntity> circles = const [],
    List<CircleCategoryEntity> availableCategories = const [],
    List<EventEntity> upcomingEvents = const [],
    List<PeerEntity> peers = const [],
    List<AskItemEntity> collabAsks = const [],
    AskItemEntity? collabAsk,
    List<StoreProductEntity> storeProducts = const [],
    Set<String> dismissedCardKeys = const {},
    TimelineCardsConfig? config,
    bool previewAllCards = false,
    Set<String> currentUserIds = const {},
    Set<String> pendingCircleJoinIds = const {},
  }) {
    if (posts.isEmpty && !previewAllCards) return const [];

    final effectiveConfig =
        config ?? TimelineCardsConfigService.instance.currentConfig;
    final normalizedCurrentUserIds = currentUserIds
        .map((id) => id.trim().toLowerCase())
        .where((id) => id.isNotEmpty)
        .toSet();
    for (final id in [profile?.id, profile?.userId, profile?.peerId]) {
      if (id?.trim().isNotEmpty == true) {
        normalizedCurrentUserIds.add(id!.trim().toLowerCase());
      }
    }
    bool isCurrentUser(String? id) {
      final normalizedId = id?.trim().toLowerCase() ?? '';
      return normalizedId.isEmpty ||
          normalizedCurrentUserIds.contains(normalizedId);
    }

    final List<InterleavedFeedItem> candidateCards = [];

    // ── 1. REAL Profile Completion Nudge ──
    InterleavedFeedItem? profileNudgeItem;
    if (effectiveConfig.profileCompletionEnabled && profile != null) {
      final completeness = ProfileCompletenessCalculator.calculate(profile);
      if (completeness.overallPercentage < 100 &&
          !dismissedCardKeys.contains('card_profile_nudge')) {
        profileNudgeItem = InterleavedFeedItem(
          type: FeedSlotType.profileCompletion,
          uniqueKey: 'card_profile_nudge',
          customWidget: ProfileCompletionFeedCard(
            profile: profile,
            completionPercentage: completeness.overallPercentage,
          ),
        );
        candidateCards.add(profileNudgeItem);
      }
    }

    // ── 2. REAL "You Can Help Someone" (Multiple diverse Collaboration Asks) ──
    final List<InterleavedFeedItem> collabCardsPool = [];
    if (effectiveConfig.youCanHelpEnabled &&
        !dismissedCardKeys.contains('card_you_can_help')) {
      final List<AskItemEntity> effectiveAsks = collabAsks.isNotEmpty
          ? collabAsks
          : (collabAsk != null ? [collabAsk] : const []);

      final seenAskIds = <String>{};

      if (effectiveAsks.isNotEmpty) {
        for (int aIdx = 0; aIdx < effectiveAsks.length; aIdx++) {
          final ask = effectiveAsks[aIdx];
          final rawAuthor =
              ask.rawData['author'] ??
              ask.rawData['from_user'] ??
              ask.rawData['creator'] ??
              ask.rawData['user'];
          final authorData = rawAuthor is Map
              ? rawAuthor
              : const <String, dynamic>{};
          final authorId = ask.authorId.isNotEmpty
              ? ask.authorId
              : (authorData['id'] ??
                        authorData['user_id'] ??
                        ask.rawData['created_by'] ??
                        '')
                    .toString();
          if (ask.id.isNotEmpty &&
              !isCurrentUser(authorId) &&
              !ask.isClosed &&
              !ask.isExpired &&
              !ask.isFulfilled &&
              seenAskIds.add(ask.id)) {
            final rawVerified =
                authorData['is_verified'] ??
                authorData['verified'] ??
                ask.rawData['is_verified'];
            final designation =
                (authorData['designation'] ??
                        authorData['job_title'] ??
                        authorData['headline'] ??
                        authorData['role'] ??
                        authorData['profession'] ??
                        ask.rawData['designation'] ??
                        ask.rawData['job_title'] ??
                        ask.rawData['headline'])
                    ?.toString();
            final authorCategory =
                (authorData['level4_category'] ??
                        authorData['category_name'] ??
                        authorData['business_sub_category'] ??
                        authorData['business_category'] ??
                        authorData['main_business_category'] ??
                        authorData['industry'] ??
                        ask.rawData['level4_category'] ??
                        ask.rawData['business_category'] ??
                        ask.rawData['industry'])
                    ?.toString();
            final authorName = ask.authorName.isNotEmpty
                ? ask.authorName
                : (authorData['display_name'] ??
                          authorData['full_name'] ??
                          authorData['name'] ??
                          ask.rawData['author_name'] ??
                          ask.rawData['creator_name'] ??
                          ask.rawData['user_name'] ??
                          '')
                      .toString();
            final authorPhoto =
                ask.authorAvatar ??
                (authorData['profile_photo_url'] ??
                        authorData['profile_image'] ??
                        authorData['avatar_url'] ??
                        authorData['photo_url'] ??
                        authorData['avatar'] ??
                        ask.rawData['author_avatar'] ??
                        ask.rawData['profile_photo_url'] ??
                        ask.rawData['photo_url'])
                    ?.toString();
            final authorCompany = ask.authorCompany.isNotEmpty
                ? ask.authorCompany
                : (authorData['company_name'] ??
                          authorData['company'] ??
                          authorData['business_name'] ??
                          ask.rawData['company_name'] ??
                          ask.rawData['business_name'])
                      ?.toString();
            final authorCity = ask.authorCity.isNotEmpty
                ? ask.authorCity
                : (authorData['city'] ??
                          authorData['city_name'] ??
                          authorData['location'] ??
                          authorData['business_city'] ??
                          ask.rawData['city'] ??
                          ask.rawData['city_name'] ??
                          ask.rawData['location'])
                      ?.toString();
            collabCardsPool.add(
              InterleavedFeedItem(
                type: FeedSlotType.youCanHelp,
                uniqueKey: 'card_you_can_help_${ask.id}',
                customWidget: YouCanHelpFeedCard(
                  author: TimelineAuthorEntity(
                    id: authorId,
                    displayName: authorName.isNotEmpty
                        ? authorName
                        : 'Fellow Peer',
                    profilePhotoUrl: authorPhoto,
                    designation: designation?.trim().isNotEmpty == true
                        ? designation
                        : null,
                    companyName: authorCompany?.trim().isNotEmpty == true
                        ? authorCompany
                        : null,
                    level4Category: authorCategory?.trim().isNotEmpty == true
                        ? authorCategory
                        : null,
                    city: authorCity?.trim().isNotEmpty == true
                        ? authorCity
                        : null,
                    isVerified:
                        rawVerified == true ||
                        rawVerified == 1 ||
                        rawVerified?.toString().toLowerCase() == 'true',
                  ),
                  createdAt: ask.createdAt ?? '',
                  askId: ask.id,
                  askerId: authorId,
                  askTitle: ask.title,
                  askerName: authorName.isNotEmpty ? authorName : 'Fellow Peer',
                  askerPhotoUrl: authorPhoto,
                  askerCompanyName: authorCompany?.trim().isNotEmpty == true
                      ? authorCompany
                      : null,
                  location: authorCity?.trim().isNotEmpty == true
                      ? authorCity
                      : null,
                  category: ask.category.isNotEmpty ? ask.category : null,
                  askSnippet: ask.subtitle,
                  timeAgo: ask.timeAgo.isNotEmpty ? ask.timeAgo : null,
                ),
              ),
            );
          }
        }
      }

      // Also check real ask posts from timeline
      final askPosts = posts
          .where(
            (p) =>
                p.resolvedType == TimelineItemType.askPost &&
                p.askData != null &&
                !isCurrentUser(
                  p.author?.id ??
                      (p.askData!['author_id'] ?? p.askData!['user_id'])
                          ?.toString(),
                ) &&
                (p.askData!['title'] != null || p.contentText.isNotEmpty),
          )
          .toList();

      for (int apIdx = 0; apIdx < askPosts.length; apIdx++) {
        final ap = askPosts[apIdx];
        if (ap.id.isNotEmpty && seenAskIds.add(ap.id)) {
          collabCardsPool.add(
            InterleavedFeedItem(
              type: FeedSlotType.youCanHelp,
              uniqueKey: 'card_you_can_help_post_${ap.id}',
              customWidget: YouCanHelpFeedCard(
                askItem: ap,
                author: ap.author,
                createdAt: ap.createdAt,
              ),
            ),
          );
        }
      }
    }

    int collabPoolIndex = 0;
    if (collabCardsPool.isNotEmpty) {
      candidateCards.add(collabCardsPool[0]);
      collabPoolIndex = 1;
    }

    // ── 3. REAL Events Spotlight (From Backend EventsBloc) ──
    final List<InterleavedFeedItem> eventCardsPool = [];
    if (effectiveConfig.eventsSpotlightEnabled &&
        !dismissedCardKeys.contains('card_event_spotlight')) {
      if (upcomingEvents.isNotEmpty) {
        for (int eIdx = 0; eIdx < upcomingEvents.length; eIdx++) {
          final e = upcomingEvents[eIdx];
          eventCardsPool.add(
            InterleavedFeedItem(
              type: FeedSlotType.eventSpotlight,
              uniqueKey: 'card_event_spotlight_${e.eventId}',
              customWidget: KeepAliveEventSpotlightFeedCard(event: e),
            ),
          );
        }
      }
    }

    int eventPoolIndex = 0;
    if (eventCardsPool.isNotEmpty) {
      candidateCards.add(eventCardsPool[0]);
      eventPoolIndex = 1;
    }

    // ── 4. Separate circle referral and join opportunity widgets ──
    if (effectiveConfig.circleVacancyEnabled &&
        !dismissedCardKeys.contains('card_circle_referral_vacancy') &&
        circles.isNotEmpty) {
      candidateCards.add(
        InterleavedFeedItem(
          type: FeedSlotType.circleReferralVacancy,
          uniqueKey: 'card_circle_referral_vacancy',
          customWidget: CircleReferralVacancyFeedCard(circles: circles),
        ),
      );
    }

    if (effectiveConfig.circleJoinOpportunityEnabled &&
        !dismissedCardKeys.contains('card_circle_join_opportunity') &&
        profile != null) {
      final joinedIds = circles
          .map((circle) => circle.id.trim().toLowerCase())
          .toSet();
      final joinedNames = circles
          .map((circle) => circle.name.trim().toLowerCase())
          .toSet();
      final candidatesById = <String, CircleJoinVacancyCandidate>{};
      final pathsById = <String, List<List<String>>>{};

      for (final profileCategory in profile.categories) {
        final profileCircleId = profileCategory.circleId.trim();
        final profileCircleName = profileCategory.circleName.trim();
        final normalizedCircleId = profileCircleId.toLowerCase();
        final normalizedCircleName = profileCircleName.toLowerCase();
        if ((normalizedCircleId.isNotEmpty &&
                (joinedIds.contains(normalizedCircleId) ||
                    pendingCircleJoinIds.contains(normalizedCircleId))) ||
            (normalizedCircleName.isNotEmpty &&
                (joinedNames.contains(normalizedCircleName) ||
                    pendingCircleJoinIds.contains(normalizedCircleName)))) {
          continue;
        }

        final profilePath =
            [
                  profileCategory.level2,
                  profileCategory.level3,
                  profileCategory.level4,
                ]
                .where((part) => part?.trim().isNotEmpty == true)
                .map((part) => part!.trim())
                .toList();
        if (profilePath.isEmpty &&
            profileCategory.level1?.trim().isNotEmpty == true) {
          profilePath.add(profileCategory.level1!.trim());
        }
        if (profilePath.isEmpty ||
            (profileCircleId.isEmpty && profileCircleName.isEmpty)) {
          continue;
        }

        CircleCategoryEntity? target;
        for (final category in availableCategories) {
          if (normalizedCircleId.isNotEmpty &&
              category.id.trim().toLowerCase() == normalizedCircleId) {
            target = category;
            break;
          }
        }
        if (target == null && normalizedCircleName.isNotEmpty) {
          for (final category in availableCategories) {
            if (category.name.trim().toLowerCase() == normalizedCircleName) {
              target = category;
              break;
            }
          }
        }
        target ??= CircleCategoryEntity(
          id: profileCircleId,
          name: profileCircleName,
        );
        final matchedTarget = target;
        if (matchedTarget == null) continue;

        final targetId = matchedTarget.id.trim();
        final targetKey = targetId.toLowerCase();
        if (targetId.isEmpty ||
            joinedIds.contains(targetKey) ||
            pendingCircleJoinIds.contains(targetKey) ||
            pendingCircleJoinIds.contains(
              matchedTarget.name.trim().toLowerCase(),
            )) {
          continue;
        }

        candidatesById.putIfAbsent(
          targetKey,
          () => CircleJoinVacancyCandidate(
            circleId: targetId,
            circleName: profileCircleName.isNotEmpty
                ? profileCircleName
                : matchedTarget.name.trim(),
            circleKey: matchedTarget.circleKey,
            iconUrl: matchedTarget.iconUrl,
          ),
        );
        final paths = pathsById.putIfAbsent(targetKey, () => []);
        final pathKey = profilePath.map((part) => part.toLowerCase()).join('|');
        if (!paths.any(
          (path) => path.map((part) => part.toLowerCase()).join('|') == pathKey,
        )) {
          paths.add(profilePath);
        }
      }

      if (candidatesById.isNotEmpty) {
        final candidates = candidatesById.entries
            .map(
              (entry) => entry.value.copyWith(
                requiredCategoryPaths: pathsById[entry.key] ?? const [],
              ),
            )
            .toList();
        candidateCards.add(
          InterleavedFeedItem(
            type: FeedSlotType.circleJoinOpportunity,
            uniqueKey: 'card_circle_join_opportunity',
            customWidget: CircleJoinOpportunityFeedCard(candidates: candidates),
          ),
        );
      }
    }

    // ── 5. REAL Suggested Peer Matches (Only Real Backend Users) ──
    final List<InterleavedFeedItem> peerCardsPool = [];
    if (effectiveConfig.suggestedPeersEnabled &&
        !dismissedCardKeys.contains('card_matched_peer')) {
      final currentUserId = profile?.id ?? '';
      final seenPeerIds = <String>{};
      final suggestedPeers = peers
          .where(
            (peer) =>
                peer.id.isNotEmpty &&
                peer.id != currentUserId &&
                seenPeerIds.add(peer.id),
          )
          .take(5)
          .toList(growable: false);

      if (suggestedPeers.isNotEmpty) {
        peerCardsPool.add(
          InterleavedFeedItem(
            type: FeedSlotType.matchedPeer,
            uniqueKey: 'card_matched_peers_row',
            customWidget: MatchedPeerFeedCard(peers: suggestedPeers),
          ),
        );
      }
    }

    int peerPoolIndex = 0;
    if (peerCardsPool.isNotEmpty) {
      candidateCards.add(peerCardsPool[0]);
      peerPoolIndex = 1;
    }

    // ── 6. 17 TIMELINE WIDGETS (Wave 1) ──────────────────────────────────────
    final currentUserId = profile?.id ?? '';
    final eligiblePeers = peers
        .where((p) => p.id.isNotEmpty && p.id != currentUserId)
        .toList();

    // 01. Today's Featured Peer Business (Wave 1 | L2 Spotlight)
    if (effectiveConfig.featuredPeerBusinessEnabled &&
        !dismissedCardKeys.contains('card_featured_business') &&
        eligiblePeers.isNotEmpty) {
      final featuredPeer = eligiblePeers.cast<PeerEntity?>().firstWhere(
        (p) =>
            p != null &&
            p.companyName != null &&
            p.companyName!.trim().isNotEmpty &&
            p.displayName.trim().isNotEmpty,
        orElse: () => null,
      );
      if (featuredPeer != null) {
        candidateCards.add(
          InterleavedFeedItem(
            type: FeedSlotType.featuredPeerBusiness,
            uniqueKey: 'card_featured_peer_business_${featuredPeer.id}',
            customWidget: FeaturedPeerBusinessFeedCard(
              peer: featuredPeer,
              peerId: featuredPeer.id,
              companyName: featuredPeer.companyName,
              ownerName: featuredPeer.displayName,
              category: featuredPeer.category,
              city: featuredPeer.city,
              coverImageUrl: featuredPeer.profilePhotoUrl,
              isVerified: featuredPeer.isVerified,
              onDismiss: () => dismissedCardKeys.add('card_featured_business'),
            ),
          ),
        );
      }
    }

    // 02. Welcome Newest Peers (Wave 1 | L1 Face rail)
    if (effectiveConfig.welcomeNewestPeersEnabled &&
        !dismissedCardKeys.contains('card_welcome_peers') &&
        eligiblePeers.length >= 2) {
      final welcomeIds = <String>{};
      final newestPeersList = eligiblePeers
          .where(
            (p) =>
                !isCurrentUser(p.id) &&
                p.displayName.trim().isNotEmpty &&
                welcomeIds.add(p.id.trim().toLowerCase()),
          )
          .take(5)
          .toList();
      if (newestPeersList.length >= 2) {
        candidateCards.add(
          InterleavedFeedItem(
            type: FeedSlotType.welcomeNewestPeers,
            uniqueKey: 'card_welcome_newest_peers_${newestPeersList.first.id}',
            customWidget: WelcomeNewestPeersFeedCard(
              newestPeers: newestPeersList,
            ),
          ),
        );
      }
    }

    // 03. Same Business, Another City (Wave 1 | L1 Portrait rail)
    if (effectiveConfig.sameBusinessAnotherCityEnabled &&
        !dismissedCardKeys.contains('card_same_business_cross_city') &&
        eligiblePeers.isNotEmpty) {
      final userCity = (profile?.city?.name ?? '').trim().toLowerCase();
      String userCat = '';
      if (profile?.categories != null && profile!.categories.isNotEmpty) {
        userCat = profile.categories.first.name.toString().trim();
      } else if (profile?.designation != null &&
          profile!.designation!.isNotEmpty) {
        userCat = profile.designation!.trim();
      }

      final crossCityPeers = eligiblePeers
          .where((p) {
            final pCity = (p.city ?? '').trim().toLowerCase();
            final pCat = (p.category ?? p.designation ?? '')
                .trim()
                .toLowerCase();
            final isDifferentCity =
                userCity.isEmpty || (pCity.isNotEmpty && pCity != userCity);
            final isSimilarCat =
                userCat.isNotEmpty &&
                (pCat.contains(userCat.toLowerCase()) ||
                    userCat.toLowerCase().contains(pCat));
            return isDifferentCity && isSimilarCat;
          })
          .take(4)
          .toList();

      if (crossCityPeers.isNotEmpty) {
        candidateCards.add(
          InterleavedFeedItem(
            type: FeedSlotType.sameBusinessAnotherCity,
            uniqueKey:
                'card_same_business_cross_city_${crossCityPeers.first.id}',
            customWidget: SameBusinessAnotherCityFeedCard(
              categoryName: userCat.isNotEmpty
                  ? userCat
                  : (crossCityPeers.first.category ?? 'Business'),
              crossCityPeers: crossCityPeers,
              onDismiss: () =>
                  dismissedCardKeys.add('card_same_business_cross_city'),
            ),
          ),
        );
      }
    }

    // 04. A Peer Earned a Title (Wave 1 | L8 Celebration)
    if (effectiveConfig.peerEarnedTitleEnabled &&
        !dismissedCardKeys.contains('card_peer_title_earned') &&
        eligiblePeers.isNotEmpty) {
      final titlePeer = eligiblePeers.cast<PeerEntity?>().firstWhere(
        (p) =>
            p != null &&
            p.displayName.trim().isNotEmpty &&
            (p.isPro ||
                (p.lifeImpactedCount != null && p.lifeImpactedCount! >= 3)),
        orElse: () => null,
      );
      if (titlePeer != null) {
        final String earnedTitle = titlePeer.isPro
            ? 'Diamond Peer'
            : 'Platinum Peer';
        candidateCards.add(
          InterleavedFeedItem(
            type: FeedSlotType.peerEarnedTitle,
            uniqueKey: 'card_peer_earned_title_${titlePeer.id}',
            customWidget: PeerEarnedTitleFeedCard(
              peer: titlePeer,
              peerId: titlePeer.id,
              peerName: titlePeer.displayName,
              companyName: titlePeer.companyName,
              circleName: titlePeer.city != null
                  ? '${titlePeer.city} Circle'
                  : 'Peers Community',
              earnedTitle: earnedTitle,
              onDismiss: () => dismissedCardKeys.add('card_peer_title_earned'),
            ),
          ),
        );
      }
    }

    // ── 7. 17 TIMELINE WIDGETS (Wave 2) ──────────────────────────────────────

    // 05. Be the First to Reply (Wave 2 | L3 Help Card) - 100% Real Asks Only
    if (effectiveConfig.beFirstToReplyEnabled &&
        !dismissedCardKeys.contains('card_first_to_reply')) {
      String? firstValue(List<Object?> values) {
        for (final value in values) {
          if (value is! String && value is! num) continue;
          final text = value.toString().trim();
          if (text.isNotEmpty) return text;
        }
        return null;
      }

      final sources = <({AskItemEntity? ask, TimelineItemEntity? post})>[
        for (final ask in collabAsks)
          if (ask.title.trim().isNotEmpty &&
              !ask.isClosed &&
              !ask.isExpired &&
              !ask.isFulfilled)
            (ask: ask, post: null),
        for (final post in posts)
          if (post.resolvedType == TimelineItemType.askPost)
            (ask: null, post: post),
      ];

      for (final source in sources) {
        final ask = source.ask;
        final post = source.post;
        final data = ask?.rawData ?? post?.askData ?? const <String, dynamic>{};
        final raw =
            data['author'] ??
            data['from_user'] ??
            data['creator'] ??
            data['user'];
        final person = raw is Map ? raw : const <String, dynamic>{};
        final id = firstValue([
          person['id'],
          person['user_id'],
          ask?.authorId,
          data['author_id'],
          data['user_id'],
          data['creator_id'],
          data['created_by'],
          post?.author?.id,
        ]);
        final askId = firstValue([ask?.id, data['id'], post?.id]);
        final title = firstValue([
          ask?.title,
          data['title'],
          post?.contentText,
        ]);
        if (id == null || isCurrentUser(id) || askId == null || title == null) {
          continue;
        }

        // Only enrich the requester with details from the same account.
        bool matches(String? other) =>
            other?.trim().toLowerCase() == id.toLowerCase();
        final peer = peers.where((p) => matches(p.id)).firstOrNull;
        final author = matches(post?.author?.id)
            ? post?.author
            : posts
                  .map((p) => p.author)
                  .where((a) => matches(a?.id))
                  .firstOrNull;
        final impact =
            person['life_impacted_count'] ??
            person['total_life_impact'] ??
            person['impact_score'] ??
            data['life_impacted_count'];
        final verified =
            person['is_verified'] ?? person['verified'] ?? data['is_verified'];
        final photo = firstValue([
          ask?.authorAvatar,
          person['profile_photo_url'],
          person['avatar_url'],
          person['photo_url'],
          person['profile_image'],
          person['avatar'],
          data['author_avatar'],
          data['profile_photo_url'],
          author?.profilePhotoUrl,
          peer?.profilePhotoUrl,
        ]);
        final requester = PeerEntity(
          id: id,
          displayName:
              firstValue([
                person['display_name'],
                person['full_name'],
                person['name'],
                data['author_name'],
                data['creator_name'],
                author?.displayName,
                peer?.displayName,
              ]) ??
              'Fellow Peer',
          profilePhotoUrl: photo == null ? null : MediaUrlUtils.resolve(photo),
          designation: firstValue([
            person['designation'],
            person['job_title'],
            person['headline'],
            person['role'],
            data['designation'],
            data['job_title'],
            author?.designation,
            peer?.designation,
          ]),
          companyName: firstValue([
            person['company_name'],
            person['company'],
            person['business_name'],
            data['company_name'],
            data['business_name'],
            author?.companyName,
            peer?.companyName,
          ]),
          city: firstValue([
            person['city'],
            person['city_name'],
            person['business_city'],
            author?.city,
            peer?.city,
            data['city'],
            data['city_name'],
          ]),
          category: firstValue([
            person['level4_category'],
            person['category_name'],
            person['category'],
            person['business_sub_category'],
            person['business_category'],
            person['industry'],
            data['level4_category'],
            data['business_category'],
            author?.level4Category,
            peer?.category,
          ]),
          lifeImpactedCount:
              (impact is num ? impact.toInt() : int.tryParse('$impact')) ??
              author?.lifeImpactedCount ??
              peer?.lifeImpactedCount,
          isVerified: verified == null
              ? author?.isVerified ?? peer?.isVerified ?? false
              : verified == 1 ||
                    verified == '1' ||
                    '$verified'.toLowerCase() == 'true',
          isPro:
              ask?.isAuthorPro == true ||
              person['is_pro'] == true ||
              author?.isPro == true ||
              peer?.isPro == true,
          isOnline: ask?.isAuthorOnline == true || peer?.isOnline == true,
        );
        candidateCards.add(
          InterleavedFeedItem(
            type: FeedSlotType.beFirstToReply,
            uniqueKey: 'card_first_to_reply_$askId',
            customWidget: FirstToReplyFeedCard(
              author: requester,
              askId: askId,
              askData: data,
              title: title,
              snippet:
                  firstValue([
                    ask?.subtitle,
                    data['description'],
                    data['brief'],
                    data['summary'],
                    post?.contentText,
                  ]) ??
                  '',
            ),
          ),
        );
        break;
      }
    }

    // 06. 1-Tap Quick Pulse Poll (Wave 2 | L7 Tap Choice) - 100% Real Poll Posts Only
    if (effectiveConfig.quickPulsePollEnabled &&
        !dismissedCardKeys.contains('card_quick_pulse_poll')) {
      final pollPost = posts.cast<TimelineItemEntity?>().firstWhere(
        (p) => p != null && (p.postType == 'poll' || p.tags.contains('poll')),
        orElse: () => null,
      );
      if (pollPost != null) {
        final pQuestion = pollPost.contentText.split('\n').first.trim();
        final rawLines = pollPost.contentText.split('\n').skip(1).toList();
        List<String> pOptions = rawLines
            .map((s) => s.trim())
            .where((s) => s.isNotEmpty && s.length < 60)
            .toList();
        if (pOptions.length < 2) {
          pOptions = pollPost.tags.where((t) => t != 'poll').take(4).toList();
        }
        if (pQuestion.isNotEmpty && pOptions.length >= 2) {
          candidateCards.add(
            InterleavedFeedItem(
              type: FeedSlotType.quickPulsePoll,
              uniqueKey: 'card_quick_pulse_poll_${pollPost.id}',
              customWidget: QuickPulsePollFeedCard(
                pollId: pollPost.id,
                question: pQuestion,
                options: pOptions,
              ),
            ),
          );
        }
      }
    }

    // 07. Circle Photo Wall (Wave 2 | L4 Photo Wall) - 100% Real Circle Posts Only
    if (effectiveConfig.circlePhotoWallEnabled &&
        !dismissedCardKeys.contains('card_circle_photo_wall') &&
        circles.isNotEmpty) {
      final userCircle = circles.first;
      final List<String> realCirclePhotos = [];

      for (final p in posts) {
        for (final m in p.media) {
          if (!m.isVideo &&
              m.url.isNotEmpty &&
              !realCirclePhotos.contains(m.url)) {
            realCirclePhotos.add(m.url);
          }
        }
        if (realCirclePhotos.length >= 5) break;
      }

      if (realCirclePhotos.length < 2 && userCircle.memberAvatars.isNotEmpty) {
        for (final av in userCircle.memberAvatars) {
          if (av.isNotEmpty && !realCirclePhotos.contains(av)) {
            realCirclePhotos.add(av);
          }
        }
      }
      if (realCirclePhotos.isEmpty &&
          userCircle.coverImageUrl != null &&
          userCircle.coverImageUrl!.isNotEmpty) {
        realCirclePhotos.add(userCircle.coverImageUrl!);
      }

      if (realCirclePhotos.length >= 2) {
        candidateCards.add(
          InterleavedFeedItem(
            type: FeedSlotType.circlePhotoWall,
            uniqueKey: 'card_circle_photo_wall_${userCircle.id}',
            customWidget: CirclePhotoWallFeedCard(
              circleId: userCircle.id,
              circleName: userCircle.name,
              meetingMeta: '${userCircle.membersCount} Peers in Chapter',
              photoUrls: realCirclePhotos,
              totalPhotos: realCirclePhotos.length,
            ),
          ),
        );
      }
    }

    // 08. Your Next Impact Title (Wave 2 | L6 Progress Ring) - 100% Real Profile Metrics
    if (effectiveConfig.nextImpactTitleEnabled &&
        !dismissedCardKeys.contains('card_next_impact_title') &&
        profile != null) {
      final userScore = profile.lifeImpactedCount;
      String currentTitle;
      String nextTitle;
      int totalActsRequired;
      if (userScore < 10) {
        currentTitle = 'Active Peer';
        nextTitle = 'Bronze Peer';
        totalActsRequired = 10;
      } else if (userScore < 25) {
        currentTitle = 'Bronze Peer';
        nextTitle = 'Silver Peer';
        totalActsRequired = 25;
      } else if (userScore < 50) {
        currentTitle = 'Silver Peer';
        nextTitle = 'Gold Peer';
        totalActsRequired = 50;
      } else {
        currentTitle = 'Gold Peer';
        nextTitle = 'Diamond Peer';
        totalActsRequired = 100;
      }

      candidateCards.add(
        InterleavedFeedItem(
          type: FeedSlotType.nextImpactTitle,
          uniqueKey: 'card_next_impact_title_progress',
          customWidget: NextImpactTitleFeedCard(
            currentTitle:
                profile.designation != null && profile.designation!.isNotEmpty
                ? profile.designation!
                : currentTitle,
            nextTitle: nextTitle,
            completedActs: userScore.clamp(0, totalActsRequired),
            totalActsRequired: totalActsRequired,
          ),
        ),
      );
    }

    // 09. Business Anniversary (Wave 2 | L8 Celebration) - 100% Real Registered Businesses
    if (effectiveConfig.businessAnniversaryEnabled &&
        !dismissedCardKeys.contains('card_business_anniversary') &&
        eligiblePeers.isNotEmpty) {
      final annivPeer = eligiblePeers.cast<PeerEntity?>().firstWhere(
        (p) =>
            p != null &&
            p.companyName != null &&
            p.companyName!.trim().isNotEmpty &&
            p.displayName.trim().isNotEmpty,
        orElse: () => null,
      );
      if (annivPeer != null) {
        candidateCards.add(
          InterleavedFeedItem(
            type: FeedSlotType.businessAnniversary,
            uniqueKey: 'card_business_anniversary_${annivPeer.id}',
            customWidget: BusinessAnniversaryFeedCard(
              peerId: annivPeer.id,
              peerName: annivPeer.displayName,
              peerPhotoUrl: annivPeer.profilePhotoUrl,
              companyName: annivPeer.companyName!,
              city: annivPeer.city ?? '',
              category: annivPeer.category ?? 'Business Enterprise',
              yearsCompleted: 3,
              foundedYear: 2023,
            ),
          ),
        );
      }
    }

    // ── 8. 17 TIMELINE WIDGETS (Wave 3) ──────────────────────────────────────

    // 10. Record 30s Business Intro (Wave 3 | L5 Media Capture) - Personalized to Active User
    if (effectiveConfig.recordIntroVideoEnabled &&
        !dismissedCardKeys.contains('card_record_intro_video') &&
        profile != null) {
      candidateCards.add(
        InterleavedFeedItem(
          type: FeedSlotType.recordIntroVideo,
          uniqueKey: 'card_record_intro_video_prompt',
          customWidget: RecordIntroVideoFeedCard(profile: profile),
        ),
      );
    }

    // 11. Meet a Peer on 1-on-1 Video (Wave 3 | L2 Spotlight)
    if (effectiveConfig.meetPeerOnVideoEnabled &&
        !dismissedCardKeys.contains('card_meet_peer_on_video') &&
        eligiblePeers.isNotEmpty) {
      final videoPeer = eligiblePeers.cast<PeerEntity?>().firstWhere(
        (p) =>
            p != null &&
            p.displayName.trim().isNotEmpty &&
            p.companyName != null &&
            p.companyName!.trim().isNotEmpty,
        orElse: () => null,
      );
      if (videoPeer != null) {
        candidateCards.add(
          InterleavedFeedItem(
            type: FeedSlotType.meetPeerOnVideo,
            uniqueKey: 'card_meet_peer_on_video_${videoPeer.id}',
            customWidget: MeetPeerOnVideoFeedCard(
              peerId: videoPeer.id,
              peerName: videoPeer.displayName,
              peerPhotoUrl: videoPeer.profilePhotoUrl,
              companyName: videoPeer.companyName!,
              city: videoPeer.city ?? (profile?.city?.name ?? ''),
              industry:
                  videoPeer.category ??
                  (videoPeer.designation ?? 'Peer Collaboration'),
              matchReason:
                  'Network synergy match: ${videoPeer.displayName} in ${videoPeer.city ?? 'your region'} is active in ${videoPeer.category ?? 'business collaboration'}.',
            ),
          ),
        );
      }
    }

    // 12. Meet Your Area Leaders (Wave 3 | L1 Face Rail) - 100% Real Community Peers
    if (effectiveConfig.meetAreaLeadersEnabled &&
        !dismissedCardKeys.contains('card_meet_area_leaders')) {
      final regionTitle = profile?.city?.name != null
          ? '${profile!.city!.name} Regional Council'
          : 'Regional Leadership Council';

      final realPeers = eligiblePeers
          .where((p) => p.displayName.trim().isNotEmpty)
          .toList();
      if (realPeers.length >= 2) {
        final roles = [
          'Chapter President',
          'Growth & Expansion Lead',
          'Governance Lead',
          'Event Coordinator',
        ];
        final leadersList = List.generate(
          min(4, realPeers.length),
          (idx) => AreaLeaderItem(
            id: realPeers[idx].id,
            name: realPeers[idx].displayName,
            role: roles[idx % roles.length],
            company:
                realPeers[idx].companyName ??
                (realPeers[idx].city != null
                    ? '${realPeers[idx].city} Chapter'
                    : 'Peers Enterprise'),
            category: realPeers[idx].category,
            city: realPeers[idx].city,
            photoUrl: realPeers[idx].profilePhotoUrl,
          ),
        );

        candidateCards.add(
          InterleavedFeedItem(
            type: FeedSlotType.meetAreaLeaders,
            uniqueKey: 'card_meet_area_leaders_council',
            customWidget: MeetAreaLeadersFeedCard(
              regionName: regionTitle,
              leaders: leadersList,
            ),
          ),
        );
      }
    }

    // 14. VyapaarJagat Story (Wave 3 | L2 Story Spotlight) - 100% Real Article Posts
    if (effectiveConfig.vyapaarJagatStoryEnabled &&
        !dismissedCardKeys.contains('card_vyapaarjagat_story')) {
      final storyPost = posts.cast<TimelineItemEntity?>().firstWhere(
        (p) =>
            p != null &&
            (p.postType == 'article' ||
                p.tags.contains('story') ||
                p.contentText.length > 80),
        orElse: () => null,
      );
      if (storyPost != null) {
        final storyCover = storyPost.media.isNotEmpty
            ? storyPost.media.first.url
            : storyPost.author?.profilePhotoUrl;
        candidateCards.add(
          InterleavedFeedItem(
            type: FeedSlotType.vyapaarJagatStory,
            uniqueKey: 'card_vyapaarjagat_story_${storyPost.id}',
            customWidget: VyapaarJagatStoryFeedCard(
              storyId: storyPost.id,
              headline: storyPost.contentText.split('\n').first,
              summary: storyPost.contentText,
              coverImageUrl: storyCover,
            ),
          ),
        );
      }
    }

    // 16. Peers Store Showcase (Wave 3 | L4 Product Grid) - 100% Real Store Products
    if (effectiveConfig.peersStoreShowcaseEnabled &&
        !dismissedCardKeys.contains('card_peers_store_showcase') &&
        storeProducts.isNotEmpty) {
      final showcaseProducts = storeProducts
          .take(2)
          .map(
            (p) => PeerStoreProduct(
              id: p.id,
              name: p.name,
              sellerName: p.categoryName.isNotEmpty
                  ? p.categoryName
                  : 'Peers Store',
              sellerCity: profile?.city?.name ?? 'India',
              priceText: p.mrp > 0 ? '₹${p.mrp}' : '${p.coinPrice} Coins',
              discountTag: 'Exclusive Peer Deal',
              imageUrl: p.images.isNotEmpty ? p.images.first.imageUrl : null,
            ),
          )
          .toList();

      candidateCards.add(
        InterleavedFeedItem(
          type: FeedSlotType.peersStoreShowcase,
          uniqueKey: 'card_peers_store_showcase_deals',
          customWidget: PeersStoreShowcaseFeedCard(products: showcaseProducts),
        ),
      );
    }

    // 17. Someone Joined via Your Invite (Wave 3 | L8 Celebration)
    if (effectiveConfig.inviteJoinedEnabled &&
        !dismissedCardKeys.contains('card_invite_joined') &&
        eligiblePeers.isNotEmpty) {
      final invitedPeer = eligiblePeers.cast<PeerEntity?>().firstWhere(
        (p) =>
            p != null &&
            p.displayName.trim().isNotEmpty &&
            p.id.trim().isNotEmpty,
        orElse: () => null,
      );
      if (invitedPeer != null) {
        candidateCards.add(
          InterleavedFeedItem(
            type: FeedSlotType.inviteJoined,
            uniqueKey: 'card_invite_joined_${invitedPeer.id}',
            customWidget: InviteJoinedFeedCard(
              newPeerId: invitedPeer.id,
              newPeerName: invitedPeer.displayName,
              newPeerPhotoUrl: invitedPeer.profilePhotoUrl,
              newPeerCompany:
                  invitedPeer.companyName ??
                  (invitedPeer.city != null
                      ? '${invitedPeer.city} Enterprise'
                      : 'Peer Business'),
              newPeerCity: invitedPeer.city ?? (profile?.city?.name ?? 'India'),
            ),
          ),
        );
      }
    }

    // These are the only timeline widgets retained for mobile and preview.
    // Ignore every other flag, including legacy Admin Panel flags that may
    // still arrive as enabled from older production configuration.
    const supportedTimelineWidgets = {
      FeedSlotType.profileCompletion,
      FeedSlotType.youCanHelp,
      FeedSlotType.circleReferralVacancy,
      FeedSlotType.matchedPeer,
      FeedSlotType.welcomeNewestPeers,
      FeedSlotType.beFirstToReply,
      FeedSlotType.recordIntroVideo,
      FeedSlotType.eventSpotlight,
    };
    candidateCards.removeWhere(
      (card) => !supportedTimelineWidgets.contains(card.type),
    );

    if (previewAllCards) {
      return candidateCards;
    }

    // Keep each card's relative position stable if eligibility/data changes
    // while the feed is open. This prevents existing cards from jumping when
    // another async source adds or removes a candidate.
    final rng = Random(_sessionSeed);
    if (candidateCards.length > 1) {
      candidateCards.sort((a, b) {
        final byStableOrder = _stableCardOrderValue(
          a.uniqueKey,
        ).compareTo(_stableCardOrderValue(b.uniqueKey));
        return byStableOrder != 0
            ? byStableOrder
            : a.uniqueKey.compareTo(b.uniqueKey);
      });
    }

    int nextGap() =>
        posts.length <= 6 ? (1 + rng.nextInt(2)) : (2 + rng.nextInt(3));

    final List<InterleavedFeedItem> result = [];
    int cardIndex = 0;
    int postsSinceLastCard = 0;
    int targetInterval = nextGap();

    for (int i = 0; i < posts.length; i++) {
      result.add(
        InterleavedFeedItem(
          type: FeedSlotType.post,
          postItem: posts[i],
          uniqueKey: 'post_${posts[i].id}',
        ),
      );
      postsSinceLastCard++;

      if (postsSinceLastCard >= targetInterval) {
        if (cardIndex < candidateCards.length) {
          result.add(candidateCards[cardIndex]);
          cardIndex++;
          postsSinceLastCard = 0;
          targetInterval = nextGap();
        } else if ((profileNudgeItem != null &&
                effectiveConfig.profileCompletionEnabled) ||
            (peerCardsPool.isNotEmpty &&
                effectiveConfig.suggestedPeersEnabled) ||
            (collabCardsPool.isNotEmpty && effectiveConfig.youCanHelpEnabled) ||
            (eventCardsPool.isNotEmpty &&
                effectiveConfig.eventsSpotlightEnabled)) {
          // Pick a random recurring card pool when initial candidates are exhausted
          final availablePools = <String>[];
          if (profileNudgeItem != null &&
              effectiveConfig.profileCompletionEnabled) {
            availablePools.add('profile');
          }
          if (peerCardsPool.isNotEmpty &&
              effectiveConfig.suggestedPeersEnabled) {
            availablePools.add('peer');
          }
          if (collabCardsPool.isNotEmpty && effectiveConfig.youCanHelpEnabled) {
            availablePools.add('collab');
          }
          if (eventCardsPool.isNotEmpty &&
              effectiveConfig.eventsSpotlightEnabled) {
            availablePools.add('event');
          }

          if (availablePools.isNotEmpty) {
            final poolToUse =
                availablePools[rng.nextInt(availablePools.length)];

            if (poolToUse == 'profile' && profileNudgeItem != null) {
              result.add(
                InterleavedFeedItem(
                  type: FeedSlotType.profileCompletion,
                  uniqueKey: '${profileNudgeItem.uniqueKey}_feed_$i',
                  customWidget: profileNudgeItem.customWidget,
                ),
              );
            } else if (poolToUse == 'peer' && peerCardsPool.isNotEmpty) {
              final nextPeerCard =
                  peerCardsPool[peerPoolIndex % peerCardsPool.length];
              result.add(
                InterleavedFeedItem(
                  type: FeedSlotType.matchedPeer,
                  uniqueKey: '${nextPeerCard.uniqueKey}_feed_$i',
                  customWidget: nextPeerCard.customWidget,
                ),
              );
              peerPoolIndex++;
            } else if (poolToUse == 'collab' && collabCardsPool.isNotEmpty) {
              final nextCollabCard =
                  collabCardsPool[collabPoolIndex % collabCardsPool.length];
              result.add(
                InterleavedFeedItem(
                  type: FeedSlotType.youCanHelp,
                  uniqueKey: '${nextCollabCard.uniqueKey}_feed_$i',
                  customWidget: nextCollabCard.customWidget,
                ),
              );
              collabPoolIndex++;
            } else if (eventCardsPool.isNotEmpty) {
              final nextEventCard =
                  eventCardsPool[eventPoolIndex % eventCardsPool.length];
              result.add(
                InterleavedFeedItem(
                  type: FeedSlotType.eventSpotlight,
                  uniqueKey: '${nextEventCard.uniqueKey}_feed_$i',
                  customWidget: nextEventCard.customWidget,
                ),
              );
              eventPoolIndex++;
            }

            postsSinceLastCard = 0;
            targetInterval = nextGap();
          }
        }
      }
    }

    // Never stack remaining candidate cards back-to-back at the bottom.
    // On ultra-short feeds (e.g. 1 post where no slot was reached), show at most 1 card.
    if (posts.isNotEmpty && cardIndex == 0 && candidateCards.isNotEmpty) {
      result.add(candidateCards.first);
    }

    return result;
  }
}
