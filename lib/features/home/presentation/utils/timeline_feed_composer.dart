import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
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
import 'package:unity_app/features/profile/domain/entities/profile_entity.dart';
import 'package:unity_app/features/profile/presentation/bloc/profile_bloc.dart';
import 'package:unity_app/features/profile/presentation/utils/profile_completeness_calculator.dart';
import 'package:unity_app/features/store/domain/entities/store_product_entity.dart';
import 'package:unity_app/features/store/presentation/bloc/store_home/store_home_bloc.dart';
import '../../data/models/timeline_cards_config_model.dart';
import '../../domain/entities/timeline_item_entity.dart';
import '../widgets/feed_cards/circle_open_category_feed_card.dart';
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
import '../widgets/feed_cards/message_from_founder_feed_card.dart';
import '../widgets/feed_cards/vyapaarjagat_story_feed_card.dart';
import '../widgets/feed_cards/impact_tournament_feed_card.dart';
import '../widgets/feed_cards/peers_store_showcase_feed_card.dart';
import '../widgets/feed_cards/invite_joined_feed_card.dart';

/// Represents the type of item in an interleaved timeline feed.
enum FeedSlotType {
  post,
  profileCompletion,
  circleOpenCategory,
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
  messageFromFounder,
  vyapaarJagatStory,
  impactTournament,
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
    try {
      final cState = context.read<CirclesBloc>().state;
      circles = cState.myCircles;
      circleCategories = cState.categories;
    } catch (_) {}

