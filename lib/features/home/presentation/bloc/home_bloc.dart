import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/services/database_service.dart';
import 'package:unity/utils/media_url_utils.dart';
import 'home_event.dart';
import 'home_state.dart';
import '../../domain/repositories/home_repository.dart';

import 'package:unity/models/profile_model.dart';
import 'package:unity/services/access_control_service.dart';
import 'package:unity/services/event_bus_service.dart';
import 'package:unity/utils/membership_api_dates.dart';
import 'package:unity/utils/notification_badge_helper.dart';

class HomeBloc extends Bloc<HomeEvent, HomeState> {
  final HomeRepository repository;
  Timer? _refreshTimer;
  StreamSubscription? _eventSubscription;
  DateTime? _lastOptimisticUpdate;

  HomeBloc({required this.repository}) : super(const HomeState()) {
    on<FetchHomeStats>(_onFetchHomeStats);
    on<UpdateHomeStats>(_onUpdateHomeStats);
    on<StartAutoRefresh>((event, emit) {
      _refreshTimer?.cancel();
      _refreshTimer = Timer.periodic(const Duration(seconds: 30), (_) {
        add(const FetchHomeStats(silent: true));
      });
    });
    on<StopAutoRefresh>((event, emit) {
      _refreshTimer?.cancel();
      _refreshTimer = null;
    });
    on<IncrementChatCount>((event, emit) {
      _lastOptimisticUpdate = DateTime.now();
      emit(state.copyWith(chatUnreadCount: state.chatUnreadCount + 1));
    });
    on<IncrementNotificationCount>((event, emit) {
      _lastOptimisticUpdate = DateTime.now();
      emit(state.copyWith(unreadNotificationsCount: state.unreadNotificationsCount + 1));
    });
    on<IncrementMeetingCount>((event, emit) {
      _lastOptimisticUpdate = DateTime.now();
      emit(state.copyWith(meetingRequestsCount: state.meetingRequestsCount + 1));
    });
    on<IncrementConnectionCount>((event, emit) {
      _lastOptimisticUpdate = DateTime.now();
      emit(state.copyWith(connectionRequestsCount: state.connectionRequestsCount + 1));
    });
    on<RefreshHomeStatsEvent>((event, emit) {
      add(const FetchHomeStats(silent: true));
    });

    // Listen to real-time events (e.g. from Push Notifications)
    _eventSubscription = EventBusService.instance.eventStream.listen((event) {
      switch (event.type) {
        case AppEventType.newChat:
          add(const IncrementChatCount());
          break;
        case AppEventType.newNotification:
          add(const IncrementNotificationCount());
          break;
        case AppEventType.newMeetingRequest:
          add(const IncrementMeetingCount());
          break;
        case AppEventType.newConnectionRequest:
          add(const IncrementConnectionCount());
          break;
        case AppEventType.refreshAll:
          _lastOptimisticUpdate = null;
          add(const RefreshHomeStatsEvent());
          break;
        case AppEventType.showInAppNotification:
          // Handled by UI layers (MainLayoutScreen), no-op in BLoC
          break;
      }
      
      // Also trigger a real fetch to be sure, but after a small delay (5s)
      // to give the backend time to update its unread counts.
      Future.delayed(const Duration(seconds: 5), () {
        if (!isClosed) add(const FetchHomeStats(silent: true));
      });
    });
  }

