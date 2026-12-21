import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../../../membership/presentation/widgets/offer_nudge.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity_app/core/router/app_router.dart';
import '../../../../core/services/living_app_config_service.dart';
import '../../../../core/utils/first_registration_paywall_manager.dart';
import '../../../../core/widgets/living_rotating_banner.dart';
import '../../../peers/presentation/bloc/peers_bloc.dart';
import '../../../peers/presentation/bloc/peers_event.dart';
import '../../../profile/presentation/bloc/profile_bloc.dart';
import '../widgets/complete_business_profile_prompt.dart';
import '../widgets/complete_contact_prompt.dart';
import '../../../profile/presentation/bloc/profile_event.dart';
import '../../../profile/presentation/bloc/profile_state.dart';
import '../../../circles/presentation/bloc/circles_bloc.dart';
import '../../../circles/presentation/bloc/circles_event.dart';
import '../../../circles/presentation/bloc/circles_state.dart';
import '../../../events/data/services/event_popup_service.dart';
import '../../../events/domain/entities/event_entity.dart';
import '../../../events/presentation/bloc/events_bloc.dart';
import '../../../events/presentation/bloc/events_state.dart';
import '../../../events/presentation/widgets/speed_networking_banner_card.dart';
import '../widgets/home_add_widget_card.dart';
import '../widgets/home_tools_section.dart';
import '../../../highlights/presentation/bloc/highlights_bloc.dart';
import '../../../highlights/presentation/bloc/highlights_event.dart';
import '../../../highlights/presentation/bloc/highlights_state.dart';
import '../../../membership/presentation/bloc/autopay_bloc.dart';
import '../../../membership/presentation/bloc/autopay_event.dart';
import '../../../shorts/presentation/screens/shorts_screen.dart';
import '../../../peers/presentation/screens/my_peers_screen.dart';
import '../../../circles/presentation/screens/circles_screen.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../auth/presentation/bloc/auth_state.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../../../../core/cache/app_cache_keys.dart';
import '../../../../core/services/deep_link_service.dart';
import '../../../../core/services/push_notification_service.dart';
import '../../../../core/theme/app_color.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/app_common_bar.dart';
import '../../../../core/widgets/app_gradient_background.dart';
import '../../../../core/widgets/app_snack_bar.dart';
import '../../../../core/widgets/responsive_container.dart';
import '../../../../core/widgets/app_error_view.dart';
import '../../../../core/widgets/offline_prompt_dialog.dart';
import '../../../../core/widgets/app_highlight_wrapper.dart';
import '../../domain/entities/timeline_item_entity.dart';
import '../../data/models/timeline_cards_config_model.dart';
import '../bloc/home_bloc.dart';
import '../bloc/home_event.dart';
import '../bloc/home_state.dart';
import '../../../../core/services/app_navigation_service.dart';
import '../widgets/home_bottom_nav_bar.dart';
import '../widgets/home_brand_partners_section.dart';
import '../widgets/home_directory_cards_section.dart';
import '../widgets/home_metric_cards.dart';
import '../widgets/home_quick_actions.dart';
import '../widgets/home_create_speed_dial.dart';
import '../widgets/home_skeleton_loader.dart';
import '../widgets/home_timeline_header.dart';
import '../widgets/timeline_card.dart';
import '../utils/timeline_post_sync_helper.dart';
import '../utils/timeline_feed_composer.dart';
import '../../../asks/presentation/widgets/home_ask_flows_section.dart';
// import '../../../asks/presentation/widgets/ask_flow_selection_overlay.dart';
import '../../../speed_networking/presentation/widgets/speed_collaboration_promo_overlay.dart';
import '../../../asks/presentation/bloc/ask_flows_bloc.dart';
import '../../../asks/presentation/bloc/ask_flows_event.dart';
import '../../../asks/presentation/bloc/ask_flows_state.dart';
import '../../../referrals/presentation/widgets/referral_floating_badge.dart';
import '../../../referrals/presentation/widgets/referral_promotional_feed_card.dart';
import '../../../referrals/presentation/screens/polaroid_refer_and_earn_screen.dart';
import '../../../../core/models/referral_campaign_config.dart';
import '../../../ai_chatbot/presentation/bloc/ai_chatbot_bloc.dart';
import '../../../ai_chatbot/presentation/bloc/ai_chatbot_event.dart';
import '../../../ai_chatbot/presentation/widgets/ai_chatbot_floating_button.dart';
import '../../../ai_chatbot/presentation/widgets/ai_chatbot_home_banner.dart';
import '../../../maintenance/presentation/widgets/scheduled_maintenance_banner.dart';
import '../../../maintenance/services/maintenance_service.dart';
import '../../../notifications/presentation/bloc/notifications_bloc.dart';
import '../../../chat/presentation/bloc/chat_list/chat_list_bloc.dart';
import '../../../chat/presentation/bloc/chat_list/chat_list_event.dart';
import '../../../notifications/presentation/bloc/notifications_event.dart';
import '../../../speed_networking/services/speed_collaboration_live_notification_service.dart';

class HomeScreen extends StatefulWidget {
  final String? highlightPostId;