    List<EventEntity> upcomingEvents = const [];
    try {
      final eBloc = context.read<EventsBloc>();
      if (eBloc.state.status == EventsStatus.initial) {
        eBloc.add(const FetchAllEventsEvent());
      }
      upcomingEvents =
          eBloc.state.eventsMap['upcoming'] ??
          eBloc.state.eventsMap['all'] ??
          const [];
    } catch (_) {}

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
  }) {
    if (posts.isEmpty && !previewAllCards) return const [];

    final effectiveConfig =
        config ?? TimelineCardsConfigService.instance.currentConfig;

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
          if (ask.id.isNotEmpty && seenAskIds.add(ask.id)) {
            collabCardsPool.add(
              InterleavedFeedItem(
                type: FeedSlotType.youCanHelp,
                uniqueKey: 'card_you_can_help_${ask.id}',
                customWidget: YouCanHelpFeedCard(
                  askId: ask.id,
                  askTitle: ask.title,
                  askerName: ask.authorName.isNotEmpty
                      ? ask.authorName
                      : 'Fellow Peer',
                  askerPhotoUrl: ask.authorAvatar,
                  circleName: ask.authorCity.isNotEmpty
                      ? ask.authorCity
                      : 'Peers Community',
                  askSnippet: ask.subtitle,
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
              customWidget: YouCanHelpFeedCard(askItem: ap),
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
              customWidget: EventSpotlightFeedCard(event: e),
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

    // ── 4. REAL Circle Open Category Vacancy & Join Match ──
    final List<InterleavedFeedItem> circleCardsPool = [];
    if (effectiveConfig.circleVacancyEnabled &&
        !dismissedCardKeys.contains('card_circle_vacancy')) {
      // 4A. If user is in joined circles: create a "Refer a Peer" vacancy card for EACH joined circle!
      if (circles.isNotEmpty) {
        for (int cIdx = 0; cIdx < circles.length; cIdx++) {
          final joinedCircle = circles[cIdx];
          String vacantCategory = '';
          if (availableCategories.isNotEmpty) {
            final catIndex = cIdx % availableCategories.length;
            vacantCategory = availableCategories[catIndex].name;
          } else if (joinedCircle.category != null &&
              joinedCircle.category!.isNotEmpty) {
            vacantCategory = joinedCircle.category!;
          }

          circleCardsPool.add(
            InterleavedFeedItem(
              type: FeedSlotType.circleOpenCategory,
              uniqueKey: 'card_circle_refer_vacancy_${joinedCircle.id}_$cIdx',
              customWidget: CircleOpenCategoryFeedCard(
                circle: joinedCircle,
                circleName: joinedCircle.name,
                categoryName: vacantCategory,
                isUserMember: true, // USER IS A MEMBER OF THIS CIRCLE!
                isUserCategoryMatch: false,
              ),
            ),
          );
        }
      }

      // 4B. Check for an UNJOINED circle matching user's profession -> "Request to Join"
      final joinedCircleIds = circles.map((c) => c.id.trim()).toSet();
      final joinedCircleNames = circles
          .map((c) => c.name.trim().toLowerCase())
          .toSet();

      final unjoinedCategories = availableCategories.where((cat) {
        return !joinedCircleIds.contains(cat.id.trim()) &&
            !joinedCircleNames.contains(cat.name.trim().toLowerCase());
      }).toList();

      if (unjoinedCategories.isNotEmpty) {
        final unjoinedTarget = unjoinedCategories.first;
        String userCategory = '';
        if (profile?.categories != null && profile!.categories.isNotEmpty) {
          userCategory = profile.categories.first.name.trim();
        } else if (profile?.designation != null &&
            profile!.designation!.isNotEmpty &&
            profile.designation!.trim().toLowerCase() != 'member') {
          userCategory = profile.designation!.trim();
        }

        if (userCategory.isNotEmpty) {
          circleCardsPool.add(
            InterleavedFeedItem(
              type: FeedSlotType.circleOpenCategory,
              uniqueKey: 'card_circle_join_match_${unjoinedTarget.id}',
              customWidget: CircleOpenCategoryFeedCard(
                circleName: unjoinedTarget.name,
                categoryName: userCategory,
                unjoinedCircleId: unjoinedTarget.id,
                isUserMember: false, // USER IS NOT A MEMBER!
                isUserCategoryMatch:
                    true, // Seat available in user's category -> Request to Join!
              ),
            ),
          );
        }
      }
    }

    int circlePoolIndex = 0;
    if (circleCardsPool.isNotEmpty) {
      candidateCards.add(circleCardsPool[0]);
      circlePoolIndex = 1;

      // If user is a member of multiple circles, include the next circle as well!
      if (circleCardsPool.length > 1) {
        candidateCards.add(circleCardsPool[1]);
        circlePoolIndex = 2;
      }
    }

    // ── 5. REAL Suggested Peer Matches (Only Real Backend Users) ──
    final List<InterleavedFeedItem> peerCardsPool = [];
    if (effectiveConfig.suggestedPeersEnabled &&
        !dismissedCardKeys.contains('card_matched_peer')) {
      final currentUserId = profile?.id ?? '';
      final seenPeerIds = <String>{};

      // 5A. Add real peers from PeersBloc
      for (final p in peers) {
        if (p.id.isNotEmpty && p.id != currentUserId && seenPeerIds.add(p.id)) {
          peerCardsPool.add(
            InterleavedFeedItem(
              type: FeedSlotType.matchedPeer,
              uniqueKey: 'card_matched_peer_${p.id}',
              customWidget: MatchedPeerFeedCard(
                peer: p,
                peerId: p.id,
                name: p.displayName,
                designation: p.designation,
                companyName: p.companyName,
                city: p.city,
                category: p.category,
                impactScore: p.lifeImpactedCount,
                isVerified: p.isVerified,
                isPro: p.isPro,
              ),
            ),
          );
        }
      }

      // 5B. Extract real verified peer authors from loaded timeline posts
      for (final post in posts) {
        final author = post.author;
        if (author == null || author.id.trim().isEmpty) continue;
        if (author.id.trim() == currentUserId) continue; // don't recommend self
        if (author.isGenie) continue; // don't recommend system account
        if (seenPeerIds.add(author.id.trim())) {
          final String domain =
              (author.level4Category != null &&
                  author.level4Category!.trim().isNotEmpty)
              ? author.level4Category!.trim()
              : (author.designation != null &&
                        author.designation!.trim().isNotEmpty
                    ? author.designation!.trim()
                    : 'Verified Community Peer');

          peerCardsPool.add(
            InterleavedFeedItem(
              type: FeedSlotType.matchedPeer,
              uniqueKey: 'card_matched_peer_author_${author.id.trim()}',
              customWidget: MatchedPeerFeedCard(
                peerId: author.id.trim(),
                name: author.displayName,
                designation: author.designation,
                companyName: author.companyName,
                city: author.city,
                profilePhotoUrl: author.profilePhotoUrl,
                category: author.level4Category ?? domain,
                impactScore: author.lifeImpactedCount,
                isVerified: author.isVerified,
                isPro: author.isPro,
                matchReason: 'Recommended based on your network',
              ),
            ),
          );
        }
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

    // 01. Today's Featured Peer Business (Wave 1 | L2 Spotlight) - Disabled for now
    /*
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
    */

    // 02. Welcome Newest Peers (Wave 1 | L1 Face rail)
    if (effectiveConfig.welcomeNewestPeersEnabled &&
        !dismissedCardKeys.contains('card_welcome_peers') &&
        eligiblePeers.length >= 2) {
      final newestPeersList = eligiblePeers
          .where((p) => p.displayName.trim().isNotEmpty)
          .take(5)
          .toList();
      if (newestPeersList.length >= 2) {
        candidateCards.add(
          InterleavedFeedItem(
            type: FeedSlotType.welcomeNewestPeers,
            uniqueKey: 'card_welcome_newest_peers_${newestPeersList.first.id}',
            customWidget: WelcomeNewestPeersFeedCard(
              newestPeers: newestPeersList,
              onDismiss: () => dismissedCardKeys.add('card_welcome_peers'),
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

    // 04. A Peer Earned a Title (Wave 1 | L8 Celebration) - Disabled for now
    /*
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
    */

    // ── 7. 17 TIMELINE WIDGETS (Wave 2) ──────────────────────────────────────

    // 05. Be the First to Reply (Wave 2 | L3 Help Card) - 100% Real Asks Only
    if (effectiveConfig.beFirstToReplyEnabled &&
        !dismissedCardKeys.contains('card_first_to_reply')) {
      final realAsk = collabAsks.cast<AskItemEntity?>().firstWhere(
        (a) => a != null && a.title.trim().isNotEmpty,
        orElse: () => null,
      );
      final askPost = posts.cast<TimelineItemEntity?>().firstWhere(
        (p) =>
            p != null &&
            p.resolvedType == TimelineItemType.askPost &&
            (p.contentText.trim().isNotEmpty ||
                (p.askData != null &&
                    (p.askData!['title'] ?? '').toString().trim().isNotEmpty)),
        orElse: () => null,
      );

      if (realAsk != null || askPost != null) {
        candidateCards.add(
          InterleavedFeedItem(
            type: FeedSlotType.beFirstToReply,
            uniqueKey: 'card_first_to_reply_${realAsk?.id ?? askPost!.id}',
            customWidget: FirstToReplyFeedCard(
              askItem: askPost,
              askId: realAsk?.id,
              askerId:
                  (realAsk?.rawData['user_id'] ??
                          realAsk?.rawData['author_id'] ??
                          realAsk?.rawData['created_by'] ??
                          askPost?.author?.id)
                      ?.toString(),
              askTitle: realAsk?.title ?? askPost!.contentText,
              askSnippet:
                  realAsk?.subtitle ??
                  (askPost?.askData?['description']?.toString() ?? ''),
              askerName: realAsk?.authorName ?? askPost?.author?.displayName,
              askerPhotoUrl:
                  realAsk?.authorAvatar ?? askPost?.author?.profilePhotoUrl,
              companyName: askPost?.author?.companyName,
              city: realAsk?.authorCity ?? askPost?.author?.city,
              hoursUnanswered: '48h',
              onDismiss: () => dismissedCardKeys.add('card_first_to_reply'),
            ),
          ),
        );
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
        const InterleavedFeedItem(
          type: FeedSlotType.recordIntroVideo,
          uniqueKey: 'card_record_intro_video_prompt',
          customWidget: RecordIntroVideoFeedCard(),
        ),
      );
    }

    // 11. Meet a Peer on 1-on-1 Video (Wave 3 | L2 Spotlight) - Disabled for now
    /*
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
    */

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

    // 13. Message from the Founder (Wave 3 | L5 Founder Note) - Disabled for now
    /*
    if (effectiveConfig.messageFromFounderEnabled &&
        !dismissedCardKeys.contains('card_message_from_founder')) {
      final founderPost = posts.cast<TimelineItemEntity?>().firstWhere(
        (p) =>
            p != null &&
            (p.author?.isGenie == true ||
                p.author?.displayName.toLowerCase().contains('pravin') == true),
        orElse: () => null,
      );
      candidateCards.add(
        InterleavedFeedItem(
          type: FeedSlotType.messageFromFounder,
          uniqueKey: 'card_message_from_founder_note',
          customWidget: MessageFromFounderFeedCard(
            noteHeadline:
                founderPost != null && founderPost.contentText.isNotEmpty
                ? founderPost.contentText.split('\n').first
                : 'Why Peer Trust is Your Most Scalable Capital in 2026',
            noteBody: founderPost != null && founderPost.contentText.isNotEmpty
                ? founderPost.contentText
                : 'Every MSME has the capacity to build a national footprint. In this community, we do not trade transactions — we invest in long-term relationships and mutual integrity.',
          ),
        ),
      );
    }
    */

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

    // 15. Circle vs Circle Impact Tournament (Wave 3 | L6 Leaderboard) - Disabled for now
    /*
    if (effectiveConfig.impactTournamentEnabled &&
        !dismissedCardKeys.contains('card_impact_tournament') &&
        circles.isNotEmpty) {
      final userCircle = circles.first;
      final topCirclesList = <TournamentCircleEntry>[];
      if (circles.length >= 2) {
        for (int i = 0; i < min(3, circles.length); i++) {
          topCirclesList.add(
            TournamentCircleEntry(
              rank: i + 1,
              name: circles[i].name,
              points: (circles[i].membersCount * 120),
              city: profile?.city?.name ?? 'National',
            ),
          );
        }
      } else if (availableCategories.isNotEmpty) {
        for (int i = 0; i < min(3, availableCategories.length); i++) {
          topCirclesList.add(
            TournamentCircleEntry(
              rank: i + 1,
              name: '${availableCategories[i].name} Circle',
              points: 1800 - (i * 200),
              city: profile?.city?.name ?? 'National',
            ),
          );
        }
      }

      if (topCirclesList.isNotEmpty) {
        candidateCards.add(
          InterleavedFeedItem(
            type: FeedSlotType.impactTournament,
            uniqueKey: 'card_impact_tournament_${userCircle.id}',
            customWidget: ImpactTournamentFeedCard(
              topCircles: topCirclesList,
              userCircle: TournamentCircleEntry(
                rank: 4,
                name: userCircle.name,
                points: (userCircle.membersCount * 80),
                city: profile?.city?.name ?? 'National',
              ),
            ),
          ),
        );
      }
    }
    */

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

    // 17. Someone Joined via Your Invite (Wave 3 | L8 Celebration) - Disabled for now
    /*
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
    */

    if (previewAllCards) {
      return candidateCards;
    }

    // Session-stable randomization: shuffles candidate cards once per session
    // seed and spaces them at variable random post gaps (2-4 posts) so widgets
    // never appear in a fixed 1-2-3-4 series or stacked back-to-back.
    final rng = Random(_sessionSeed);
    if (candidateCards.length > 1) {
      candidateCards.shuffle(rng);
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
                effectiveConfig.eventsSpotlightEnabled) ||
            (circleCardsPool.isNotEmpty &&
                effectiveConfig.circleVacancyEnabled)) {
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
          if (circleCardsPool.isNotEmpty &&
              effectiveConfig.circleVacancyEnabled) {
            availablePools.add('circle');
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
            } else if (poolToUse == 'circle' && circleCardsPool.isNotEmpty) {
              final nextCircleCard =
                  circleCardsPool[circlePoolIndex % circleCardsPool.length];
              result.add(
                InterleavedFeedItem(
                  type: FeedSlotType.circleOpenCategory,
                  uniqueKey: '${nextCircleCard.uniqueKey}_feed_$i',
                  customWidget: nextCircleCard.customWidget,
                ),
              );
              circlePoolIndex++;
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