  Future<void> _onFetchHomeStats(
    FetchHomeStats event,
    Emitter<HomeState> emit,
  ) async {
    // 1. Emit cached home stats & lives impacted count from DatabaseService instantly
    try {
      final cachedStats = await DatabaseService.instance.get('cached_home_stats');
      if (cachedStats != null && cachedStats is Map<String, dynamic>) {
        emit(state.copyWith(
          totalImpactCount: cachedStats['total_impact_count'] as int? ?? state.totalImpactCount,
          connectionRequestsCount: cachedStats['conn_count'] as int? ?? state.connectionRequestsCount,
          meetingRequestsCount: cachedStats['meeting_count'] as int? ?? state.meetingRequestsCount,
          chatUnreadCount: cachedStats['chat_count'] as int? ?? state.chatUnreadCount,
          unreadNotificationsCount: cachedStats['notif_count'] as int? ?? state.unreadNotificationsCount,
          isLoading: false,
        ));
      }
    } catch (_) {}

    if (!event.silent && state.totalImpactCount == 0) {
      emit(state.copyWith(isLoading: true));
    }

    try {
      final results = await Future.wait([
        repository.getConnectionRequestsCount(),
        repository.getPendingMeetingCount(),
        repository.getChatUnreadCount(),
        repository.getUnreadNotificationsCount(),
        repository.getProfile(),
        repository.getTotalImpactCount(),
      ]);

      final profileDataRaw = results[4] as Map<String, dynamic>;
      final totalImpactCount = results[5] as int;
      UserProfile? profile;

      if (profileDataRaw['success'] == true) {
        final data = profileDataRaw['data'];
        Map<String, dynamic> profileData;
        if (data is Map<String, dynamic>) {
          if (data.containsKey('data') && data['data'] is Map) {
            profileData = data['data'] as Map<String, dynamic>;
          } else {
            profileData = data;
          }
        } else {
          profileData = {};
        }

        // Persist membership_status for access control
        await AccessControlService.initFromProfile(profileData);

        profile = _mapRawToUserProfile(profileData);
      }

      final chatCount = results[2] as int;
      final notificationCount = results[3] as int;

      // Logic to prevent optimistic counts from being overwritten by stale server data
      // only apply this if we had an optimistic update in the last 10 seconds.
      bool shouldProtect = false;
      if (_lastOptimisticUpdate != null) {
        final diff = DateTime.now().difference(_lastOptimisticUpdate!);
        if (diff.inSeconds < 10) {
          shouldProtect = true;
        }
      }

      final finalImpactCount = (totalImpactCount > 0) ? totalImpactCount : (profile?.lifeImpactedCount ?? 0);

      // Save latest stats into SQLite for instant load on app start
      try {
        await DatabaseService.instance.set('cached_home_stats', {
          'total_impact_count': finalImpactCount,
          'conn_count': results[0] as int,
          'meeting_count': results[1] as int,
          'chat_count': chatCount,
          'notif_count': notificationCount,
        });
      } catch (_) {}

      emit(state.copyWith(
        connectionRequestsCount: results[0] as int,
        meetingRequestsCount: results[1] as int,
        chatUnreadCount: (shouldProtect && event.silent)
            ? (chatCount > state.chatUnreadCount ? chatCount : state.chatUnreadCount)
            : chatCount,
        unreadNotificationsCount: (shouldProtect && event.silent)
            ? (notificationCount > state.unreadNotificationsCount ? notificationCount : state.unreadNotificationsCount)
            : notificationCount,
        totalImpactCount: finalImpactCount,
        profile: profile,
        isLoading: false,
      ));
    } catch (e) {
      emit(state.copyWith(isLoading: false));
    }
  }