  const HomeScreen({super.key, this.highlightPostId});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with WidgetsBindingObserver, SingleTickerProviderStateMixin {
  final ScrollController _scrollController = ScrollController();
  final TextEditingController _searchController = TextEditingController();
  final PageController _pageController = PageController();
  final GlobalKey<ShortsScreenState> _shortsScreenKey =
      GlobalKey<ShortsScreenState>();
  final GlobalKey<SpeedNetworkingBannerCardState> _speedNetworkingKey =
      GlobalKey<SpeedNetworkingBannerCardState>();
  final Map<String, GlobalKey> _postKeys = {};
  Timer? _debounceTimer;
  Timer? _floatingBadgeTimer;
  Timer? _autoOpenBadgeTimer;
  Timer? _timelineConfigPollTimer;
  ReferralCampaignConfig? _referralConfig;
  bool _showReferralBadge = false;
  int _referralLoadId = 0;
  // Floating buttons slide away while scrolling down the feed so they don't
  // cover post actions, and come back on scroll up or near the top.
  // Bottom nav + floating buttons hide on scroll down, return on scroll up.
  // 0 = app bar, bottom nav and buttons fully shown, 1 = fully hidden.
  // It follows the finger while scrolling and snaps on release. It drives
  // transforms only (no setState, no relayout), so scrolling stays smooth.
  late final AnimationController _barsHide;
  static const double _barHeight = kToolbarHeight + 1;
  int _currentNavIndex = 0;
  bool _isSearching = false;
  bool _hasScrolledToTarget = false;
  String? _activeHighlightPostId;
  DateTime? _lastBackPressTime;

  final TimelineFeedComposer _feedComposer = TimelineFeedComposer();
  final Set<String> _dismissedFeedCardKeys = {};
  List<TimelineItemEntity>? _lastFeedItems;
  List<EventEntity>? _lastUpcomingEvents;
  List<InterleavedFeedItem> _composedFeed = [];

  List<InterleavedFeedItem> _getComposedFeed(List<TimelineItemEntity> posts) {
    final upcomingEvents = context.read<EventsBloc>().state.upcomingEvents;
    if (!listEquals(_lastFeedItems, posts) ||
        !listEquals(_lastUpcomingEvents, upcomingEvents)) {
      _lastFeedItems = List.from(posts);
      _lastUpcomingEvents = List.from(upcomingEvents);

      _composedFeed = _feedComposer.composeFeedFromContext(
        context,
        posts: posts,
        dismissedCardKeys: _dismissedFeedCardKeys,
      );
    }
    return _composedFeed;
  }

  bool _hasQueuedOrDeepLinkEvent = false;

  bool get _shouldSuppressStartupFlows =>
      _hasQueuedOrDeepLinkEvent ||
      DeepLinkService.instance.shouldSuppressStartupPopups ||
      PushNotificationService.instance.hasPendingNotification ||
      (widget.highlightPostId != null &&
          widget.highlightPostId!.trim().isNotEmpty);

  void _onDeepLinkActivated() {
    if (!mounted || !DeepLinkService.instance.shouldSuppressStartupPopups) {
      return;
    }
    _hasQueuedOrDeepLinkEvent = true;
    _floatingBadgeTimer?.cancel();
    _autoOpenBadgeTimer?.cancel();
    if (_showReferralBadge) {
      setState(() => _showReferralBadge = false);
    }
  }

  static const _tabTitles = [
    'Home',
    'Peers',
    'Highlights',
    'Circles',
    'Shorts',
  ];

  @override
  void initState() {
    super.initState();
    _barsHide = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 220),
    );
    _activeHighlightPostId = widget.highlightPostId;
    if (DeepLinkService.instance.shouldSuppressStartupPopups) {
      _hasQueuedOrDeepLinkEvent = true;
    }
    DeepLinkService.instance.deepLinkActiveNotifier.addListener(
      _onDeepLinkActivated,
    );
    _scrollController.addListener(_onScroll);

    // Guard: Do not fetch protected data if user is not authenticated
    final authState = context.read<AuthBloc>().state;
    bool isAuthed =
        authState is AuthAuthenticated || authState is AuthVerifySuccess;
    if (!isAuthed) {
      try {
        if (Hive.isBoxOpen(AppCacheBoxes.authBox)) {
          final token = Hive.box(
            AppCacheBoxes.authBox,
          ).get(AppCacheKeys.authToken);
          if (token != null && token.toString().trim().isNotEmpty) {
            isAuthed = true;
          }
        }
      } catch (_) {}
    }

