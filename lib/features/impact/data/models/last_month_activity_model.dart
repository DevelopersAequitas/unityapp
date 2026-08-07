import 'package:equatable/equatable.dart';
import 'package:intl/intl.dart';

class LastMonthActivityModel extends Equatable {
  final bool success;
  final String message;
  final LastMonthActivityData data;

  const LastMonthActivityModel({
    required this.success,
    required this.message,
    required this.data,
  });

  factory LastMonthActivityModel.fromJson(Map<String, dynamic> json) {
    final payload = (json['data'] is Map<String, dynamic>)
        ? json['data'] as Map<String, dynamic>
        : json;
    return LastMonthActivityModel(
      success: json['success'] ?? true,
      message: json['message']?.toString() ?? '',
      data: LastMonthActivityData.fromJson(payload),
    );
  }

  @override
  List<Object?> get props => [success, message, data];
}

class LastMonthActivityData extends Equatable {
  final ActivityUser user;
  final ActivityPeriod period;
  final Map<String, ActivityCategory> activities;

  const LastMonthActivityData({
    required this.user,
    required this.period,
    required this.activities,
  });

  factory LastMonthActivityData.fromJson(Map<String, dynamic> json) {
    final dataMap = (json['data'] is Map<String, dynamic>)
        ? json['data'] as Map<String, dynamic>
        : json;

    final activityMap = <String, ActivityCategory>{};

    final rawActivities = dataMap['activities'] ?? dataMap['activity_summary'] ?? dataMap['metrics'];
    if (rawActivities is Map<String, dynamic>) {
      rawActivities.forEach((key, value) {
        if (value is Map<String, dynamic>) {
          activityMap[key] = ActivityCategory.fromJson(value);
        }
      });
    } else if (rawActivities is List) {
      for (var item in rawActivities) {
        if (item is Map<String, dynamic>) {
          final catKey = item['category']?.toString() ??
              item['type']?.toString() ??
              item['key']?.toString() ??
              item['name']?.toString();
          if (catKey != null && catKey.isNotEmpty) {
            activityMap[catKey] = ActivityCategory.fromJson(item);
          }
        }
      }
    }

    // Also check direct top-level keys if activities map was empty or missing keys
    dataMap.forEach((key, value) {
      if (value is Map<String, dynamic> && !activityMap.containsKey(key)) {
        if (value.containsKey('count') || value.containsKey('items') || value.containsKey('display_text') || value.containsKey('displayText')) {
          activityMap[key] = ActivityCategory.fromJson(value);
        }
      }
    });

    // Helper function to alias keys if backend uses different naming
    void aliasKey(String primaryKey, List<String> aliases) {
      if (!activityMap.containsKey(primaryKey) || activityMap[primaryKey]!.count == 0) {
        for (var alias in aliases) {
          if (activityMap.containsKey(alias) && (activityMap[alias]!.count > 0 || activityMap[alias]!.displayText.isNotEmpty)) {
            activityMap[primaryKey] = activityMap[alias]!;
            break;
          }
        }
      }
    }

    aliasKey('p2p_meetings', ['p2p_meeting', 'p2p', 'meetings', 'p2pMeetings', 'peer_to_peer_meetings', 'p2p_meetings_count']);
    aliasKey('business_deals_received', ['business_deals', 'business_deals_given', 'deals_received', 'deals', 'businessDealsReceived', 'businessDeals']);
    aliasKey('referrals_given', ['referrals', 'referral_given', 'referrals_received', 'referralsGiven']);
    aliasKey('testimonials_given', ['testimonials', 'testimonial_given', 'testimonialsGiven']);
    aliasKey('registered_visitors', ['visitors', 'registered_visitor', 'registeredVisitors']);
    aliasKey('recommended_peers', ['recommended_friends', 'invited_friends', 'recommendations', 'recommendedPeers']);
    aliasKey('listed_requirements', ['requirements', 'listed_requirement', 'listedRequirements', 'my_requirements']);
    aliasKey('success_story', ['success_story', 'story', 'collaboration_story', 'successStory']);

    final userMap = (dataMap['user'] is Map<String, dynamic>)
        ? dataMap['user'] as Map<String, dynamic>
        : ((dataMap['member'] is Map<String, dynamic>)
            ? dataMap['member'] as Map<String, dynamic>
            : dataMap);

    final periodMap = (dataMap['period'] is Map<String, dynamic>)
        ? dataMap['period'] as Map<String, dynamic>
        : dataMap;

    return LastMonthActivityData(
      user: ActivityUser.fromJson(userMap),
      period: ActivityPeriod.fromJson(periodMap),
      activities: activityMap,
    );
  }

  @override
  List<Object?> get props => [user, period, activities];
}

class ActivityUser extends Equatable {
  final String userId;
  final String displayName;
  final String? businessName;
  final String? profilePhotoUrl;

  const ActivityUser({
    required this.userId,
    required this.displayName,
    this.businessName,
    this.profilePhotoUrl,
  });

  factory ActivityUser.fromJson(Map<String, dynamic> json) {
    return ActivityUser(
      userId: json['user_id']?.toString() ?? json['id']?.toString() ?? json['userId']?.toString() ?? '',
      displayName: json['display_name']?.toString() ?? json['name']?.toString() ?? json['full_name']?.toString() ?? json['displayName']?.toString() ?? '',
      businessName: json['business_name']?.toString() ?? json['company_name']?.toString() ?? json['company']?.toString() ?? json['business']?.toString(),
      profilePhotoUrl: json['profile_photo_url']?.toString() ?? json['profile_photo']?.toString() ?? json['avatar']?.toString(),
    );
  }