  UserProfile _mapRawToUserProfile(Map<String, dynamic> profileData) {
    final String? about = (() {
      final raw = (profileData['about']?.toString() ??
              profileData['short_bio']?.toString() ??
              profileData['bio']?.toString() ??
              '')
          .trim();
      return raw.isNotEmpty ? raw : null;
    })();

    final String? gender = (() {
      final raw = profileData['gender']?.toString().trim() ?? '';
      return raw.isNotEmpty ? raw : null;
    })();

    final DateTime? dob = (() {
      final raw = profileData['dob']?.toString().trim();
      if (raw == null || raw.isEmpty) return null;
      return DateTime.tryParse(raw);
    })();

    final int? experienceYears = (() {
      final dynamic raw = profileData['experience_years'];
      if (raw is int) return raw;
      final str = raw?.toString();
      return (str != null && str.trim().isNotEmpty) ? int.tryParse(str.trim()) : null;
    })();

    final String? experienceSummary = (() {
      final raw = (profileData['experience_summary']?.toString() ?? '').trim();
      return raw.isNotEmpty ? raw : null;
    })();

    List<String> parseStringList(dynamic value) {
      if (value is List) {
        return value.map((e) => e?.toString().trim() ?? '').where((e) => e.isNotEmpty).toList();
      }
      if (value is String) {
        return value.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
      }
      return const [];
    }

    final skills = parseStringList(profileData['skills']);
    final interests = parseStringList(profileData['interests']);

    final int lifeImpactedCount = (() {
      final dynamic raw = profileData['life_impacted_count'] ?? profileData['total_life_impacted'] ?? profileData['impact_score'] ?? 0;
      if (raw is int) return raw;
      return int.tryParse(raw.toString()) ?? 0;
    })();

    return UserProfile(
      id: profileData['id']?.toString() ?? '1',
      fullName: profileData['display_name']?.toString() ??
          (profileData['first_name'] != null || profileData['last_name'] != null
              ? '${profileData['first_name'] ?? ''} ${profileData['last_name'] ?? ''}'.trim()
              : 'User'),
      username: profileData['username']?.toString() ?? '@user',
      bio: profileData['short_bio']?.toString() ??
          profileData['bio']?.toString() ??
          profileData['about']?.toString() ??
          '',
      avatar: _extractProfilePhotoUrl(profileData),
      location: profileData['location']?.toString(),
      website: profileData['website']?.toString(),
      posts: profileData['posts'] is int
          ? profileData['posts']
          : (profileData['posts_count'] is int
              ? profileData['posts_count']
              : (int.tryParse(profileData['posts']?.toString() ?? '0') ??
                  int.tryParse(profileData['posts_count']?.toString() ?? '0') ??
                  0)),
      connections: profileData['connections'] is int
          ? profileData['connections']
          : (int.tryParse(profileData['connections']?.toString() ?? '0') ?? 0),
      badges: profileData['badges'] is int
          ? profileData['badges']
          : (int.tryParse(profileData['badges']?.toString() ?? '0') ?? 0),
      isOwnProfile: true,
      firstName: profileData['first_name']?.toString(),
      lastName: profileData['last_name']?.toString(),
      companyName: profileData['company_name']?.toString(),
      designation: profileData['designation']?.toString(),
      about: about,
      gender: gender,
      dob: dob,
      experienceYears: experienceYears,
      experienceSummary: experienceSummary,
      skills: skills,
      interests: interests,
      medalRank: profileData['medal_rank']?.toString() ??
          profileData['rank']?.toString() ??
          profileData['medalRank']?.toString(),
      membershipStatus: profileData['membership_status']?.toString() ?? 'visitor',
      membershipStartsAt: membershipDateFromProfileMap(profileData, isEnd: false),
      membershipEndsAt: membershipDateFromProfileMap(profileData, isEnd: true),
      profilePhotoId: profileData['profile_photo_id']?.toString(),
      coverPhotoId: profileData['cover_photo_id']?.toString(),
      introVideoId: profileData['intro_video_id']?.toString(),
      introVideoUrl: profileData['intro_video_url']?.toString(),
      lifeImpactedCount: lifeImpactedCount,
      isVerifiedPeer: profileData['is_verified_peer'] == true || profileData['is_verified'] == true,
    );
  }

  String _extractProfilePhotoUrl(Map<String, dynamic> profileData) {
    String? url;
    if (profileData['profile_photo'] is Map<String, dynamic>) {
      final profilePhoto = profileData['profile_photo'] as Map<String, dynamic>;
      url = profilePhoto['url']?.toString();
    }
    
    url ??= profileData['profile_photo_url']?.toString() ??
          profileData['avatar_url']?.toString() ??
          profileData['avatar']?.toString();

    if (url == null || url.isEmpty) {
      return '';
    }

    // Use MediaUrlUtils to resolve relative or absolute URLs
    return MediaUrlUtils.resolveMediaUrl(url);
  }

  void _onUpdateHomeStats(
    UpdateHomeStats event,
    Emitter<HomeState> emit,
  ) {
    emit(state.copyWith(
      connectionRequestsCount: event.connectionRequestsCount,
      meetingRequestsCount: event.meetingRequestsCount,
      chatUnreadCount: event.chatUnreadCount,
      unreadNotificationsCount: event.unreadNotificationsCount,
      totalImpactCount: event.totalImpactCount,
    ));
  }

  @override
  void onChange(Change<HomeState> change) {
    super.onChange(change);
    if (change.nextState.unreadNotificationsCount != change.currentState.unreadNotificationsCount) {
      NotificationBadgeHelper.updateBadgeCount(change.nextState.unreadNotificationsCount);
    }
  }

  @override
  Future<void> close() {
    _refreshTimer?.cancel();
    _eventSubscription?.cancel();
    return super.close();
  }
}