    if (!isAuthed) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          Navigator.of(context).pushReplacementNamed(AppRoutes.welcome);
        }
      });
      return;
    }

    // Initial fetch for Home feed & Ask flows
    try {
      context.read<AutoPayBloc>().add(const AutoPayLoadRequested(silent: true));
    } catch (_) {}
    final homeBloc = context.read<HomeBloc>();
    if (homeBloc.state.status == HomeFeedStatus.initial) {
      homeBloc.add(const HomeFeedFetchRequested());
    }
    final circlesBloc = context.read<CirclesBloc>();
    if (circlesBloc.state.status == CirclesStatus.initial) {
      circlesBloc.add(const CirclesFetchRequested());
    }
    AppNavigationService.instance.registerTabSwitcher(_onSwitchTabFromService);
    final askFlowsBloc = context.read<AskFlowsBloc>();
    if (askFlowsBloc.state.status == AskFlowsStatus.initial ||
        askFlowsBloc.state.flows.isEmpty) {
      askFlowsBloc.add(const AskFlowsFetchRequested());
    }
    final peersBloc = context.read<PeersBloc>();
    if (peersBloc.state.allPeers.isEmpty) {
      peersBloc.add(const PeersFetchRequested());
    }
    // The chat badge in the app bar needs the unread count from the start, not
    // only after the Messages screen has been opened once.
    context.read<ChatListBloc>().add(const RefreshChatListEvent());

    _loadReferralConfig();
    WidgetsBinding.instance.addObserver(this);
    TimelineCardsConfigService.instance.configNotifier.addListener(
      _onTimelineCardsConfigChanged,
    );
    _loadTimelineCardsConfig(forceRefresh: false);
    LivingAppConfigService.instance.fetchConfig();

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await _handleStartupFlows();
    });
  }

  Future<bool> _checkIncompleteProfileOnStartup() async {
    if (!mounted || _shouldSuppressStartupFlows) return false;
    var shownAny = false;
    try {
      final bloc = context.read<ProfileBloc>();
      var profile = bloc.state.profile;
      if (profile == null) {
        bloc.add(const ProfileFetchRequested());
        profile = await bloc.stream
            .map((s) => s.profile)
            .firstWhere((p) => p != null)
            .timeout(const Duration(seconds: 4));
      }

      if (profile != null &&
          CompleteBusinessProfilePrompt.isIncomplete(profile)) {
        if (!mounted) return false;
        shownAny = await CompleteBusinessProfilePrompt.maybeShow(context);
      }

      // Then ask for whichever contact (phone / email) is still unverified.
      if (mounted) {
        final shownContact = await CompleteContactPrompt.maybeShow(context);
        shownAny = shownAny || shownContact;
      }
      if (shownAny) {
        _hasQueuedOrDeepLinkEvent = true;
        _floatingBadgeTimer?.cancel();
        _autoOpenBadgeTimer?.cancel();
        return true;
      }
    } catch (_) {}
    return false;
  }

  Future<void> _handleStartupFlows() async {
    // 0. New user just registered: show the one-time paywall FIRST (offer flow
    // when an offer exists, regular plans otherwise). Closable.
    if (mounted && ModalRoute.of(context)?.isCurrent == true) {
      final shouldShowPaywall =
          await FirstRegistrationPaywallManager.shouldPresentPaywall(context);
      if (shouldShowPaywall && mounted) {
        await FirstRegistrationPaywallManager.markPaywallPresented(context);
        if (mounted) {
          // The entry gate shows the offer flow when an offer is available,
          // otherwise the regular plans paywall.
          await Navigator.of(context).pushNamed(AppRoutes.membershipPaywall);
          if (!mounted) return;
        }
      }
    }

    // 0b. If user left registration in the middle, navigate to Profile and stop
    final isIncomplete = await _checkIncompleteProfileOnStartup();
    if (isIncomplete) return;

    // 1. Dispatch pending push notification or deep link routes
    final hasPendingEvent = await DeepLinkService.instance
        .hasPendingQueuedEvent();
    if (!mounted) return;
    if (hasPendingEvent ||
        DeepLinkService.instance.hasPendingDeepLink ||
        DeepLinkService.instance.shouldSuppressStartupPopups) {
      _hasQueuedOrDeepLinkEvent = true;
    }
    final suppressBeforeReady = _shouldSuppressStartupFlows;
    PushNotificationService.instance.onAppReadyForNavigation();
    DeepLinkService.instance.onAppReadyForNavigation();
    DeepLinkService.instance.checkAndDispatchPendingEvent(context);

    if (suppressBeforeReady || _shouldSuppressStartupFlows) {
      return;
    }

    // 2. Ask Flows overlay commented out; replaced by weekly Speed Networking promo overlay
    // if (!AskFlowSelectionOverlay.hasShownInSession) {
    //   await Future.delayed(const Duration(milliseconds: 500));
    //   if (!mounted ||
    //       _shouldSuppressStartupFlows ||
    //       ModalRoute.of(context)?.isCurrent != true) {
    //     return;
    //   }
    //   AskFlowSelectionOverlay.hasShownInSession = true;
    //   await AskFlowSelectionOverlay.show(context);
    // }

    // 2. Speed Networking promo + upcoming session overlay
    if (!SpeedCollaborationPromoOverlay.hasShownInSession) {
      await Future.delayed(const Duration(milliseconds: 500));
      if (!mounted ||
          _shouldSuppressStartupFlows ||
          ModalRoute.of(context)?.isCurrent != true) {
        return;
      }
      SpeedCollaborationPromoOverlay.hasShownInSession = true;
      if (await SpeedCollaborationPromoOverlay.claimDailySlot() && mounted) {
        await SpeedCollaborationPromoOverlay.show(context);
      }
    }

    if (!mounted || _shouldSuppressStartupFlows) return;

    // 3. Event popup: show if available and AWAIT until user closes it!
    await Future.delayed(const Duration(milliseconds: 400));
    if (!mounted ||
        _shouldSuppressStartupFlows ||
        ModalRoute.of(context)?.isCurrent != true) {
      return;
    }
    await EventPopupService.instance.showEventPopupIfAvailable(context);

    // 4. Occasional reminder about the user's offer (cooldown + once/session).
    if (!mounted ||
        _shouldSuppressStartupFlows ||
        ModalRoute.of(context)?.isCurrent != true) {
      return;
    }
    await OfferNudgeService.maybeShowSheet(context);
  }

  Future<void> _loadReferralConfig() async {
    final loadId = ++_referralLoadId;
    _floatingBadgeTimer?.cancel();
    _autoOpenBadgeTimer?.cancel();
    if (_showReferralBadge) {
      setState(() => _showReferralBadge = false);
    }
    try {
      final config = await ReferralCampaignService.fetchConfig(
        forceRefresh: true,
      );
      if (!mounted || loadId != _referralLoadId) return;
      setState(() => _referralConfig = config);

      final hasPendingEvent = await DeepLinkService.instance
          .hasPendingQueuedEvent();
      if (!mounted || loadId != _referralLoadId) return;
      final isDeepLinking = _shouldSuppressStartupFlows || hasPendingEvent;

      if (config.showFloatingBadge && !isDeepLinking) {
        _floatingBadgeTimer?.cancel();
        _floatingBadgeTimer = Timer(
          Duration(seconds: config.floatingBadgeDelaySeconds),
          () {
            if (mounted && !_shouldSuppressStartupFlows) {
              setState(() => _showReferralBadge = true);
            }
          },
        );
      }

      if (config.autoOpenBadgeScreen && !isDeepLinking) {
        _autoOpenBadgeTimer?.cancel();
        _autoOpenBadgeTimer = Timer(
          Duration(seconds: config.autoOpenDelaySeconds),
          () {
            if (mounted &&
                !_shouldSuppressStartupFlows &&
                ModalRoute.of(context)?.isCurrent == true) {
              _openReferralBadgeScreen(config);
            }
          },
        );
      }
    } catch (e) {
      debugPrint("Failed to load referral config: $e");
    }
  }

  Future<void> _loadTimelineCardsConfig({bool forceRefresh = false}) async {
    try {
      final oldConfig = TimelineCardsConfigService.instance.currentConfig;
      final newConfig = await TimelineCardsConfigService.instance.fetchConfig(
        forceRefresh: forceRefresh,
      );
      LivingAppConfigService.instance.fetchConfig(forceRefresh: forceRefresh);
      if (mounted && oldConfig != newConfig) {
        _lastFeedItems = null;
        setState(() {});
      }
    } catch (e) {
      debugPrint("Failed to load timeline cards config: $e");
    }
  }

  void _onTimelineCardsConfigChanged() {
    if (mounted) {
      setState(() {
        _lastFeedItems = null;
      });
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _loadTimelineCardsConfig(forceRefresh: true);
      if (mounted) {
        context.read<NotificationsBloc>().add(
          const NotificationsRefreshRequested(),
        );
        context.read<ChatListBloc>().add(const RefreshChatListEvent());
        try {
          context.read<AutoPayBloc>().add(
            const AutoPayLoadRequested(silent: true),
          );
        } catch (_) {}
      }
    }
  }

  void _openReferralBadgeScreen(ReferralCampaignConfig config) {
    if (!mounted ||
        ModalRoute.of(context)?.isCurrent != true ||
        _shouldSuppressStartupFlows) {
      return;
    }
    final profile = context.read<ProfileBloc>().state.profile;
    Navigator.of(context).push(
      PageRouteBuilder(
        pageBuilder: (context, animation, secondaryAnimation) =>
            PolaroidReferAndEarnScreen(
              referralCode: profile?.referralCode,
              userName: profile?.displayName ?? profile?.firstName,
              userImageUrl: profile?.profilePhotoUrl,
              rewardTitle: config.rewardTitle,
              rewardSubtitle: config.rewardSubtitle,
              rewardImageUrl: config.rewardImageUrl,
            ),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          return FadeTransition(
            opacity: CurvedAnimation(
              parent: animation,
              curve: Curves.easeOutCubic,
            ),
            child: ScaleTransition(
              scale: Tween<double>(begin: 0.92, end: 1.0).animate(
                CurvedAnimation(parent: animation, curve: Curves.easeOutCubic),
              ),
              child: child,
            ),
          );
        },
        transitionDuration: const Duration(milliseconds: 350),
      ),
    );
  }

  @override
  void didUpdateWidget(covariant HomeScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.highlightPostId != oldWidget.highlightPostId) {
      setState(() {
        _activeHighlightPostId = widget.highlightPostId;
        _hasScrolledToTarget = false;
      });
    }
  }

  void _checkAndScrollToHighlightPost(
    List<TimelineItemEntity> items, {
    int attempt = 0,
  }) {
    if (_hasScrolledToTarget ||
        _activeHighlightPostId == null ||
        _activeHighlightPostId!.isEmpty) {
      return;
    }

    final targetIndex = items.indexWhere(
      (p) => p.id.toString() == _activeHighlightPostId,
    );
    if (targetIndex == -1) return;

    final key = _postKeys[_activeHighlightPostId];
    if (key == null || key.currentContext == null) {
      if (attempt >= 12) return;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || _hasScrolledToTarget) return;
        if (_scrollController.hasClients && targetIndex > 0) {
          // Estimate an offset toward targetIndex so lazy list items are built.
          final maxExtent = _scrollController.position.maxScrollExtent;
          final estimatedOffset = (targetIndex * 360.0).clamp(0.0, maxExtent);
          if ((_scrollController.offset - estimatedOffset).abs() > 40) {
            _scrollController.jumpTo(estimatedOffset);
          }
        }
        _checkAndScrollToHighlightPost(items, attempt: attempt + 1);
      });
      return;
    }

    _hasScrolledToTarget = true;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await Future.delayed(const Duration(milliseconds: 350));
      if (!mounted) return;

      final currentCtx = key.currentContext;
      if (currentCtx != null && currentCtx.mounted) {
        Scrollable.ensureVisible(
          currentCtx,
          duration: const Duration(milliseconds: 600),
          curve: Curves.easeInOutCubic,
          alignment: 0.15,
        );
      }
    });
  }

  @override
  void dispose() {
    _barsHide.dispose();
    DeepLinkService.instance.deepLinkActiveNotifier.removeListener(
      _onDeepLinkActivated,
    );
    AppNavigationService.instance.unregisterTabSwitcher();
    WidgetsBinding.instance.removeObserver(this);
    TimelineCardsConfigService.instance.configNotifier.removeListener(
      _onTimelineCardsConfigChanged,
    );
    _timelineConfigPollTimer?.cancel();
    _floatingBadgeTimer?.cancel();
    _autoOpenBadgeTimer?.cancel();
    _debounceTimer?.cancel();
    _searchController.dispose();
    _pageController.dispose();
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final maxScroll = _scrollController.position.maxScrollExtent;
    final currentScroll = _scrollController.position.pixels;
    if (currentScroll >= (maxScroll - 300)) {
      final homeBloc = context.read<HomeBloc>();
      if (!homeBloc.state.isLoadingMore && homeBloc.state.pagination.hasMore) {
        homeBloc.add(const HomeFeedLoadMoreRequested());
      }
    }
  }

  /// Hides the bottom nav and floating buttons while scrolling down any
  /// vertical list in the visible tab (feed, peers, circles) and brings
  /// them back on scroll up or near the top.
  /// Facebook-style: the bars move 1:1 with the scroll (down hides, up
  /// shows), then snap fully open or closed when the scroll settles.
  bool _onAnyScroll(ScrollNotification n) {
    if (n.metrics.axis != Axis.vertical ||
        _currentNavIndex == 4 ||
        _isSearching) {
      return false;
    }
    if (n is ScrollUpdateNotification) {
      final delta = n.scrollDelta ?? 0;
      if (delta == 0) return false;
      if (_barsHide.isAnimating) _barsHide.stop();
      var v = _barsHide.value + delta / _barHeight;
      // Near the top the bars can never be more hidden than the distance
      // scrolled, so they are always fully back at the very top.
      final maxHide = n.metrics.pixels / _barHeight;
      v = v.clamp(0.0, maxHide.clamp(0.0, 1.0));
      if (v != _barsHide.value) _barsHide.value = v;
    } else if (n is ScrollEndNotification) {
      final v = _barsHide.value;
      if (v > 0 && v < 1) {
        _barsHide.animateTo(v >= 0.5 ? 1 : 0, curve: Curves.easeOutCubic);
      }
    }
    return false;
  }

  void _onSearchChanged(String query) {
    _debounceTimer?.cancel();
    _debounceTimer = Timer(const Duration(milliseconds: 300), () {
      if (!mounted) return;
      if (_currentNavIndex == 0) {
        if (query.trim().isNotEmpty && _scrollController.hasClients) {
          _scrollController.jumpTo(0);
        }
        context.read<HomeBloc>().add(HomeSearchChanged(query));
      } else if (_currentNavIndex == 1) {
        context.read<PeersBloc>().add(PeersSearchChanged(query));
      } else if (_currentNavIndex == 3) {
        context.read<CirclesBloc>().add(CirclesSearchChanged(query));
      } else if (_currentNavIndex == 4) {
        context.read<HighlightsBloc>().add(HighlightsSearchChanged(query));
      }
    });
  }

  void _onSearchClose() {
    _debounceTimer?.cancel();
    _searchController.clear();
    setState(() => _isSearching = false);
    // Clear search in current tab
    if (_currentNavIndex == 0) {
      context.read<HomeBloc>().add(const HomeSearchChanged(''));
    } else if (_currentNavIndex == 1) {
      context.read<PeersBloc>().add(const PeersSearchChanged(''));
    } else if (_currentNavIndex == 3) {
      context.read<CirclesBloc>().add(const CirclesSearchChanged(''));
    } else if (_currentNavIndex == 4) {
      context.read<HighlightsBloc>().add(const HighlightsSearchChanged(''));
    }
  }

  void _onTabSelected(int index) {
    // Don't close search on tab switch — clear search query for old tab first
    if (_isSearching && index != _currentNavIndex) {
      _debounceTimer?.cancel();
      _searchController.clear();
      // Clear old tab's search
      if (_currentNavIndex == 0) {
        context.read<HomeBloc>().add(const HomeSearchChanged(''));
      } else if (_currentNavIndex == 1) {
        context.read<PeersBloc>().add(const PeersSearchChanged(''));
      } else if (_currentNavIndex == 3) {
        context.read<CirclesBloc>().add(const CirclesSearchChanged(''));
      } else if (_currentNavIndex == 4) {
        context.read<HighlightsBloc>().add(const HighlightsSearchChanged(''));
      }
    }
    if (index == 0 && _currentNavIndex == 0) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          0,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOutCubic,
        );
      }
      return;
    }
    if (index == 2) {
      Navigator.pushNamed(context, AppRoutes.highlights);
      return;
    }
    if (index == 3) {
      final circlesBloc = context.read<CirclesBloc>();
      if (circlesBloc.state.status == CirclesStatus.initial) {
        circlesBloc.add(const CirclesFetchRequested());
      }
    }
    // Peers and Circles are tabs inside Home now (with their own top tab
    // strip), so the bottom nav never leaves this screen.
    setState(() {
      _currentNavIndex = index;
    });
    _barsHide.value = 0;
    if (_pageController.hasClients) {
      // Jump (not animate) so the pages in between aren't built on the way.
      _pageController.jumpToPage(index);
    }
    if (index == 4) {
      final highlightsBloc = context.read<HighlightsBloc>();
      if (highlightsBloc.state.status == HighlightsStatus.initial) {
        highlightsBloc.add(const HighlightsFetchRequested());
      }
    }
  }

  void _onSwitchTabFromService(
    int tabIndex, {
    String? searchQuery,
    int? circlesSubTab,
    int? peersSubTab,
  }) {
    if (tabIndex == 1 && searchQuery != null && searchQuery.trim().isNotEmpty) {
      // The Peers tab inside Home has no app bar (so no search box), so a
      // peer search opens the full Peers screen, which shows the query.
      Navigator.pushNamed(
        context,
        AppRoutes.peers,
        arguments: {'searchQuery': searchQuery},
      );
      return;
    }
    if (tabIndex == 1 && peersSubTab != null) {
      PeersSubTabRequest.pending.value = peersSubTab;
    }
    _onTabSelected(tabIndex);
    if (tabIndex == 3 && circlesSubTab != null) {
      context.read<CirclesBloc>().add(CirclesTabChanged(circlesSubTab));
    }
  }

  void _handleBackPress() {
    if (_isSearching) {
      _onSearchClose();
      return;
    }

    if (_currentNavIndex != 0) {
      _onTabSelected(0);
      return;
    }

    final now = DateTime.now();
    if (_lastBackPressTime == null ||
        now.difference(_lastBackPressTime!) > const Duration(seconds: 2)) {
      _lastBackPressTime = now;
      AppSnackBar.showInfo(context, 'Press back again to exit');
    } else {
      SystemNavigator.pop();
    }
  }

  String get _currentTitle {
    if (_currentNavIndex == 2) return '';
    return _tabTitles[_currentNavIndex];
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        _handleBackPress();
      },
      child: AppGradientBackground(
        child: Scaffold(
          backgroundColor: Colors.transparent,
          extendBody: true,
          bottomNavigationBar: AnimatedBuilder(
            animation: _barsHide,
            builder: (context, child) => IgnorePointer(
              ignoring: _barsHide.value > 0.5,
              child: FractionalTranslation(
                translation: Offset(0, _barsHide.value * 1.6),
                child: child,
              ),
            ),
            child: HomeBottomNavBar(
              selectedIndex: _currentNavIndex,
              onItemSelected: _onTabSelected,
              onCenterTap: () =>
                  Navigator.pushNamed(context, AppRoutes.highlights),
              onCreateTap: () {
                if (!OfflineGuard.check(context, actionName: 'create posts')) {
                  return;
                }
                Navigator.of(context).pushNamed(AppRoutes.createPost);
              },
            ),
          ),
          floatingActionButton: _buildFloatingActionButtons(context),
          body: _buildCollapsingBody(
            context,
            NotificationListener<ScrollNotification>(
              onNotification: _onAnyScroll,
              child: ResponsiveContainer(
                child: PageView(
                  controller: _pageController,
                  physics: const NeverScrollableScrollPhysics(),
                  children: [
                    _buildHomeFeedTab(),
                    _KeepAliveTab(child: MyPeersScreen(embedded: true)),
                    const SizedBox.shrink(),
                    const _KeepAliveTab(child: CirclesScreen(embedded: true)),
                    _KeepAliveTab(
                      child: ShortsScreen(
                        key: _shortsScreenKey,
                        isVisible: _currentNavIndex == 4,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// App bar over the content; both slide up together while scrolling
  /// down (transforms only, content is laid out once at full height) and
  /// come back on scroll up. The status bar area always stays painted.
  Widget _buildCollapsingBody(BuildContext context, Widget content) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isShorts = _currentNavIndex == 4;
    final bg = isShorts
        ? Colors.black
        : (isDark ? AppColor.darkBackground : AppColor.lightBackground);
    final top = MediaQuery.paddingOf(context).top;
    return Stack(
      children: [
        Positioned(
          top: top + _barHeight,
          left: 0,
          right: 0,
          // Extra height that comes into view as the bar slides away.
          bottom: -_barHeight,
          child: AnimatedBuilder(
            animation: _barsHide,
            builder: (context, child) => Transform.translate(
              offset: Offset(0, -_barsHide.value * _barHeight),
              child: child,
            ),
            child: RepaintBoundary(
              child: MediaQuery.removePadding(
                context: context,
                removeTop: true,
                child: content,
              ),
            ),
          ),
        ),
        Positioned(
          top: top,
          left: 0,
          right: 0,
          height: _barHeight,
          child: AnimatedBuilder(
            animation: _barsHide,
            builder: (context, child) => Transform.translate(
              offset: Offset(0, -_barsHide.value * _barHeight),
              child: IgnorePointer(
                ignoring: _barsHide.value > 0.5,
                child: child,
              ),
            ),
            child: RepaintBoundary(
              child: MediaQuery.removePadding(
                context: context,
                removeTop: true,
                child: _buildAppBar(),
              ),
            ),
          ),
        ),
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          height: top,
          child: AnnotatedRegion<SystemUiOverlayStyle>(
            value: (isShorts || isDark)
                ? SystemUiOverlayStyle.light
                : SystemUiOverlayStyle.dark,
            child: ColoredBox(color: bg),
          ),
        ),
      ],
    );
  }

  Widget _buildAppBar() {
    return AppCommonBar(
      title: _currentTitle,
      showLogo: _currentNavIndex == 0,
      backgroundColor: _currentNavIndex == 4 ? Colors.black : null,
      foregroundColor: _currentNavIndex == 4 ? Colors.white : null,
      showSearch: _currentNavIndex != 4,
      showQr: _currentNavIndex != 4,
      showChat: _currentNavIndex != 4,
      showNotifications: _currentNavIndex != 4,
      showProfile: _currentNavIndex != 4,
      isSearching: _isSearching,
      searchController: _searchController,
      searchHint: switch (_currentNavIndex) {
        1 => 'Search peers by name, company, city...',
        3 => 'Search circles...',
        4 => 'Search shorts...',
        _ => 'Search posts by name, content, category...',
      },
      onSearchTap: () => setState(() => _isSearching = true),
      onSearchChanged: _onSearchChanged,
      onSearchClose: _onSearchClose,
      onNotificationsTap: () {
        Navigator.of(context).pushNamed(AppRoutes.notifications);
      },
      onProfileTap: () {
        Navigator.of(context).pushNamed(AppRoutes.profile);
      },
      actions: _currentNavIndex == 4
          ? [
              GestureDetector(
                onTap: () => _shortsScreenKey.currentState?.startUpload(),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    gradient: AppColor.brandGradient,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: AppColor.primaryBlue.withValues(alpha: 0.3),
                        blurRadius: 4,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.add_rounded, color: Colors.white, size: 13),
                      SizedBox(width: 4),
                      Text(
                        'Upload Short',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 4),
            ]
          : null,
    );
  }

  Widget _buildHomeFeedTab() {
    return BlocBuilder<HomeBloc, HomeState>(
      builder: (context, state) {
        if (_activeHighlightPostId != null && state.items.isNotEmpty) {
          _checkAndScrollToHighlightPost(state.items);
        }

        return Stack(
          children: [
            RefreshIndicator(
              color: AppColor.primaryBlue,
              onRefresh: () async {
                _lastFeedItems = null;
                _speedNetworkingKey.currentState?.checkActiveEvent(
                  refreshEvents: true,
                );
                context.read<HomeBloc>().add(const HomeFeedRefreshRequested());
                context.read<ProfileBloc>().add(
                  const ProfileRefreshRequested(),
                );
                context.read<AskFlowsBloc>().add(
                  const AskFlowsRefreshRequested(),
                );
                context.read<PeersBloc>().add(const PeersRefreshRequested());
                context.read<AiChatbotBloc>().add(
                  const AiChatbotInitialized(forceRefresh: true),
                );
                _loadReferralConfig();
                _loadTimelineCardsConfig(forceRefresh: true);
                MaintenanceService.instance.checkMaintenanceStatus();
                SpeedCollaborationLiveNotificationService.instance
                    .syncActiveEvent();
              },
              child: CustomScrollView(
                controller: _scrollController,
                // ignore: deprecated_member_use
                cacheExtent: 3000.0,
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  if (state.searchQuery.trim().isEmpty) ...[
                  const SliverToBoxAdapter(child: ScheduledMaintenanceBanner()),
                  SliverToBoxAdapter(
                    child: Builder(
                      builder: (context) {
                        final authUser = context.read<AuthBloc>().state.user;
                        final profile = context.read<ProfileBloc>().state.profile;
                        final name =
                            (authUser?.firstName?.trim().isNotEmpty ?? false)
                            ? authUser!.firstName!.trim()
                            : (authUser?.displayName?.trim().isNotEmpty ??
                                  false)
                            ? authUser!.displayName!.trim().split(' ').first
                            : 'Peer';
                        final city = (profile?.city?.name.trim().isNotEmpty ?? false)
                            ? profile!.city!.name.trim()
                            : 'your area';
                        final hour = DateTime.now().hour;
                        final greeting = hour < 12
                            ? 'Good morning'
                            : hour < 17
                            ? 'Good afternoon'
                            : 'Good evening';
                        return LivingRotatingBanner(
                          placementKey: LivingPlacementKey.homeDailyBrief,
                          tokens: {
                            'name': name,
                            'greeting': greeting,
                            'city': city,
                          },
                          margin: const EdgeInsets.fromLTRB(14, 8, 14, 2),
                        );
                      },
                    ),
                  ),
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      child: SpeedNetworkingBannerCard(
                        key: _speedNetworkingKey,
                        sectionTitle: '',
                        showUpcoming: true,
                      ),
                    ),
                  ),
                  const SliverToBoxAdapter(
                    child: Padding(
                      padding: EdgeInsets.only(top: 12, bottom: 12),
                      child: HomeMetricCards(),
                    ),
                  ),
                  const SliverToBoxAdapter(
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(14, 0, 14, 12),
                      child: HomeToolsSection(),
                    ),
                  ),
                  const SliverToBoxAdapter(
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(14, 0, 14, 12),
                      child: HomeAddWidgetCard(),
                    ),
                  ),
                  const SliverToBoxAdapter(child: AiChatbotHomeBanner()),
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: EdgeInsets.only(bottom: 16),
                      child: HomeDirectoryCardsSection(),
                    ),
                  ),
                  const SliverToBoxAdapter(
                    child: Padding(
                      padding: EdgeInsets.only(bottom: 16),
                      child: HomeAskFlowsSection(),
                    ),
                  ),
                  const SliverToBoxAdapter(
                    child: Padding(
                      padding: EdgeInsets.only(bottom: 16),
                      child: HomeQuickActions(),
                    ),
                  ),
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: HomeBrandPartnersSection(
                        brandPartners: state.brandPartners,
                        onPartnerImpression: (partner) {
                          context.read<HomeBloc>().add(
                            HomeBrandPartnerViewRecorded(partner.id),
                          );
                        },
                        onPartnerTap: (partner) {
                          context.read<HomeBloc>().add(
                            HomeBrandPartnerClickRecorded(partner.id),
                          );
                          context.read<HomeBloc>().add(
                            HomeBrandPartnerViewRecorded(partner.id),
                          );
                          Navigator.pushNamed(
                            context,
                            AppRoutes.brandPartnerDetails,
                            arguments: partner,
                          );
                        },
                        onAddBrandTap: () {
                          Navigator.pushNamed(
                            context,
                            AppRoutes.becomeBrandPartner,
                          );
                        },
                      ),
                    ),
                  ),
                  ],

                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: HomeTimelineHeader(
                        activeFilter: state.activeFilter,
                        onFilterTap: () {},
                      ),
                    ),
                  ),
                  if (state.status == HomeFeedStatus.loading &&
                      state.allItems.isEmpty)
                    const SliverToBoxAdapter(child: HomeSkeletonLoader())
                  else if (state.status == HomeFeedStatus.error &&
                      state.allItems.isEmpty)
                    SliverToBoxAdapter(
                      child: AppErrorView(
                        title: 'Unable to Load Feed',
                        message: state.errorMessage,
                        onRetry: () => context.read<HomeBloc>().add(
                          const HomeFeedRefreshRequested(),
                        ),
                        screenName: 'Home Feed',
                      ),
                    )
                  else if (state.items.isEmpty && state.searchQuery.isNotEmpty)
                    SliverToBoxAdapter(
                      child: _buildSearchEmptyState(state.searchQuery),
                    )
                  else if (state.items.isEmpty)
                    SliverToBoxAdapter(child: _buildEmptyFeedState())
                  else
                    BlocBuilder<EventsBloc, EventsState>(
                      builder: (context, _) => Builder(
                        builder: (context) {
                        final composed = _getComposedFeed(state.items);
                        final int totalCount =
                            composed.length + (state.isLoadingMore ? 1 : 0);

                        return SliverPadding(
                          padding: EdgeInsets.zero,
                          sliver: SliverList.separated(
                            itemCount: totalCount,
                            separatorBuilder: (_, _) =>
                                const SizedBox(height: 12),
                            itemBuilder: (context, index) {
                              if (index == totalCount - 1 &&
                                  state.isLoadingMore) {
                                return const Padding(
                                  padding: EdgeInsets.symmetric(vertical: 16),
                                  child: Center(
                                    child: SizedBox(
                                      width: 20,
                                      height: 20,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    ),
                                  ),
                                );
                              }

                              if (index >= composed.length) {
                                return const SizedBox.shrink();
                              }

                              final slot = composed[index];

                              // If slot is an interactive prompt/card, render it directly with a stable key
                              if (slot.customWidget != null) {
                                return KeyedSubtree(
                                  key: ValueKey(slot.uniqueKey),
                                  child: slot.customWidget!,
                                );
                              }

                              // Otherwise render standard timeline post
                              final item = slot.postItem;
                              if (item == null) {
                                return const SizedBox.shrink();
                              }

                              final isTargetPost =
                                  _activeHighlightPostId != null &&
                                  item.id.toString() == _activeHighlightPostId;
                              final itemKey = _postKeys.putIfAbsent(
                                item.id.toString(),
                                () => GlobalKey(),
                              );

                              Widget card = Container(
                                key: itemKey,
                                child: TimelineCard(
                                  item: item,
                                  autoPlay: _currentNavIndex == 0,
                                  onAuthorTap: () {
                                    final author = item.author;
                                    final authorId = author?.id ?? '';
                                    if (authorId.isEmpty) return;
                                    // Skip system/org accounts (no company, designation or category)
                                    final isSystemAccount =
                                        (author?.companyName == null ||
                                            author!.companyName!.isEmpty) &&
                                        (author!.designation == null ||
                                            author.designation!.isEmpty) &&
                                        (author.level4Category == null ||
                                            author.level4Category!.isEmpty);
                                    if (isSystemAccount) return;
                                    // Determine if this is the current logged-in user
                                    final authUser = context
                                        .read<AuthBloc>()
                                        .state
                                        .user;
                                    final myId = authUser?.id ?? '';
                                    if (myId.isNotEmpty && authorId == myId) {
                                      Navigator.of(
                                        context,
                                      ).pushNamed(AppRoutes.profile);
                                    } else {
                                      Navigator.of(context).pushNamed(
                                        AppRoutes.peerProfile,
                                        arguments: authorId,
                                      );
                                    }
                                  },
                                  onLikeTap: () =>
                                      TimelinePostSyncHelper.toggleLike(
                                        context,
                                        item,
                                      ),
                                  onSaveTap: () =>
                                      TimelinePostSyncHelper.toggleSave(
                                        context,
                                        item,
                                      ),
                                ),
                              );

                              if (isTargetPost) {
                                card = AppHighlightWrapper(
                                  isHighlighted: true,
                                  borderRadius: BorderRadius.circular(8),
                                  child: card,
                                );
                              }

                              return card;
                            },
                          ),
                        );
                        },
                      ),
                    ),
                  SliverToBoxAdapter(
                    child: SizedBox(
                      height: 140 + MediaQuery.of(context).padding.bottom,
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildSearchEmptyState(String query) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 16),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.search_off_rounded,
              size: 36,
              color: isDark
                  ? AppColor.darkTextSecondary
                  : AppColor.lightTextSecondary,
            ),
            const SizedBox(height: 8),
            Text(
              'No results for "$query"',
              style: AppTypography.titleMedium.copyWith(
                color: isDark
                    ? AppColor.darkTextPrimary
                    : AppColor.lightTextPrimary,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 4),
            TextButton(
              onPressed: () {
                _searchController.clear();
                context.read<HomeBloc>().add(const HomeSearchChanged(''));
              },
              child: const Text('Clear search'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyFeedState() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.dynamic_feed_outlined,
                  size: 36,
                  color: isDark
                      ? AppColor.darkTextSecondary
                      : AppColor.lightTextSecondary,
                ),
                const SizedBox(height: 8),
                Text(
                  'No activity yet',
                  style: AppTypography.titleMedium.copyWith(
                    color: isDark
                        ? AppColor.darkTextPrimary
                        : AppColor.lightTextPrimary,
                  ),
                ),
              ],
            ),
          ),
        ),
        const ReferralPromotionalFeedCard(),
      ],
    );
  }

  Widget? _buildFloatingActionButtons(BuildContext context) {
    if (_currentNavIndex != 0) return null;

    const createPostBtn = HomeCreateSpeedDialButton();
    const aiBotBtn = AiChatbotFloatingButton();

    final buttons = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        if (_showReferralBadge) ...[
          BlocBuilder<ProfileBloc, ProfileState>(
            builder: (context, profileState) {
              final profile = profileState.profile;
              return Transform.translate(
                // Double size (~112) with ~35-40% peeking in-screen above the post button
                offset: const Offset(62, 0),
                child: ReferralFloatingBadge(
                  size: 112,
                  referralCode: profile?.referralCode,
                  userName: profile?.displayName ?? profile?.firstName,
                  userImageUrl: profile?.profilePhotoUrl,
                  onTap: _referralConfig != null
                      ? () => _openReferralBadgeScreen(_referralConfig!)
                      : null,
                ),
              );
            },
          ),
          const SizedBox(height: 12),
        ],
        aiBotBtn,
        const SizedBox(height: 12),
        createPostBtn,
      ],
    );

    return AnimatedBuilder(
      animation: _barsHide,
      builder: (context, child) {
        final v = _barsHide.value;
        return IgnorePointer(
          ignoring: v > 0.5,
          child: FractionalTranslation(
            translation: Offset(0.35 * v, 0.25 * v),
            child: Transform.scale(
              scale: 1 - 0.15 * v,
              alignment: Alignment.bottomRight,
              child: Opacity(opacity: 1 - v, child: child),
            ),
          ),
        );
      },
      child: RepaintBoundary(child: buttons),
    );
  }
}

class _KeepAliveTab extends StatefulWidget {
  final Widget child;
  const _KeepAliveTab({required this.child});

  @override
  State<_KeepAliveTab> createState() => _KeepAliveTabState();
}

class _KeepAliveTabState extends State<_KeepAliveTab>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return widget.child;
  }
}