  @override
  List<Object?> get props => [userId, displayName, businessName, profilePhotoUrl];
}

class ActivityPeriod extends Equatable {
  final String month;
  final int year;

  const ActivityPeriod({
    required this.month,
    required this.year,
  });

  factory ActivityPeriod.fromJson(Map<String, dynamic> json) {
    final now = DateTime.now();
    final lastMonthDate = DateTime(now.year, now.month - 1);

    String m = json['month']?.toString() ?? json['month_name']?.toString() ?? '';
    if (m.trim().isEmpty) {
      m = DateFormat('MMMM').format(lastMonthDate);
    }

    int y = (json['year'] as num?)?.toInt() ?? int.tryParse(json['year']?.toString() ?? '') ?? 0;
    if (y <= 0) {
      y = lastMonthDate.year;
    }

    return ActivityPeriod(
      month: m,
      year: y,
    );
  }

  @override
  List<Object?> get props => [month, year];
}

class ActivityCategory extends Equatable {
  final int count;
  final List<ActivityItem> items;
  final String displayText;

  const ActivityCategory({
    required this.count,
    required this.items,
    required this.displayText,
  });

  factory ActivityCategory.fromJson(Map<String, dynamic> json) {
    final rawItems = json['items'] as List?;
    final parsedItems = rawItems
            ?.map((item) => ActivityItem.fromJson(item is Map<String, dynamic> ? item : {}))
            .toList() ??
        [];

    int parsedCount = (json['count'] as num?)?.toInt() ?? 0;
    if (parsedCount == 0 && json['total'] != null) {
      parsedCount = (json['total'] as num?)?.toInt() ?? 0;
    }
    if (parsedCount == 0 && parsedItems.isNotEmpty) {
      parsedCount = parsedItems.length;
    }

    String text = json['display_text']?.toString() ?? json['displayText']?.toString() ?? json['summary']?.toString() ?? '';
    if (text.trim().isEmpty && parsedItems.isNotEmpty) {
      final names = parsedItems.map((e) => e.displayName).where((name) => name != 'N/A' && name.isNotEmpty).toList();
      if (names.isNotEmpty) {
        text = names.join(', ');
      }
    }

    return ActivityCategory(
      count: parsedCount,
      items: parsedItems,
      displayText: text,
    );
  }

  @override
  List<Object?> get props => [count, items, displayText];
}

class ActivityItem extends Equatable {
  final String? peerId;
  final String? peerName;
  final String? visitorName;
  final String? companyName;
  final String? friendName;
  final String? requirementId;
  final String? requirementTitle;
  final String? title;
  final String? description;
  final String? details;
  final double? amount;
  final String? date;
  final String? status;
  final String? email;

  const ActivityItem({
    this.peerId,
    this.peerName,
    this.visitorName,
    this.companyName,
    this.friendName,
    this.requirementId,
    this.requirementTitle,
    this.title,
    this.description,
    this.details,
    this.amount,
    this.date,
    this.status,
    this.email,
  });

  factory ActivityItem.fromJson(Map<String, dynamic> json) {
    return ActivityItem(
      peerId: json['peer_id']?.toString() ?? json['user_id']?.toString() ?? json['id']?.toString(),
      peerName: json['peer_name']?.toString() ?? json['display_name']?.toString() ?? json['name']?.toString() ?? json['full_name']?.toString() ?? json['user_name']?.toString(),
      visitorName: json['visitor_name']?.toString() ?? json['visitor_display_name']?.toString(),
      companyName: json['company_name']?.toString() ?? json['business_name']?.toString() ?? json['company']?.toString() ?? json['business']?.toString(),
      friendName: json['friend_name']?.toString() ?? json['invited_user_name']?.toString(),
      requirementId: json['requirement_id']?.toString(),
      requirementTitle: json['requirement_title']?.toString() ?? json['title']?.toString(),
      title: json['title']?.toString() ?? json['subject']?.toString(),
      description: json['description']?.toString() ?? json['story']?.toString() ?? json['notes']?.toString(),
      details: json['details']?.toString() ?? json['connected_with_name']?.toString() ?? json['connected_with']?.toString() ?? json['resource_name']?.toString(),
      amount: (json['amount'] as num?)?.toDouble() ?? (json['deal_amount'] as num?)?.toDouble() ?? (json['value'] as num?)?.toDouble(),
      date: json['date']?.toString() ??
          json['meeting_date']?.toString() ??
          json['deal_date']?.toString() ??
          json['visit_date']?.toString() ??
          json['invite_date']?.toString() ??
          json['created_at']?.toString() ??
          json['shared_date']?.toString() ??
          json['given_date']?.toString() ??
          json['received_date']?.toString(),
      status: json['status']?.toString() ?? json['state']?.toString() ?? json['approval_status']?.toString(),
      email: json['email']?.toString(),
    );
  }

  String get displayName {
    if (peerName != null && peerName!.isNotEmpty) return peerName!;
    if (visitorName != null && visitorName!.isNotEmpty) return visitorName!;
    if (friendName != null && friendName!.isNotEmpty) return friendName!;
    if (requirementTitle != null && requirementTitle!.isNotEmpty) return requirementTitle!;
    if (title != null && title!.isNotEmpty) return title!;
    return 'N/A';
  }

  @override
  List<Object?> get props => [
        peerId,
        peerName,
        visitorName,
        companyName,
        friendName,
        requirementId,
        requirementTitle,
        title,
        description,
        details,
        amount,
        date,
        status,
        email,
      ];
}
