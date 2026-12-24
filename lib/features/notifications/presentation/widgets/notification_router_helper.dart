import 'dart:convert';
import 'dart:io' show Platform;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../core/router/app_router.dart';
import '../../../home/presentation/screens/notification_post_screen.dart';
import '../../../../core/services/app_navigation_service.dart';
import '../../../../core/services/deep_link_service.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../business_deal/presentation/bloc/business_deals_event.dart';
import '../../../membership/presentation/bloc/autopay_bloc.dart';
import '../../../membership/presentation/bloc/autopay_event.dart';
import '../../domain/entities/notification_entity.dart';
import '../../../profile/presentation/bloc/profile_bloc.dart';
import '../../../profile/presentation/bloc/profile_event.dart';
import '../../../referrals/presentation/bloc/referrals_event.dart';
import '../../../testimonials/presentation/bloc/testimonials_event.dart';

/// Central router helper to navigate to proper screens, bottom nav bars, and sub-tabs
/// on notification item tap.
class NotificationRouterHelper {
  NotificationRouterHelper._();

  static void handleNotificationTap(
    BuildContext context,
    NotificationEntity notification,
  ) {
    String currentUserId = '';
    try {
      final profileId = context
          .read<ProfileBloc>()
          .state
          .profile
          ?.id
          .toString()
          .trim();
      if (profileId != null && profileId.isNotEmpty) {
        currentUserId = profileId;
      } else {
        final authUserId = context
            .read<AuthBloc>()
            .state
            .user
            ?.id
            .toString()
            .trim();
        if (authUserId != null && authUserId.isNotEmpty) {
          currentUserId = authUserId;
        }
      }
    } catch (_) {}

    bool isOwnAccount(String peerId) {
      if (peerId.isEmpty || currentUserId.isEmpty) return false;
      return peerId.trim() == currentUserId;
    }

    final meta = Map<String, dynamic>.from(notification.metaData ?? {});

    // Extract nested from_user or follow if they exist (handling Map or Stringified JSON)
    Map<String, dynamic>? fromUser;
    if (meta['from_user'] is Map) {
      fromUser = Map<String, dynamic>.from(meta['from_user'] as Map);
    } else if (meta['from_user'] is String &&
        meta['from_user'].toString().trim().startsWith('{')) {
      try {
        fromUser = Map<String, dynamic>.from(
          jsonDecode(meta['from_user'] as String),
        );
      } catch (_) {}
    }

    final rawType =
        (notification.type.isNotEmpty
                ? notification.type
                : (meta['notification_type'] ??
                      meta['type'] ??
                      meta['activity_type'] ??
                      ''))
            .toString()
            .toLowerCase()
            .trim();

    final rawCategory =
        (notification.category.isNotEmpty
                ? notification.category
                : (meta['category'] ?? ''))
            .toString()
            .toLowerCase()
            .trim();

    final rawDest =
        (notification.tapDestination ??
                notification.screen ??
                meta['navigation_screen'] ??
                meta['screen'] ??
                meta['tap_destination'] ??
                meta['route'] ??
                meta['path'] ??
                meta['destination'] ??
                meta['click_action'] ??
                '')
            .toString()
            .trim();

    final tapDest = rawDest.startsWith('/') ? rawDest : '/$rawDest';
    final normalizedDest = tapDest.replaceAll('_', '-').toLowerCase();

    final deepLink =
        (meta['deep_link'] ?? meta['deeplink'] ?? meta['url'] ?? '')
            .toString()
            .trim();
    final talkUri = Uri.tryParse(deepLink);
    final talkPath = talkUri?.path.toLowerCase() ?? '';
    // Matched by type before anything else: the rules below also read the
    // title, and a group meeting can be called anything ("Circle lunch").
    if (rawType.startsWith('group_meeting')) {
      final meetingId =
          (notification.referenceId ?? meta['reference_id'])
              ?.toString()
              .trim() ??
          '';
      final nav =
          DeepLinkService.instance.navigatorKey.currentState ??
          Navigator.of(context);
      if (meetingId.isEmpty) {
        nav.pushNamed(AppRoutes.groupMeetings);
      } else {
        nav.pushNamed(AppRoutes.groupMeeting, arguments: meetingId);
      }
      return;
    }

    final isPeersTalkNotification =
        rawType.startsWith('peers_talk') ||
        rawType.startsWith('peers-talk') ||
        rawType.startsWith('talk_room') ||
        rawType.startsWith('talk_invitation') ||
        normalizedDest.contains('peers-talk') ||
        talkPath.contains('peers-talk') ||
        talkUri?.host.toLowerCase() == 'peers-talk';
    if (isPeersTalkNotification) {
      final nestedRoom = meta['room'] is Map ? meta['room'] as Map : null;
      var roomId =
          (meta['room_id'] ??
                  meta['roomId'] ??
                  nestedRoom?['id'] ??
                  meta['reference_id'] ??
                  notification.referenceId ??
                  talkUri?.queryParameters['room_id'] ??
                  talkUri?.queryParameters['roomId'] ??
                  talkUri?.queryParameters['id'])
              ?.toString()
              .trim();
      final segments = talkUri?.pathSegments ?? const <String>[];
      final roomIndex = segments.indexWhere(
        (segment) => segment == 'room' || segment == 'invite',
      );
      if ((roomId == null || roomId.isEmpty) &&
          roomIndex >= 0 &&
          roomIndex + 1 < segments.length) {
        roomId = segments[roomIndex + 1];
      }
      final chapterId =
          (meta['chapter_id'] ??
                  meta['chapterId'] ??
                  talkUri?.queryParameters['chapter_id'] ??
                  talkUri?.queryParameters['chapterId'])
              ?.toString()
              .trim();
      final chapterIndex = segments.indexWhere(
        (segment) => segment == 'chapter' || segment == 'chapters',
      );
      final resolvedChapterId = chapterId?.isNotEmpty == true
          ? chapterId
          : chapterIndex >= 0 && chapterIndex + 1 < segments.length
          ? segments[chapterIndex + 1]
          : null;
      DeepLinkService.instance.routePeersTalkLink(
        roomId: roomId?.isNotEmpty == true ? roomId : null,
        chapterId: resolvedChapterId,
      );
      return;
    }

    // 0. Speed Networking Live Sticky Notification Tap
    final isSpeedCollabLiveTap =
        rawType == 'speed_collaboration_live' ||
        rawType == 'speed_collab_live_start' ||
        rawType == 'speed_networking_live' ||
        rawType == 'speed_networking_live_start' ||
        normalizedDest.contains('speed-networking') ||
        normalizedDest.contains('speed-collaboration');
    if (isSpeedCollabLiveTap) {
      final eventId =
          (meta['event_id'] ??
                  meta['eventId'] ??
                  notification.referenceId ??
                  '')
              .toString()
              .trim();
      final nav =
          DeepLinkService.instance.navigatorKey.currentState ??
          Navigator.of(context);
      nav.pushNamed(
        AppRoutes.speedNetworkingLobby,
        arguments: eventId.isNotEmpty ? {'eventId': eventId} : null,
      );
      return;
    }

    // 0b. Leadership Vote / Nomination Notification Tap
    if (rawType == 'leadership_rejected') {
      final nav =
          DeepLinkService.instance.navigatorKey.currentState ??
          Navigator.of(context);
      nav.pushNamed(AppRoutes.leadershipWinnerHistory);
      return;
    }
    if (rawType == 'leadership_vote' ||
        rawType == 'leadership_vote_received' ||
        rawType.contains('leadership') ||
        normalizedDest.contains('leadership')) {
      final nominationId =
          (meta['nomination_id'] ??
                  meta['nominationId'] ??
                  notification.referenceId ??
                  '')
              .toString()
              .trim();
      final nav =
          DeepLinkService.instance.navigatorKey.currentState ??
          Navigator.of(context);
      if (nominationId.isNotEmpty) {
        nav.pushNamed(
          AppRoutes.leadershipTracker,
          arguments: {'nominationId': nominationId},
        );
      } else {
        nav.pushNamed(AppRoutes.leadershipHub);
      }
      return;
    }

    final combinedLower = [
      rawType,
      rawCategory,
      rawDest,
      notification.title,
      notification.body,
      notification.message,
      meta['title'],
      meta['body'],
      meta['message'],
      meta['notification_type'],
      meta['type'],
      meta['category'],
    ].where((e) => e != null).join(' ').toLowerCase();

    final isPostRestored =
        rawType == 'post_restored' ||
        rawType == 'post_restore' ||
        rawType == 'post_reactivated' ||
        rawType == 'post_activate' ||
        rawType == 'post_activated' ||
        rawType == 'restore_post' ||
        rawType == 'restored_post' ||
        rawType == 'post_reapproved' ||
        rawType == 'post_approved' ||
        rawCategory == 'post_restored' ||
        rawCategory == 'post_restore' ||
        rawCategory == 'post_reactivated' ||
        normalizedDest == '/post-restored' ||
        normalizedDest == '/posts/restored' ||
        normalizedDest == '/post-reactivated' ||
        normalizedDest == '/posts/reactivated' ||
        ((combinedLower.contains('post') ||
                combinedLower.contains('content')) &&
            (combinedLower.contains('restor') ||
                combinedLower.contains('reactivat')));

    // Helper to safely extract peer / author ID
    String extractPeerId() {
      if (fromUser != null && fromUser['id'] != null) {
        return fromUser['id'].toString().trim();
      }
      final candidates = [
        meta['follower_id'],
        meta['followerId'],
        meta['actor_id'],
        meta['author_id'],
        meta['from_user_id'],
        meta['peer_id'],
        meta['viewer_id'],
        meta['sender_id'],
        meta['profile_id'],
        if (rawType != 'activity_update' && rawCategory != 'follow_requested')
          meta['member_id'],
        if (rawType != 'activity_update' && rawCategory != 'follow_requested')
          meta['user_id'],
        if (notification.referenceType != 'post' &&
            notification.referenceType != 'circle' &&
            notification.referenceType != 'event' &&
            notification.referenceType != 'circular')
          notification.referenceId,
      ];
      for (final c in candidates) {
        if (c != null && c.toString().trim().isNotEmpty) {
          return c.toString().trim();
        }
      }
      return '';
    }

    // Helper to safely extract ask ID
    String extractAskId() {
      final candidates = [
        meta['ask_id'],
        meta['askId'],
        meta['response_id'],
        if (notification.referenceType?.toLowerCase().contains('ask') == true ||
            notification.referenceType?.toLowerCase().contains('requirement') ==
                true)
          notification.referenceId,
      ];
      for (final c in candidates) {
        if (c != null && c.toString().trim().isNotEmpty) {
          return c.toString().trim();
        }
      }
      return '';
    }

    // Helper to safely extract flow code (collaboration / referral / help)
    String extractFlowCode() {
      final metaTitle = (meta['title'] ?? '').toString();
      final metaBody = (meta['body'] ?? '').toString();
      final titleBody =
          '${notification.title} ${notification.body} ${notification.message} $metaTitle $metaBody'
              .toLowerCase();
      if (titleBody.contains('collaborat')) return 'collaboration';
      if (titleBody.contains('referral') ||
          titleBody.contains('introduction') ||
          titleBody.contains('refer')) {
        return 'referral';
      }
      if (titleBody.contains('help') || titleBody.contains('advice')) {
        return 'help';
      }

      final flowStr =
          (meta['flow_code'] ??
                  meta['flow'] ??
                  meta['flow_name'] ??
                  meta['category'] ??
                  rawType)
              .toString()
              .toLowerCase();
      if (flowStr.contains('collab')) return 'collaboration';
      if (flowStr.contains('refer')) return 'referral';
      if (flowStr.contains('help')) return 'help';

      return '';
    }

    // Helper to safely extract circle ID
    String extractCircleId() {
      final candidates = [
        meta['circle_id'],
        meta['circleId'],
        meta['circleID'],
        if (notification.referenceType?.toLowerCase().contains('circle') ==
                true ||
            meta['reference_type']?.toString().toLowerCase().contains(
                  'circle',
                ) ==
                true ||
            rawDest.toLowerCase().contains('circle') ||
            rawType.contains('circle') ||
            rawCategory.contains('circle')) ...[
          meta['reference_id'],
          meta['referenceId'],
          meta['ref_id'],
          notification.referenceId,
          meta['id'],
        ],
      ];
      for (final c in candidates) {
        if (c != null && c.toString().trim().isNotEmpty) {
          return c.toString().trim();
        }
      }
      return '';
    }

    String extractCircleName() {
      final candidates = [
        meta['circle_name'],
        meta['circleName'],
        meta['name'],
        meta['title'],
        notification.title,
      ];
      for (final c in candidates) {
        if (c != null && c.toString().trim().isNotEmpty) {
          return c.toString().trim();
        }
      }
      return 'Circle';
    }

    // Helper to safely extract event ID
    String extractEventId() {
      final candidates = [
        meta['event_id'],
        meta['eventId'],
        meta['eventID'],
        meta['occurrence_event_id'],
        if (notification.referenceType?.toLowerCase().contains('event') ==
                true ||
            meta['reference_type']?.toString().toLowerCase().contains(
                  'event',
                ) ==
                true ||
            rawDest.toLowerCase().contains('event') ||
            rawType.contains('event') ||
            rawCategory.contains('event')) ...[
          meta['reference_id'],
          meta['referenceId'],
          meta['ref_id'],
          notification.referenceId,
          meta['id'],
        ],
      ];
      for (final c in candidates) {
        if (c != null && c.toString().trim().isNotEmpty) {
          return c.toString().trim();
        }
      }
      return '';
    }

    String extractOccurrenceId() {
      final candidates = [
        meta['occurrence_id'],
        meta['occurrenceId'],
        meta['occurrenceID'],
      ];
      for (final c in candidates) {
        if (c != null && c.toString().trim().isNotEmpty) {
          return c.toString().trim();
        }
      }
      if (meta['occurrences'] is List &&
          (meta['occurrences'] as List).isNotEmpty) {
        final first = (meta['occurrences'] as List).first;
        if (first is Map) {
          final id = first['occurrence_id'] ?? first['id'];
          if (id != null && id.toString().trim().isNotEmpty) {
            return id.toString().trim();
          }
        }
      }
      return '';
    }

    String extractEventTitle() {
      final candidates = [
        meta['event_title'],
        meta['eventTitle'],
        meta['title'],
        notification.title,
      ];
      for (final c in candidates) {
        if (c != null && c.toString().trim().isNotEmpty) {
          return c.toString().trim();
        }
      }
      return '';
    }

    // Helper to safely extract circular ID
    String extractCircularId() {
      final candidates = [
        meta['circular_id'],
        meta['circularId'],
        if (notification.referenceType?.toLowerCase().contains('circular') ==
            true)
          notification.referenceId,
      ];
      for (final c in candidates) {
        if (c != null && c.toString().trim().isNotEmpty) {
          return c.toString().trim();
        }
      }
      return '';
    }

    // Helper to safely extract post ID
    String extractPostId() {
      final candidates = [
        meta['post_id'],
        meta['postId'],
        meta['post_scroll_id'],
        meta['postScrollId'],
        if (notification.referenceType?.toLowerCase().contains('post') == true)
          notification.referenceId,
      ];
      for (final c in candidates) {
        if (c != null && c.toString().trim().isNotEmpty) {
          return c.toString().trim();
        }
      }
      return '';
    }

    // Helper to safely extract store order ID
    String extractOrderId() {
      final candidates = [
        meta['order_id'],
        meta['orderId'],
        meta['orderID'],
        meta['order_number'],
        meta['orderNumber'],
        if (notification.referenceType?.toLowerCase().contains('order') ==
                true ||
            meta['reference_type']?.toString().toLowerCase().contains(
                  'order',
                ) ==
                true ||
            rawDest.toLowerCase().contains('order') ||
            rawType.contains('order') ||
            rawCategory.contains('order')) ...[
          meta['reference_id'],
          meta['referenceId'],
          meta['ref_id'],
          notification.referenceId,
          meta['id'],
        ],
      ];
      for (final c in candidates) {
        if (c != null && c.toString().trim().isNotEmpty) {
          return c.toString().trim();
        }
      }
      return '';
    }

    // Helper to safely extract store product ID
    String extractProductId() {
      final candidates = [
        meta['product_id'],
        meta['productId'],
        meta['productID'],
        if (notification.referenceType?.toLowerCase().contains('product') ==
                true ||
            meta['reference_type']?.toString().toLowerCase().contains(
                  'product',
                ) ==
                true ||
            rawDest.toLowerCase().contains('product') ||
            rawType.contains('product') ||
            rawCategory.contains('product')) ...[
          meta['reference_id'],
          meta['referenceId'],
          meta['ref_id'],
          notification.referenceId,
          meta['id'],
        ],
      ];
      for (final c in candidates) {
        if (c != null && c.toString().trim().isNotEmpty) {
          return c.toString().trim();
        }
      }
      return '';
    }

    void safePush(String routeName, {Object? arguments}) {
      try {
        final navState =
            DeepLinkService.instance.navigatorKey.currentState ??
            Navigator.maybeOf(context);
        if (navState != null) {
          navState.pushNamed(routeName, arguments: arguments);
        } else {
          Navigator.of(context).pushNamed(routeName, arguments: arguments);
        }
      } catch (e) {
        debugPrint(
          '[NotificationRouterHelper] Error pushing route $routeName: $e',
        );
        try {
          final navState =
              DeepLinkService.instance.navigatorKey.currentState ??
              Navigator.maybeOf(context);
          navState?.pushNamed(AppRoutes.home);
        } catch (_) {}
      }
    }

    bool isPeersGlobalGenieAccount() {
      final candidates = <String>[
        notification.title,
        notification.body,
        notification.message,
        meta['title']?.toString() ?? '',
        meta['body']?.toString() ?? '',
        meta['message']?.toString() ?? '',
        meta['author_name']?.toString() ?? '',
        meta['actor_name']?.toString() ?? '',
        meta['member_name']?.toString() ?? '',
        meta['user_name']?.toString() ?? '',
        meta['sender_name']?.toString() ?? '',
        meta['peer_name']?.toString() ?? '',
        meta['profile_name']?.toString() ?? '',
        fromUser?['name']?.toString() ?? '',
        fromUser?['full_name']?.toString() ?? '',
      ];
      return candidates.any(
        (c) => c.toLowerCase().contains('peers global genie'),
      );
    }

    final postTypes = {
      rawType,
      rawCategory,
      meta['type'],
      meta['activity_type'],
      meta['notification_type'],
    }.map((value) => value.toString().trim().toLowerCase());
    final comment =
        postTypes.contains('post_comment') ||
        postTypes.contains('comment_post');
    final postDetail =
        normalizedDest == '/post-detail' || normalizedDest == '/post-details';
    final hasComment = (meta['comment_id']?.toString().trim() ?? '').isNotEmpty;
    final hasLike = (meta['like_id']?.toString().trim() ?? '').isNotEmpty;
    if (comment ||
        postTypes.contains('post_like') ||
        postTypes.contains('like_post') ||
        (postDetail && (hasComment || hasLike))) {
      final id = extractPostId();
      if (id.isNotEmpty) {
        final navigator =
            DeepLinkService.instance.navigatorKey.currentState ??
            Navigator.of(context);
        navigator.push(
          MaterialPageRoute<void>(
            builder: (_) => NotificationPostScreen(
              postId: id,
              openComments: comment || hasComment,
            ),
          ),
        );
        return;
      }
    }

    // Notifications for posts from Peers Global Genie (any env/ID) should open
    // directly on the Timeline with auto-scroll instead of its member profile.
    if (isPeersGlobalGenieAccount()) {
      final postId = extractPostId();
      if (postId.isNotEmpty) {
        final isOpenComments =
            rawType == 'post_comment' ||
            rawCategory == 'post_comment' ||
            meta['comment_id'] != null;
        safePush(
          AppRoutes.home,
          arguments: {
            'highlightPostId': postId,
            'postId': postId,
            if (isOpenComments) 'openComments': true,
          },
        );
        return;
      }
    }

    // AutoPay notifications: open Membership screen & reload subscription + profile.
    final autopaySubId = (meta['autopay_subscription_id'] ?? '')
        .toString()
        .trim();
    if (rawType.startsWith('autopay_') ||
        rawCategory.startsWith('autopay_') ||
        autopaySubId.isNotEmpty) {
      try {
        context.read<AutoPayBloc>().add(const AutoPayLoadRequested());
      } catch (_) {}
      try {
        context.read<ProfileBloc>().add(const ProfileRefreshRequested());
      } catch (_) {}
      safePush(AppRoutes.membershipPaywall);
      return;
    }

    void routeToCertification() {
      final certType =
          (meta['certification_type'] ??
                  meta['certificate_type'] ??
                  meta['cert_type'] ??
                  meta['type'] ??
                  '')
              .toString()
              .toLowerCase();

      final combined = [
        certType,
        rawDest,
        rawCategory,
        rawType,
        notification.title,
        notification.body,
        notification.message,
        meta['title'],
        meta['body'],
        meta['notification_type'],
        meta['category'],
        meta['screen'],
        meta['tap_destination'],
      ].where((e) => e != null).join(' ').toLowerCase();

      if (combined.contains('leader')) {
        safePush(AppRoutes.leadershipCertificate);
      } else {
        safePush(AppRoutes.entrepreneurCertificate);
      }
    }

    void routeToEvent({bool? forceFeedback}) {
      final eventId = extractEventId();
      final eventTypeMeta = (meta['event_type'] ?? meta['eventType'] ?? '')
          .toString()
          .toLowerCase();
      final eventCatMeta =
          (meta['event_category'] ?? meta['eventCategory'] ?? '')
              .toString()
              .toLowerCase();
      final isSpeedMeta =
          meta['is_speed_networking'] == true ||
          meta['isSpeedNetworking'] == true ||
          eventTypeMeta.contains('speed') ||
          eventCatMeta.contains('speed');
      if (isSpeedMeta ||
          combinedLower.contains('speed networking') ||
          combinedLower.contains('speed collaboration') ||
          rawType.contains('speed_networking') ||
          rawType.contains('speed_collab')) {
        safePush(
          AppRoutes.speedNetworkingLobby,
          arguments: eventId.isNotEmpty ? {'eventId': eventId} : null,
        );
        return;
      }
      final isFeedback =
          forceFeedback ??
          (normalizedDest.contains('feedback') ||
              rawType.contains('feedback') ||
              rawCategory.contains('feedback') ||
              (meta['screen']?.toString().toLowerCase().contains('feedback') ??
                  false) ||
              (meta['navigation_screen']?.toString().toLowerCase().contains(
                    'feedback',
                  ) ??
                  false) ||
              (meta['tap_destination']?.toString().toLowerCase().contains(
                    'feedback',
                  ) ??
                  false) ||
              (meta['activity_type']?.toString().toLowerCase().contains(
                    'feedback',
                  ) ??
                  false));

      if (!isFeedback &&
          AppRouter.routeObserver.isShowingEvent(
            eventId,
            extractOccurrenceId(),
          )) {
        return;
      }
      if (eventId.isNotEmpty) {
        safePush(
          AppRoutes.eventDetail,
          arguments: {
            'event_id': eventId,
            'occurrence_id': extractOccurrenceId(),
            'event_title': extractEventTitle(),
            'open_feedback': isFeedback,
            'notification_id': notification.id,
          },
        );
      } else {
        safePush(AppRoutes.events);
      }
    }

    void routeToCircle() {
      final circleId = extractCircleId();
      final circleName = extractCircleName();
      final status = (meta['status'] ?? '').toString().toLowerCase();
      final requestId =
          (meta['circle_join_request_id'] ?? meta['request_id'] ?? '')
              .toString();

      final isCircleChat =
          normalizedDest.contains('circle-chat') ||
          normalizedDest.contains('circle-leadership-chat') ||
          rawType.contains('circle_chat') ||
          rawType.contains('circle_leadership') ||
          ((rawCategory.contains('chat') ||
                  rawType.contains('chat') ||
                  rawDest.toLowerCase().contains('chat')) &&
              circleId.isNotEmpty);

      if (isCircleChat) {
        final isLeadership =
            normalizedDest.contains('leadership') ||
            rawType.contains('leadership') ||
            meta['is_leadership'] == true ||
            meta['chat_type'] == 'leadership';
        if (circleId.isNotEmpty) {
          if (isLeadership) {
            safePush(
              AppRoutes.circleLeadershipChat,
              arguments: {'circle_id': circleId, 'circle_name': circleName},
            );
          } else {
            safePush(
              AppRoutes.circleChat,
              arguments: {'circle_id': circleId, 'circle_name': circleName},
            );
          }
        } else {
          safePush(AppRoutes.circles);
        }
        return;
      }

      // Check if it's a join request that is not yet member confirmed
      if (requestId.isNotEmpty &&
          status != 'circle_member' &&
          status != 'approved') {
        safePush(
          AppRoutes.joinRequestStatus,
          arguments: {'requestId': requestId, 'circleName': circleName},
        );
        return;
      }

      if (circleId.isNotEmpty) {
        safePush(
          AppRoutes.circleDetails,
          arguments: {'circle_id': circleId, 'circle_name': circleName},
        );
      } else {
        safePush(AppRoutes.circles);
      }
    }

    final bool isEventNotification =
        rawDest.toLowerCase().contains('event') ||
        normalizedDest.contains('event') ||
        rawType.contains('event') ||
        rawCategory.contains('event') ||
        (meta['activity_type']?.toString().toLowerCase().contains('event') ??
            false) ||
        (meta['screen']?.toString().toLowerCase().contains('event') ?? false) ||
        (meta['navigation_screen']?.toString().toLowerCase().contains(
              'event',
            ) ??
            false) ||
        (meta['tap_destination']?.toString().toLowerCase().contains('event') ??
            false) ||
        (meta['reference_type']?.toString().toLowerCase().contains('event') ??
            false) ||
        (notification.referenceType?.toLowerCase().contains('event') ??
            false) ||
        (meta['event_id'] != null &&
            meta['event_id'].toString().trim().isNotEmpty) ||
        (meta['eventId'] != null &&
            meta['eventId'].toString().trim().isNotEmpty) ||
        ((notification.title.toLowerCase().contains('event') ||
                notification.body.toLowerCase().contains('event') ||
                notification.message.toLowerCase().contains('event') ||
                (meta['title']?.toString().toLowerCase().contains('event') ??
                    false) ||
                (meta['body']?.toString().toLowerCase().contains('event') ??
                    false)) &&
            extractEventId().isNotEmpty);

    final bool isCircleNotification =
        rawDest.toLowerCase().contains('circle') ||
        normalizedDest.contains('circle') ||
        rawType.contains('circle') ||
        rawCategory.contains('circle') ||
        (meta['activity_type']?.toString().toLowerCase().contains('circle') ??
            false) ||
        (meta['screen']?.toString().toLowerCase().contains('circle') ??
            false) ||
        (meta['navigation_screen']?.toString().toLowerCase().contains(
              'circle',
            ) ??
            false) ||
        (meta['tap_destination']?.toString().toLowerCase().contains('circle') ??
            false) ||
        (meta['reference_type']?.toString().toLowerCase().contains('circle') ??
            false) ||
        (notification.referenceType?.toLowerCase().contains('circle') ??
            false) ||
        (meta['circle_id'] != null &&
            meta['circle_id'].toString().trim().isNotEmpty) ||
        (meta['circleId'] != null &&
            meta['circleId'].toString().trim().isNotEmpty) ||
        ((notification.title.toLowerCase().contains('circle') ||
                notification.body.toLowerCase().contains('circle') ||
                notification.message.toLowerCase().contains('circle') ||
                (meta['title']?.toString().toLowerCase().contains('circle') ??
                    false) ||
                (meta['body']?.toString().toLowerCase().contains('circle') ??
                    false)) &&
            extractCircleId().isNotEmpty);

    // ═════════════════════════════════════════════════════════════════════════
    // Priority 1: Destination Screen Path Routing
    // ═════════════════════════════════════════════════════════════════════════
    if (rawDest.isNotEmpty && rawDest != 'FLUTTER_NOTIFICATION_CLICK') {
      // ── Store & Order Destinations ──
      if (normalizedDest == '/store' ||
          normalizedDest == '/peers-store' ||
          normalizedDest == '/store/home' ||
          normalizedDest == '/peers_store') {
        safePush(AppRoutes.storeHome);
        return;
      } else if (normalizedDest == '/store/cart' ||
          normalizedDest == '/cart' ||
          normalizedDest == '/my-cart') {
        safePush(AppRoutes.storeCart);
        return;
      } else if (normalizedDest == '/store/wishlist' ||
          normalizedDest == '/wishlist' ||
          normalizedDest == '/my-wishlist') {
        safePush(AppRoutes.storeWishlist);
        return;
      } else if (normalizedDest == '/store/orders' ||
          normalizedDest == '/my-orders' ||
          normalizedDest == '/orders' ||
          normalizedDest == '/store-orders') {
        safePush(AppRoutes.myOrders);
        return;
      } else if (normalizedDest == '/store/order-detail' ||
          normalizedDest == '/order-detail' ||
          normalizedDest == '/order-details' ||
          normalizedDest == '/order' ||
          normalizedDest.contains('/store/order') ||
          normalizedDest.contains('/order/')) {
        final orderId = extractOrderId();
        if (orderId.isNotEmpty) {
          safePush(AppRoutes.orderDetail, arguments: orderId);
        } else {
          safePush(AppRoutes.myOrders);
        }
        return;
      } else if (normalizedDest == '/store/product-detail' ||
          normalizedDest == '/product-detail' ||
          normalizedDest == '/product-details' ||
          normalizedDest == '/product' ||
          normalizedDest.contains('/store/product') ||
          normalizedDest.contains('/product/')) {
        final productId = extractProductId();
        if (productId.isNotEmpty) {
          safePush(
            AppRoutes.productDetail,
            arguments: {'productId': productId},
          );
        } else {
          safePush(AppRoutes.storeHome);
        }
        return;
      } else if (normalizedDest == '/store/products' ||
          normalizedDest == '/store/catalog' ||
          normalizedDest == '/products' ||
          normalizedDest == '/catalog') {
        final catId = (meta['category_id'] ?? meta['categoryId'])?.toString();
        final catName =
            (meta['category_name'] ?? meta['categoryName'] ?? meta['category'])
                ?.toString();
        safePush(
          AppRoutes.productList,
          arguments: {'categoryId': catId, 'categoryName': catName},
        );
        return;
      } else if (normalizedDest == '/certification' ||
          normalizedDest == '/certifications' ||
          normalizedDest == '/certificate' ||
          normalizedDest == '/certificates' ||
          normalizedDest == '/certification-approved' ||
          normalizedDest == '/certification-rejected' ||
          normalizedDest == '/certification-under-review' ||
          normalizedDest == '/certification-submitted' ||
          normalizedDest == '/leadership-certificate' ||
          normalizedDest == '/leadership-certification' ||
          normalizedDest == '/entrepreneur-certificate' ||
          normalizedDest == '/entrepreneur-certification' ||
          rawDest.toLowerCase().contains('certification') ||
          rawDest.toLowerCase().contains('certificate')) {
        routeToCertification();
        return;
      } else if (normalizedDest == '/follow-requested' ||
          normalizedDest == '/followers' ||
          normalizedDest == '/my-followers') {
        final peerId = extractPeerId();
        safePush(
          AppRoutes.followers,
          arguments: {if (peerId.isNotEmpty) 'highlightPeerId': peerId},
        );
        return;
      } else if (normalizedDest == '/who-viewed-my-profile' ||
          normalizedDest == '/who-viewed-profile' ||
          normalizedDest == '/profile-views' ||
          normalizedDest == '/profile/views' ||
          normalizedDest == '/profile-view' ||
          normalizedDest == '/profile/view' ||
          normalizedDest == '/profile-viewed' ||
          normalizedDest == '/who_viewed_my_profile' ||
          normalizedDest == '/who_viewed_profile') {
        final peerId = extractPeerId();
        safePush(
          AppRoutes.whoViewedMyProfile,
          arguments: {if (peerId.isNotEmpty) 'highlightPeerId': peerId},
        );
        return;
      } else if (normalizedDest == '/connection-requests' ||
          normalizedDest == '/peer-requests' ||
          normalizedDest == '/pending-requests' ||
          normalizedDest == '/requests') {
        safePush(AppRoutes.peerRequests);
        return;
      } else if (normalizedDest == '/connections' ||
          normalizedDest == '/my-connections' ||
          normalizedDest == '/peers' ||
          normalizedDest == '/my-peers') {
        final peerId = extractPeerId();
        if (peerId.isNotEmpty) {
          safePush(AppRoutes.peerProfile, arguments: peerId);
        } else {
          safePush(AppRoutes.connections);
        }
        return;
      } else if (normalizedDest == '/profile' ||
          normalizedDest == '/my-profile') {
        final postId = extractPostId();
        if (postId.isNotEmpty) {
          safePush(
            AppRoutes.home,
            arguments: {'highlightPostId': postId, 'postId': postId},
          );
        } else {
          safePush(AppRoutes.profile);
        }
        return;
      } else if (isPostRestored) {
        final postId = extractPostId();
        safePush(
          AppRoutes.home,
          arguments: {
            if (postId.isNotEmpty) 'highlightPostId': postId,
            if (postId.isNotEmpty) 'postId': postId,
          },
        );
        return;
      } else if (normalizedDest == '/deactivated-posts' ||
          normalizedDest == '/deactivated-post' ||
          normalizedDest == '/posts/deactivated' ||
          rawType.contains('deactivat') ||
          rawCategory.contains('deactivat')) {
        safePush(AppRoutes.deactivatedPosts);
        return;
      } else if (normalizedDest == '/post-detail' ||
          normalizedDest == '/post-details' ||
          normalizedDest == '/post') {
        final postId = extractPostId();
        final isOpenComments =
            rawType == 'post_comment' ||
            rawCategory == 'post_comment' ||
            meta['comment_id'] != null;

        // If it's a like or comment notification on my post, scroll to it on Timeline
        if (rawType == 'post_like' ||
            rawType == 'post_comment' ||
            rawCategory == 'post_like' ||
            rawCategory == 'post_comment' ||
            meta['type'] == 'post_like' ||
            meta['type'] == 'post_comment' ||
            meta['activity_type'] == 'post_like' ||
            meta['activity_type'] == 'post_comment') {
          safePush(
            AppRoutes.home,
            arguments: {
              if (postId.isNotEmpty) 'highlightPostId': postId,
              if (postId.isNotEmpty) 'postId': postId,
              'openComments': isOpenComments,
            },
          );
          return;
        }

        final peerId = extractPeerId();
        if (peerId.isNotEmpty && !isOwnAccount(peerId)) {
          safePush(
            AppRoutes.peerProfile,
            arguments: {
              'peerId': peerId,
              if (postId.isNotEmpty) 'postId': postId,
            },
          );
        } else {
          safePush(
            AppRoutes.home,
            arguments: {
              if (postId.isNotEmpty) 'highlightPostId': postId,
              if (postId.isNotEmpty) 'postId': postId,
              'openComments': isOpenComments,
            },
          );
        }
        return;
      } else if (normalizedDest == '/peer-profile' ||
          normalizedDest == '/member-profile' ||
          normalizedDest == '/peer' ||
          normalizedDest == '/member') {
        final peerId = extractPeerId();
        final postId = extractPostId();
        if (peerId.isNotEmpty && isOwnAccount(peerId)) {
          if (postId.isNotEmpty) {
            safePush(
              AppRoutes.home,
              arguments: {'highlightPostId': postId, 'postId': postId},
            );
          } else {
            safePush(AppRoutes.profile);
          }
        } else if (peerId.isNotEmpty) {
          safePush(
            AppRoutes.peerProfile,
            arguments: {
              'peerId': peerId,
              if (postId.isNotEmpty) 'postId': postId,
            },
          );
        } else {
          safePush(AppRoutes.connections);
        }
        return;
      } else if (normalizedDest == '/circle-chat' ||
          normalizedDest == '/circle_chat' ||
          normalizedDest == '/circle-leadership-chat' ||
          normalizedDest == '/circle_leadership_chat') {
        final circleId = extractCircleId();
        final isLeadership =
            normalizedDest.contains('leadership') ||
            meta['is_leadership'] == true ||
            meta['chat_type'] == 'leadership';
        final circleName = meta['circle_name'] ?? meta['name'] ?? meta['title'];

        if (circleId.isNotEmpty) {
          if (isLeadership) {
            safePush(
              AppRoutes.circleLeadershipChat,
              arguments: {
                'circle_id': circleId,
                'circle_name': circleName?.toString(),
              },
            );
          } else {
            safePush(
              AppRoutes.circleChat,
              arguments: {
                'circle_id': circleId,
                'circle_name': circleName?.toString(),
              },
            );
          }
          return;
        }
        safePush(AppRoutes.circles);
        return;
      } else if (normalizedDest == '/chats' ||
          normalizedDest == '/chat-hub' ||
          normalizedDest == '/messages' ||
          normalizedDest == '/chat-list' ||
          normalizedDest == '/chat' ||
          normalizedDest == '/message' ||
          normalizedDest == '/direct-chat' ||
          normalizedDest == '/direct_chat' ||
          normalizedDest == '/direct-message' ||
          normalizedDest == '/direct_message' ||
          normalizedDest == '/dm' ||
          normalizedDest == '/chat-room' ||
          normalizedDest == '/chat-messages') {
        final circleId = extractCircleId();
        final isLeadership =
            meta['is_leadership'] == true || meta['chat_type'] == 'leadership';
        final circleName = meta['circle_name'] ?? meta['title'];

        // If explicitly a circle message payload or circle chat destination
        if (circleId.isNotEmpty &&
            (meta.containsKey('circle_id') ||
                meta.containsKey('circleId') ||
                normalizedDest.contains('circle'))) {
          if (isLeadership) {
            safePush(
              AppRoutes.circleLeadershipChat,
              arguments: {
                'circle_id': circleId,
                'circle_name': circleName?.toString(),
              },
            );
          } else {
            safePush(
              AppRoutes.circleChat,
              arguments: {
                'circle_id': circleId,
                'circle_name': circleName?.toString(),
              },
            );
          }
          return;
        }

        final peerId = extractPeerId();
        final chatId = meta['chat_id'] ?? meta['conversation_id'];
        final peerName =
            meta['peer_name'] ??
            meta['sender_name'] ??
            meta['user_name'] ??
            meta['name'] ??
            fromUser?['name'] ??
            (notification.title.toLowerCase().startsWith('new message from')
                ? notification.title.substring(17).trim()
                : (notification.title.isNotEmpty ? notification.title : null));
        final peerAvatar =
            meta['peer_avatar'] ??
            meta['avatar_url'] ??
            fromUser?['profile_photo_url'] ??
            meta['profile_photo_url'];

        if (peerId.isNotEmpty ||
            (chatId != null && chatId.toString().isNotEmpty)) {
          safePush(
            AppRoutes.directChat,
            arguments: {
              'chat_id': chatId?.toString(),
              'peer_id': peerId.isNotEmpty ? peerId : null,
              'peer_name': peerName?.toString(),
              'peer_avatar': peerAvatar?.toString(),
            },
          );
          return;
        }
        safePush(AppRoutes.chatList);
        return;
      } else if (normalizedDest == '/membership-paywall' ||
          normalizedDest == '/paywall' ||
          normalizedDest == '/renew' ||
          normalizedDest == '/membership') {
        safePush(AppRoutes.profile, arguments: {'highlightMembership': true});
        return;
      } else if (normalizedDest == '/business-deals' ||
          normalizedDest == '/deals' ||
          normalizedDest == '/activity-business-deal') {
        safePush(AppRoutes.businessDeals, arguments: BusinessDealTab.received);
        return;
      } else if (normalizedDest == '/referrals' ||
          normalizedDest == '/my-referrals') {
        safePush(AppRoutes.referrals, arguments: ReferralTab.received);
        return;
      } else if (normalizedDest == '/testimonials' ||
          normalizedDest == '/my-testimonials') {
        safePush(AppRoutes.testimonials, arguments: TestimonialTab.received);
        return;
      } else if (normalizedDest == '/p2p-meetings' ||
          normalizedDest == '/activity-p2p-meeting' ||
          normalizedDest == '/meetings' ||
          normalizedDest == '/1-on-1') {
        // Route to the correct P2P tab based on notification type
        if (rawType.contains('reschedule') ||
            rawCategory.contains('reschedule')) {
          safePush(
            AppRoutes.p2pMeetings,
            arguments: {'initialTabIndex': 1, 'initialSubTabIndex': 2},
          );
        } else if (rawType.contains('request') ||
            rawCategory.contains('request') ||
            rawType == 'p2p_meeting_accepted' ||
            rawType == 'p2p_meeting_rejected' ||
            rawType == 'p2p_meeting_cancelled') {
          safePush(
            AppRoutes.p2pMeetings,
            arguments: {'initialTabIndex': 1, 'initialSubTabIndex': 0},
          );
        } else {
          safePush(
            AppRoutes.p2pMeetings,
            arguments: {'initialTabIndex': 0, 'initialSubTabIndex': 0},
          );
        }
        return;
      } else if (normalizedDest == '/leaderboard' ||
          normalizedDest == '/leaderboards') {
        safePush(AppRoutes.leaderboard);
        return;
      } else if (normalizedDest == '/badges' ||
          normalizedDest == '/my-badges' ||
          normalizedDest == '/milestones' ||
          normalizedDest == '/coin-milestones' ||
          normalizedDest == '/badges/lives-impacted' ||
          normalizedDest == '/my-badges/lives-impacted' ||
          normalizedDest == '/badges-lives-impacted' ||
          normalizedDest == '/lives-impacted-badges' ||
          normalizedDest == '/badges/peers-introduced' ||
          normalizedDest == '/my-badges/peers-introduced' ||
          normalizedDest == '/badges-peers-introduced' ||
          normalizedDest == '/peers-introduced-badges') {
        final tabRaw =
            (meta['tab'] ??
                    meta['section'] ??
                    meta['badge_type'] ??
                    meta['category'] ??
                    normalizedDest)
                .toString()
                .toLowerCase();
        final isPeersIntro =
            tabRaw == '1' ||
            tabRaw.contains('peer') ||
            tabRaw.contains('intro') ||
            tabRaw.contains('member');
        safePush(
          AppRoutes.badges,
          arguments: {'initialTabIndex': isPeersIntro ? 1 : 0},
        );
        return;
      } else if (normalizedDest == '/wallet' ||
          normalizedDest == '/coins' ||
          normalizedDest == '/my-coins') {
        safePush(AppRoutes.coins);
        return;
      } else if (normalizedDest == '/claim-coins' ||
          normalizedDest == '/claim-your-coin') {
        safePush(AppRoutes.claimYourCoin, arguments: 1);
        return;
      } else if (normalizedDest == '/circulars' ||
          normalizedDest == '/circular') {
        final circularId = extractCircularId();
        safePush(
          AppRoutes.circulars,
          arguments: circularId.isNotEmpty ? circularId : null,
        );
        return;
      } else if (normalizedDest == '/support' ||
          normalizedDest == '/ticket-history' ||
          normalizedDest == '/tickets') {
        safePush(AppRoutes.ticketHistory);
        return;
      } else if (normalizedDest == '/life-impact' ||
          normalizedDest == '/impact' ||
          normalizedDest == '/impact-received') {
        safePush(AppRoutes.lifeImpact, arguments: 0);
        return;
      } else if (normalizedDest == '/events' ||
          normalizedDest == '/event' ||
          normalizedDest == '/event-detail' ||
          normalizedDest == '/event-details' ||
          normalizedDest == '/events-detail' ||
          normalizedDest == '/events-details' ||
          normalizedDest == '/event-feedback' ||
          normalizedDest == '/event_feedback' ||
          normalizedDest == '/post-event-feedback' ||
          normalizedDest.contains('event')) {
        routeToEvent();
        return;
      } else if (normalizedDest == '/notifications') {
        safePush(AppRoutes.notifications);
        return;
      } else if (normalizedDest == '/circles' ||
          normalizedDest == '/my-circles' ||
          normalizedDest == '/circle' ||
          normalizedDest == '/circle-details' ||
          normalizedDest == '/circle-detail' ||
          normalizedDest == '/circle-join-requests' ||
          normalizedDest == '/circle-join-request' ||
          (normalizedDest.contains('circle') &&
              !normalizedDest.contains('circle-chat'))) {
        routeToCircle();
        return;
      } else if (normalizedDest == '/ask-response-received' ||
          normalizedDest == '/ask-responses' ||
          normalizedDest == '/ask-response') {
        final askId = extractAskId();
        if (askId.isNotEmpty) {
          safePush(
            AppRoutes.askResponses,
            arguments: {
              'askId': askId,
              'title': (meta['ask_title'] ?? meta['title'] ?? '').toString(),
            },
          );
        } else {
          safePush(AppRoutes.openAsks, arguments: {'initialTabIndex': 2});
        }
        return;
      } else if (normalizedDest == '/ask-published-match' ||
          normalizedDest == '/ask-matches' ||
          normalizedDest == '/ask-match') {
        final askId = extractAskId();
        final flowCode = extractFlowCode();
        safePush(
          AppRoutes.openAsks,
          arguments: {
            'initialTabIndex': 1,
            if (askId.isNotEmpty) 'highlightAskId': askId,
            if (flowCode.isNotEmpty) 'flowCode': flowCode,
          },
        );
        return;
      } else if (normalizedDest == '/post-details' ||
          normalizedDest == '/post-detail' ||
          normalizedDest == '/post') {
        final peerId = extractPeerId();
        final postId = extractPostId();
        if (peerId.isNotEmpty && !isOwnAccount(peerId)) {
          safePush(
            AppRoutes.peerProfile,
            arguments: {
              'peerId': peerId,
              if (postId.isNotEmpty) 'postId': postId,
            },
          );
        } else {
          safePush(
            AppRoutes.home,
            arguments: {
              if (postId.isNotEmpty) 'highlightPostId': postId,
              if (postId.isNotEmpty) 'postId': postId,
            },
          );
        }
        return;
      } else if (normalizedDest == '/open-asks' ||
          normalizedDest == '/asks' ||
          normalizedDest == '/ask' ||
          normalizedDest == '/peers-feed' ||
          normalizedDest == '/feed') {
        final askId = extractAskId();
        final flowCode = extractFlowCode();
        safePush(
          AppRoutes.openAsks,
          arguments: {
            'initialTabIndex': 1,
            if (askId.isNotEmpty) 'highlightAskId': askId,
            if (flowCode.isNotEmpty) 'flowCode': flowCode,
          },
        );
        return;
      } else if (normalizedDest == '/my-asks') {
        final askId = extractAskId();
        final flowCode = extractFlowCode();
        safePush(
          AppRoutes.openAsks,
          arguments: {
            'initialTabIndex': 2,
            if (askId.isNotEmpty) 'highlightAskId': askId,
            if (flowCode.isNotEmpty) 'flowCode': flowCode,
          },
        );
        return;
      } else if (normalizedDest == '/vyapaar-jagat-story' ||
          normalizedDest == '/story' ||
          normalizedDest == '/story-submissions') {
        safePush(AppRoutes.vyapaarJagatStory);
        return;
      } else if (normalizedDest == '/add-p2p-meeting' ||
          normalizedDest == '/add_p2p_meeting' ||
          normalizedDest == '/create-p2p-meeting' ||
          normalizedDest == '/p2p-meeting-create' ||
          normalizedDest == '/p2p-create') {
        safePush(AppRoutes.addP2pMeeting);
        return;
      } else if (normalizedDest == '/add-referral' ||
          normalizedDest == '/add_referral' ||
          normalizedDest == '/give-referral' ||
          normalizedDest == '/give_referral' ||
          normalizedDest == '/create-referral') {
        safePush(AppRoutes.addReferral);
        return;
      } else if (normalizedDest == '/add-business-deal' ||
          normalizedDest == '/add_business_deal' ||
          normalizedDest == '/create-deal' ||
          normalizedDest == '/create-business-deal') {
        safePush(AppRoutes.addBusinessDeal);
        return;
      } else if (normalizedDest == '/add-testimonial' ||
          normalizedDest == '/add_testimonial' ||
          normalizedDest == '/create-testimonial' ||
          normalizedDest == '/give-testimonial') {
        safePush(AppRoutes.addTestimonial);
        return;
      } else if (normalizedDest == '/create-post' ||
          normalizedDest == '/create_post' ||
          normalizedDest == '/add-post' ||
          normalizedDest == '/new-post' ||
          normalizedDest == '/success-story' ||
          normalizedDest == '/post-create') {
        safePush(AppRoutes.createPost);
        return;
      } else if (normalizedDest == '/post-ask' ||
          normalizedDest == '/post_ask' ||
          normalizedDest == '/create-ask' ||
          normalizedDest == '/ask-types') {
        safePush(AppRoutes.askTypes);
        return;
      } else if (normalizedDest == '/add-collaboration' ||
          normalizedDest == '/create-collaboration' ||
          normalizedDest == '/collaborations') {
        safePush(AppRoutes.addCollaboration);
        return;
      } else if (normalizedDest == '/polaroid-refer-and-earn' ||
          normalizedDest == '/refer-and-earn') {
        safePush(AppRoutes.polaroidReferAndEarn);
        return;
      } else if (normalizedDest == '/matches' ||
          normalizedDest == '/find-peers' ||
          normalizedDest == '/peer-matches') {
        safePush(AppRoutes.matches);
        return;
      } else if (normalizedDest == '/near-me') {
        final nav =
            DeepLinkService.instance.navigatorKey.currentState ??
            Navigator.maybeOf(context);
        if (nav != null) AppNavigationService.instance.openNearMe(nav);
        return;
      } else if (normalizedDest == '/invite-contacts') {
        safePush(AppRoutes.inviteContacts);
        return;
      }
    }

    // ═════════════════════════════════════════════════════════════════════════
    // Priority 2: Category / Type Based Matching
    // ═════════════════════════════════════════════════════════════════════════
    // ── Store & Order Notification Handlers ──
    final bool isOrderNotification =
        rawType.contains('order') ||
        rawCategory.contains('order') ||
        (notification.referenceType?.toLowerCase().contains('order') ??
            false) ||
        (meta['order_id'] != null &&
            meta['order_id'].toString().trim().isNotEmpty) ||
        (meta['orderId'] != null &&
            meta['orderId'].toString().trim().isNotEmpty);

    if (isOrderNotification) {
      final orderId = extractOrderId();
      if (orderId.isNotEmpty) {
        safePush(AppRoutes.orderDetail, arguments: orderId);
      } else {
        safePush(AppRoutes.myOrders);
      }
      return;
    }

    final bool isProductNotification =
        rawType.contains('product') ||
        rawCategory.contains('product') ||
        (notification.referenceType?.toLowerCase().contains('product') ??
            false) ||
        (meta['product_id'] != null &&
            meta['product_id'].toString().trim().isNotEmpty) ||
        (meta['productId'] != null &&
            meta['productId'].toString().trim().isNotEmpty);

    if (isProductNotification) {
      final productId = extractProductId();
      if (productId.isNotEmpty) {
        safePush(AppRoutes.productDetail, arguments: {'productId': productId});
      } else {
        safePush(AppRoutes.storeHome);
      }
      return;
    }

    if (rawType.contains('cart') || rawCategory.contains('cart')) {
      safePush(AppRoutes.storeCart);
      return;
    }

    if (rawType.contains('wishlist') || rawCategory.contains('wishlist')) {
      safePush(AppRoutes.storeWishlist);
      return;
    }

    if (rawType.contains('store') ||
        rawCategory.contains('store') ||
        (notification.referenceType?.toLowerCase().contains('store') ??
            false)) {
      safePush(AppRoutes.storeHome);
      return;
    }

    // Check if certification notification
    if (rawCategory.contains('certification') ||
        rawCategory.contains('certificate') ||
        rawType.contains('certification') ||
        rawType.contains('certificate') ||
        (meta['notification_type']?.toString().toLowerCase().contains(
              'certification',
            ) ??
            false) ||
        (meta['notification_type']?.toString().toLowerCase().contains(
              'certificate',
            ) ??
            false) ||
        (meta['category']?.toString().toLowerCase().contains('certification') ??
            false) ||
        (meta['category']?.toString().toLowerCase().contains('certificate') ??
            false) ||
        (meta['screen']?.toString().toLowerCase().contains('certification') ??
            false) ||
        (meta['screen']?.toString().toLowerCase().contains('certificate') ??
            false) ||
        notification.title.toLowerCase().contains('certification') ||
        notification.title.toLowerCase().contains('certificate') ||
        notification.body.toLowerCase().contains('certification') ||
        notification.body.toLowerCase().contains('certificate')) {
      routeToCertification();
      return;
    }

    // Check if event feedback notification
    if (rawCategory == 'post_event_feedback' ||
        rawType == 'post_event_feedback' ||
        rawType == 'event_feedback' ||
        rawCategory == 'event_feedback' ||
        (meta['activity_type']?.toString().toLowerCase() ==
            'post_event_feedback') ||
        (meta['screen']?.toString().toLowerCase() == 'event_feedback') ||
        (meta['navigation_screen']?.toString().toLowerCase() ==
            'event_feedback') ||
        (meta['tap_destination']?.toString().toLowerCase() ==
            'event_feedback')) {
      routeToEvent(forceFeedback: true);
      return;
    }

    // Check if category gives a clear target
    if (rawCategory == 'follow_requested' ||
        rawType == 'follow_requested' ||
        rawType == 'follow_request') {
      final peerId = extractPeerId();
      safePush(
        AppRoutes.followers,
        arguments: {if (peerId.isNotEmpty) 'highlightPeerId': peerId},
      );
      return;
    }

    if (rawCategory == 'membership' ||
        rawType == 'membership_upgraded' ||
        rawType == 'membership_updated' ||
        rawType == 'membership_activated' ||
        rawType == 'upcoming_membership_expiry_reminder' ||
        rawType == 'membership_expiry_reminder' ||
        rawType == 'membership_expiry' ||
        rawType == 'circle_membership_expiry_reminder') {
      safePush(AppRoutes.profile, arguments: {'highlightMembership': true});
      return;
    }

    if (isPostRestored) {
      final postId = extractPostId();
      safePush(
        AppRoutes.home,
        arguments: {
          if (postId.isNotEmpty) 'highlightPostId': postId,
          if (postId.isNotEmpty) 'postId': postId,
        },
      );
      return;
    }

    if (rawCategory == 'post_like' ||
        rawCategory == 'post_comment' ||
        rawType == 'post_like' ||
        rawType == 'post_comment' ||
        rawType == 'like_post' ||
        rawType == 'comment_post') {
      final postId = extractPostId();
      final isOpenComments =
          rawType == 'post_comment' ||
          rawCategory == 'post_comment' ||
          meta['comment_id'] != null;
      safePush(
        AppRoutes.home,
        arguments: {
          if (postId.isNotEmpty) 'highlightPostId': postId,
          if (postId.isNotEmpty) 'postId': postId,
          'openComments': isOpenComments,
        },
      );
      return;
    }

    if (rawCategory == 'ask_response_received' ||
        rawType == 'ask_response_received' ||
        rawType == 'ask_response') {
      final askId = extractAskId();
      if (askId.isNotEmpty) {
        safePush(
          AppRoutes.askResponses,
          arguments: {
            'askId': askId,
            'title': (meta['ask_title'] ?? meta['title'] ?? '').toString(),
          },
        );
      } else {
        safePush(AppRoutes.openAsks, arguments: {'initialTabIndex': 2});
      }
      return;
    }

    if (rawCategory == 'ask_published_match' ||
        rawType == 'ask_published_match' ||
        rawType == 'ask_match' ||
        rawType == 'ask_matched') {
      final askId = extractAskId();
      final flowCode = extractFlowCode();
      safePush(
        AppRoutes.openAsks,
        arguments: {
          'initialTabIndex': 1,
          if (askId.isNotEmpty) 'highlightAskId': askId,
          if (flowCode.isNotEmpty) 'flowCode': flowCode,
        },
      );
      return;
    }

    if (rawCategory == 'connection_accepted' ||
        rawType == 'connection_accepted' ||
        rawType == 'follow_accepted') {
      final peerId = extractPeerId();
      if (peerId.isNotEmpty) {
        safePush(AppRoutes.peerProfile, arguments: peerId);
      } else {
        safePush(AppRoutes.connections);
      }
      return;
    }

    if (rawCategory == 'connection_request' ||
        rawType == 'connection_request') {
      safePush(AppRoutes.peerRequests);
      return;
    }

    if (rawCategory == 'activity_p2p_meeting' ||
        rawType == 'activity_p2p_meeting' ||
        rawType == 'p2p_meeting') {
      safePush(
        AppRoutes.p2pMeetings,
        arguments: {'initialTabIndex': 0, 'initialSubTabIndex': 0},
      );
      return;
    }

    if (rawCategory == 'p2p_meeting_request' ||
        rawType == 'p2p_meeting_request') {
      safePush(
        AppRoutes.p2pMeetings,
        arguments: {'initialTabIndex': 1, 'initialSubTabIndex': 0},
      );
      return;
    }

    if (rawCategory == 'activity_business_deal' ||
        rawType == 'activity_business_deal' ||
        rawType == 'business_deal') {
      safePush(AppRoutes.businessDeals, arguments: BusinessDealTab.received);
      return;
    }

    if (rawCategory == 'life_impact' ||
        rawType == 'impact_received' ||
        rawType == 'life_impact' ||
        rawType == 'impact_submitted' ||
        rawType == 'impact_approved' ||
        rawType == 'impact_rejected') {
      safePush(AppRoutes.lifeImpact, arguments: 0);
      return;
    }

    if (rawCategory == 'circular' ||
        rawType == 'circular' ||
        rawType == 'circular_notification') {
      final circularId = extractCircularId();
      safePush(
        AppRoutes.circulars,
        arguments: circularId.isNotEmpty ? circularId : null,
      );
      return;
    }

    // Event check: Any notification with event keyword / type / dest / screen / event_id
    if (isEventNotification &&
        (!isCircleNotification ||
            rawDest.toLowerCase().contains('event') ||
            rawType.contains('event') ||
            rawCategory.contains('event') ||
            meta['event_id'] != null ||
            meta['eventId'] != null ||
            (meta['reference_type'] ?? notification.referenceType)
                    ?.toString()
                    .toLowerCase()
                    .contains('event') ==
                true)) {
      routeToEvent();
      return;
    }

    // Circle check: Any notification with circle keyword / type / dest / screen / circle_id
    if (isCircleNotification &&
        !rawCategory.contains('chat') &&
        !rawType.contains('chat') &&
        !rawDest.toLowerCase().contains('chat')) {
      routeToCircle();
      return;
    }

    if (rawCategory.contains('profile_view') ||
        rawCategory.contains('who_viewed') ||
        rawType == 'profile_view' ||
        rawType == 'profile_views' ||
        rawType == 'who_viewed_profile' ||
        rawType == 'who_viewed_my_profile' ||
        rawType == 'profile_visitor' ||
        rawType == 'profile_view_notification' ||
        rawType == 'profile_viewed' ||
        rawType == 'viewed_profile') {
      final peerId = extractPeerId();
      safePush(
        AppRoutes.whoViewedMyProfile,
        arguments: {if (peerId.isNotEmpty) 'highlightPeerId': peerId},
      );
      return;
    }

    if (rawCategory.contains('chat') ||
        rawCategory.contains('message') ||
        rawType.contains('chat') ||
        rawType.contains('message') ||
        rawType == 'chat' ||
        rawType == 'new_message' ||
        meta.containsKey('chat_id') ||
        meta.containsKey('conversation_id')) {
      final circleId = extractCircleId();
      final isLeadership =
          meta['is_leadership'] == true || meta['chat_type'] == 'leadership';
      final circleName = meta['circle_name'] ?? meta['title'];

      if (circleId.isNotEmpty) {
        if (isLeadership) {
          safePush(
            AppRoutes.circleLeadershipChat,
            arguments: {
              'circle_id': circleId,
              'circle_name': circleName?.toString(),
            },
          );
        } else {
          safePush(
            AppRoutes.circleChat,
            arguments: {
              'circle_id': circleId,
              'circle_name': circleName?.toString(),
            },
          );
        }
        return;
      }

      final chatId = meta['chat_id'] ?? meta['conversation_id'];
      final peerId = extractPeerId();
      final peerName =
          meta['peer_name'] ??
          meta['sender_name'] ??
          meta['user_name'] ??
          meta['name'] ??
          fromUser?['name'] ??
          notification.title.replaceAll('New message from ', '').trim();
      final peerAvatar =
          meta['peer_avatar'] ??
          meta['avatar_url'] ??
          fromUser?['profile_photo_url'] ??
          meta['profile_photo_url'];

      if (peerId.isNotEmpty ||
          (chatId != null && chatId.toString().isNotEmpty)) {
        safePush(
          AppRoutes.directChat,
          arguments: {
            'chat_id': chatId?.toString(),
            'peer_id': peerId.isNotEmpty ? peerId : null,
            'peer_name': peerName.isNotEmpty ? peerName : null,
            'peer_avatar': peerAvatar?.toString(),
          },
        );
      } else {
        safePush(AppRoutes.chatList);
      }
      return;
    }

    switch (rawType) {
      // ═════════════════════════════════════════════════════════════════════════
      // Group 1: Feed, Posts & Social Interactions
      // ═════════════════════════════════════════════════════════════════════════
      case 'post_deactivated':
      case 'post_inactive':
      case 'post_disabled':
      case 'deactivated_post':
      case 'deactivated_posts':
        safePush(AppRoutes.deactivatedPosts);
        break;

      case 'post_restored':
      case 'post_restore':
      case 'post_reactivated':
      case 'post_activate':
      case 'post_activated':
      case 'restore_post':
      case 'restored_post':
      case 'post_reapproved':
      case 'post_approved':
        final postId = extractPostId();
        safePush(
          AppRoutes.home,
          arguments: {
            if (postId.isNotEmpty) 'highlightPostId': postId,
            if (postId.isNotEmpty) 'postId': postId,
          },
        );
        break;

      case 'post_like':
      case 'post_comment':
        final postId = extractPostId();
        safePush(
          AppRoutes.home,
          arguments: {
            if (postId.isNotEmpty) 'highlightPostId': postId,
            if (postId.isNotEmpty) 'postId': postId,
            'openComments':
                rawType == 'post_comment' || meta['comment_id'] != null,
          },
        );
        break;

      case 'new_post':
      case 'member_introduced':
      case 'post':
      case 'post_mention':
      case 'user_mention':
      case 'share_post':
        final peerId = extractPeerId();
        final postId = extractPostId();
        if (peerId.isNotEmpty && !isOwnAccount(peerId)) {
          safePush(
            AppRoutes.peerProfile,
            arguments: {
              'peerId': peerId,
              if (postId.isNotEmpty) 'postId': postId,
            },
          );
        } else {
          safePush(
            AppRoutes.home,
            arguments: {
              if (postId.isNotEmpty) 'highlightPostId': postId,
              if (postId.isNotEmpty) 'postId': postId,
            },
          );
        }
        break;

      // ═════════════════════════════════════════════════════════════════════════
      // Group 2: Business Requirements & Open Asks / Collaboration
      // ═════════════════════════════════════════════════════════════════════════
      case 'ask':
      case 'asks':
      case 'new_ask':
      case 'ask_created':
      case 'open_ask':
      case 'open_asks':
      case 'ask_feed':
      case 'collaboration_ask':
      case 'ask_congratulated':
      case 'ask_fulfilled':
      case 'ask_completed':
      case 'requirement':
      case 'requirement_created':
      case 'requirement_match':
      case 'requirement_lead':
        final askId = extractAskId();
        final flowCode = extractFlowCode();
        safePush(
          AppRoutes.openAsks,
          arguments: {
            'initialTabIndex': 1,
            if (askId.isNotEmpty) 'highlightAskId': askId,
            if (flowCode.isNotEmpty) 'flowCode': flowCode,
          },
        );
        break;

      case 'requirement_interest':
        final askId = extractAskId();
        final flowCode = extractFlowCode();
        safePush(
          AppRoutes.openAsks,
          arguments: {
            'initialTabIndex': 2,
            if (askId.isNotEmpty) 'highlightAskId': askId,
            if (flowCode.isNotEmpty) 'flowCode': flowCode,
          },
        );
        break;

      // ═════════════════════════════════════════════════════════════════════════
      // Group 3: P2P 1-on-1 Peer Meetings
      // ═════════════════════════════════════════════════════════════════════════
      case 'p2p_meeting_accepted':
      case 'p2p_meeting_rejected':
      case 'p2p_meeting_cancelled':
        safePush(
          AppRoutes.p2pMeetings,
          arguments: {'initialTabIndex': 1, 'initialSubTabIndex': 1},
        );
        break;

      case 'p2p_reschedule_requested':
      case 'p2p_reschedule_approved':
      case 'p2p_reschedule_rejected':
        safePush(
          AppRoutes.p2pMeetings,
          arguments: {'initialTabIndex': 1, 'initialSubTabIndex': 2},
        );
        break;

      // ═════════════════════════════════════════════════════════════════════════
      // Group 4: Circles & Communities
      // ═════════════════════════════════════════════════════════════════════════
      case 'circle':
      case 'circles':
      case 'circle_details':
      case 'circle_detail':
      case 'circle_join_request':
      case 'circle_join_request_submitted':
      case 'circle_join_request_cd_approved':
      case 'circle_join_request_cd_rejected':
      case 'circle_join_request_id_approved':
      case 'circle_join_request_id_rejected':
      case 'circle_join_request_member_confirmed':
      case 'circle_approved':
      case 'circle_joined':
      case 'circle_join_notification':
      case 'trending_circle':
        routeToCircle();
        break;

      // ═════════════════════════════════════════════════════════════════════════
      // Group 5: Collaborations & Partnerships
      // ═════════════════════════════════════════════════════════════════════════
      case 'collaboration_created':
        safePush(AppRoutes.collaborations, arguments: 0);
        break;

      case 'collaboration_completed':
      case 'collaboration_interest_received':
      case 'collaboration_meeting_requested':
      case 'collaboration_meeting_accepted':
      case 'collaboration_meeting_rejected':
        safePush(AppRoutes.collaborations, arguments: 1);
        break;

      // ═════════════════════════════════════════════════════════════════════════
      // Group 6: Referrals & Testimonials & Business Deals
      // ═════════════════════════════════════════════════════════════════════════
      case 'activity_referral':
      case 'referral_received':
      case 'referral_joined':
      case 'referral_signup':
      case 'referral':
        safePush(AppRoutes.referrals, arguments: ReferralTab.received);
        break;

      case 'activity_referral_status_updated':
      case 'referral_given':
      case 'referral_status_updated':
        safePush(AppRoutes.referrals, arguments: ReferralTab.given);
        break;

      case 'activity_testimonial':
      case 'testimonial_received':
      case 'testimonial':
        safePush(AppRoutes.testimonials, arguments: TestimonialTab.received);
        break;

      case 'testimonial_given':
      case 'testimonial_status_updated':
        safePush(AppRoutes.testimonials, arguments: TestimonialTab.given);
        break;

      case 'testimonial_request_after_deal':
      case 'testimonial_request':
        safePush(AppRoutes.addTestimonial);
        break;

      case 'activity_business_deal':
      case 'business_deal_received':
      case 'business_deal':
        safePush(AppRoutes.businessDeals, arguments: BusinessDealTab.received);
        break;

      case 'business_deal_given':
        safePush(AppRoutes.businessDeals, arguments: BusinessDealTab.given);
        break;

      // ═════════════════════════════════════════════════════════════════════════
      // Group 7: Coins & Milestones
      // ═════════════════════════════════════════════════════════════════════════
      case 'coins_received':
      case 'coin_earned_notification':
      case 'wallet':
        safePush(AppRoutes.coins);
        break;

      case 'coin_claim_approved':
      case 'coin_claim_rejected':
      case 'coin_claim_reviewed':
      case 'coin_milestone':
        safePush(AppRoutes.claimYourCoin, arguments: 1);
        break;

      // ═════════════════════════════════════════════════════════════════════════
      // Group 8: Brand Partners
      // ═════════════════════════════════════════════════════════════════════════
      case 'brand_partner_offer':
      case 'new_offer_added':
      case 'brand_partner_joined':
      case 'new_partner_joined':
        final partnerId =
            meta['partner_id'] ??
            meta['brand_partner_id'] ??
            notification.referenceId;
        if (partnerId != null && partnerId.toString().isNotEmpty) {
          safePush(
            AppRoutes.brandPartnerDetails,
            arguments: {
              'partner_id': partnerId.toString(),
              'partner_name': (meta['partner_name'] ?? 'Brand Partner')
                  .toString(),
              'logo_url': (meta['logo_url'] ?? '').toString(),
            },
          );
        } else {
          safePush(AppRoutes.highlights);
        }
        break;

      case 'brand_offer_expiry_reminder':
      case 'offer_expiry_reminder':
        safePush(AppRoutes.highlights);
        break;

      // ═════════════════════════════════════════════════════════════════════════
      // Group 9: Real-Time Chat & Messaging
      // ═════════════════════════════════════════════════════════════════════════
      case 'chat_message':
      case 'chat_message_notification':
      case 'circle_chat':
      case 'circle_chat_message':
      case 'circle_chat_message_notification':
      case 'circle_leadership_chat':
      case 'circle_leadership_chat_message':
        final isLeadership =
            meta['is_leadership'] == true ||
            meta['chat_type'] == 'leadership' ||
            rawType.contains('leadership');
        final circleId = extractCircleId();
        final circleName = meta['circle_name'] ?? meta['title'];
        if (circleId.isNotEmpty) {
          if (isLeadership) {
            safePush(
              AppRoutes.circleLeadershipChat,
              arguments: {
                'circle_id': circleId,
                'circle_name': circleName?.toString(),
              },
            );
          } else {
            safePush(
              AppRoutes.circleChat,
              arguments: {
                'circle_id': circleId,
                'circle_name': circleName?.toString(),
              },
            );
          }
        } else {
          safePush(AppRoutes.circles);
        }
        break;

      case 'direct_message':
      case 'direct_chat':
      case 'direct_message_notification':
      case 'chat_direct':
      case 'new_message':
        final circleId = extractCircleId();
        // If the message payload is actually for a circle chat
        if (circleId.isNotEmpty &&
            (meta.containsKey('circle_id') ||
                meta.containsKey('circleId') ||
                rawDest.contains('circle') ||
                rawCategory.contains('circle'))) {
          final isLeadership =
              meta['is_leadership'] == true ||
              meta['chat_type'] == 'leadership' ||
              rawType.contains('leadership') ||
              rawDest.contains('leadership');
          final circleName = meta['circle_name'] ?? meta['title'];
          if (isLeadership) {
            safePush(
              AppRoutes.circleLeadershipChat,
              arguments: {
                'circle_id': circleId,
                'circle_name': circleName?.toString(),
              },
            );
          } else {
            safePush(
              AppRoutes.circleChat,
              arguments: {
                'circle_id': circleId,
                'circle_name': circleName?.toString(),
              },
            );
          }
          break;
        }

        final chatId = meta['chat_id'] ?? meta['conversation_id'];
        final peerId = extractPeerId();
        final peerName =
            meta['peer_name'] ??
            meta['sender_name'] ??
            meta['user_name'] ??
            meta['name'] ??
            fromUser?['name'] ??
            (notification.title.toLowerCase().startsWith('new message from')
                ? notification.title.substring(17).trim()
                : (notification.title.isNotEmpty ? notification.title : null));
        final peerAvatar =
            meta['peer_avatar'] ??
            meta['avatar_url'] ??
            fromUser?['profile_photo_url'] ??
            meta['profile_photo_url'];
        if (peerId.isNotEmpty ||
            (chatId != null && chatId.toString().isNotEmpty)) {
          safePush(
            AppRoutes.directChat,
            arguments: {
              'chat_id': chatId?.toString(),
              'peer_id': peerId.isNotEmpty ? peerId : null,
              'peer_name': peerName?.toString(),
              'peer_avatar': peerAvatar?.toString(),
            },
          );
        } else {
          safePush(AppRoutes.chatList);
        }
        break;

      // ═════════════════════════════════════════════════════════════════════════
      // Group 10: Support Tickets & SME Stories
      // ═════════════════════════════════════════════════════════════════════════
      case 'ticket_status':
      case 'support_ticket_notification':
        safePush(AppRoutes.ticketHistory);
        break;

      case 'story_submitted':
      case 'story_approved':
      case 'story_rejected':
      case 'story_published':
      case 'story_publish':
      case 'story':
      case 'vyapaar_jagat_story':
      case 'vyapaarjagat_story':
        safePush(AppRoutes.vyapaarJagatStory);
        break;

      // ═════════════════════════════════════════════════════════════════════════
      // Group 11: Membership Lifecycle & App System
      // ═════════════════════════════════════════════════════════════════════════
      case 'welcome':
      case 'welcome_notification':
        safePush(AppRoutes.home);
        break;

      case 'membership_activated':
      case 'membership_updated':
      case 'membership_upgraded':
      case 'upcoming_membership_expiry_reminder':
      case 'membership_expiry_reminder':
      case 'membership_expiry':
      case 'circle_membership_expiry_reminder':
      case 'membership':
        safePush(AppRoutes.profile, arguments: {'highlightMembership': true});
        break;

      case 'renew':
      case 'upgrade':
        safePush(AppRoutes.membershipPaywall);
        break;

      case 'badge_unlocked':
      case 'badges':
      case 'my_badges':
        final badgeTabRaw =
            (meta['tab'] ??
                    meta['section'] ??
                    meta['badge_type'] ??
                    meta['category'] ??
                    notification.title)
                .toString()
                .toLowerCase();
        final isPeersIntro =
            badgeTabRaw == '1' ||
            badgeTabRaw.contains('peer') ||
            badgeTabRaw.contains('intro') ||
            badgeTabRaw.contains('member');
        safePush(
          AppRoutes.badges,
          arguments: {'initialTabIndex': isPeersIntro ? 1 : 0},
        );
        break;

      case 'leaderboard_rank_change':
        safePush(AppRoutes.leaderboard);
        break;

      case 'app_update':
      case 'app_update_reminder':
        String? targetUrl;
        if (!kIsWeb && Platform.isIOS) {
          targetUrl =
              (meta['appstore_url'] ??
                      'https://apps.apple.com/in/app/peers-global-unity/id6739198477')
                  .toString();
        } else {
          targetUrl =
              (meta['playstore_url'] ??
                      'https://play.google.com/store/apps/details?id=com.peers.peersunity&pcampaignid=web_share')
                  .toString();
        }
        if (targetUrl.isNotEmpty) {
          try {
            final uri = Uri.parse(targetUrl);
            launchUrl(uri, mode: LaunchMode.externalApplication);
          } catch (_) {
            safePush(AppRoutes.home);
          }
        } else {
          safePush(AppRoutes.home);
        }
        break;

      // ═════════════════════════════════════════════════════════════════════════
      // Group 12: Smart Activity Inactivity & Engagement Reminders
      // ═════════════════════════════════════════════════════════════════════════
      case 'p2p_meeting_reminder':
      case 'p2p_reminder':
      case 'p2p_inactivity_reminder':
      case 'p2p_suggestion':
      case 'add_p2p_meeting_reminder':
        safePush(AppRoutes.addP2pMeeting);
        break;

      case 'business_referral_reminder':
      case 'referral_reminder':
      case 'referral_inactivity_reminder':
      case 'referral_suggestion':
      case 'add_referral_reminder':
      case 'give_referral_reminder':
        safePush(AppRoutes.addReferral);
        break;

      case 'business_deal_reminder':
      case 'deal_reminder':
      case 'deal_inactivity_reminder':
      case 'deal_suggestion':
      case 'add_deal_reminder':
      case 'add_business_deal_reminder':
        safePush(AppRoutes.addBusinessDeal);
        break;

      case 'testimonial_reminder':
      case 'testimonial_inactivity_reminder':
      case 'testimonial_suggestion':
      case 'add_testimonial_reminder':
        safePush(AppRoutes.addTestimonial);
        break;

      case 'success_story_reminder':
      case 'story_reminder':
      case 'post_reminder':
      case 'create_post_reminder':
      case 'post_inactivity_reminder':
        safePush(AppRoutes.createPost);
        break;

      case 'ask_reminder':
      case 'collaboration_reminder':
      case 'help_reminder':
      case 'ask_suggestion':
      case 'post_ask_reminder':
        safePush(AppRoutes.askTypes);
        break;

      case 'circle_reminder':
      case 'circle_inactivity_reminder':
      case 'circle_participation_reminder':
      case 'circle_suggestion':
      case 'circle_update':
      case 'circle_activity':
      case 'circle_post':
      case 'circle_meeting':
      case 'upcoming_circle_meeting':
        routeToCircle();
        break;

      case 'event_reminder':
      case 'event_inactivity_reminder':
      case 'event_suggestion':
      case 'upcoming_event_reminder':
      case 'event_created':
      case 'event':
      case 'events':
      case 'event_detail':
      case 'event_details':
      case 'event_registered':
      case 'event_registration':
      case 'event_ticket':
      case 'event_booking':
        routeToEvent();
        break;

      case 'connection_reminder':
      case 'member_connection_reminder':
      case 'peer_connection_reminder':
      case 'networking_reminder':
        safePush(AppRoutes.connections);
        break;

      case 'invite_contacts_reminder':
      case 'invite_reminder':
      case 'contacts_invitation_reminder':
        safePush(AppRoutes.inviteContacts);
        break;

      case 'refer_and_earn_reminder':
      case 'polaroid_refer_reminder':
        safePush(AppRoutes.polaroidReferAndEarn);
        break;

      case 'activity_reminder':
      case 'inactivity_reminder':
      case 'activity_suggestion':
      case 'daily_reminder':
      case 'streak_reminder':
      case 'daily_engagement_reminder':
      case 'engagement_reminder':
        // Inspect metadata activity_type or screen to route accurately
        final actType =
            (meta['activity_type'] ??
                    meta['activity'] ??
                    meta['type'] ??
                    meta['category'] ??
                    '')
                .toString()
                .toLowerCase()
                .trim();
        final actScreen =
            (meta['screen'] ??
                    meta['target_route'] ??
                    meta['route'] ??
                    meta['destination'] ??
                    '')
                .toString()
                .toLowerCase()
                .trim();

        if (actType.contains('p2p') || actScreen.contains('p2p')) {
          safePush(AppRoutes.addP2pMeeting);
        } else if (actType.contains('referral') ||
            actScreen.contains('referral')) {
          safePush(AppRoutes.addReferral);
        } else if (actType.contains('deal') || actScreen.contains('deal')) {
          safePush(AppRoutes.addBusinessDeal);
        } else if (actType.contains('testimonial') ||
            actScreen.contains('testimonial')) {
          safePush(AppRoutes.addTestimonial);
        } else if (actType.contains('post') ||
            actType.contains('story') ||
            actScreen.contains('post') ||
            actScreen.contains('story')) {
          safePush(AppRoutes.createPost);
        } else if (actType.contains('ask') ||
            actType.contains('collab') ||
            actType.contains('help') ||
            actScreen.contains('ask')) {
          safePush(AppRoutes.askTypes);
        } else if (actType.contains('circle') || actScreen.contains('circle')) {
          routeToCircle();
        } else if (actType.contains('event') || actScreen.contains('event')) {
          routeToEvent();
        } else if (actType.contains('connect') || actScreen.contains('peer')) {
          safePush(AppRoutes.connections);
        } else if (actType.contains('invite')) {
          safePush(AppRoutes.inviteContacts);
        } else {
          safePush(AppRoutes.home);
        }
        break;

      default:
        if (isEventNotification) {
          routeToEvent();
          break;
        }
        if (isCircleNotification) {
          routeToCircle();
          break;
        }
        // Graceful default: Navigate to Home tab smoothly
        safePush(AppRoutes.home);
        break;
    }
  }
}
