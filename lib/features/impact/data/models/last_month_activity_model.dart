import 'package:equatable/equatable.dart';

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
    return LastMonthActivityModel(
      success: json['success'] ?? false,
      message: json['message'] ?? '',
      data: LastMonthActivityData.fromJson(json['data'] ?? {}),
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
    final activityMap = <String, ActivityCategory>{};
    if (json['activities'] is Map<String, dynamic>) {
      (json['activities'] as Map<String, dynamic>).forEach((key, value) {
        if (value is Map<String, dynamic>) {
          activityMap[key] = ActivityCategory.fromJson(value);
        }
      });
    }

    // Helper helper function to alias keys if backend uses slightly different names
    void aliasKey(String primaryKey, List<String> aliases) {
      if (!activityMap.containsKey(primaryKey)) {
        for (var alias in aliases) {
          if (activityMap.containsKey(alias)) {
            activityMap[primaryKey] = activityMap[alias]!;
            break;
          }
        }
      }
    }

    aliasKey('p2p_meetings', ['p2p_meeting', 'p2p', 'meetings']);
    aliasKey('business_deals_received', ['business_deals', 'business_deals_given', 'deals_received', 'deals']);
    aliasKey('referrals_given', ['referrals', 'referral_given', 'referrals_received']);
    aliasKey('testimonials_given', ['testimonials', 'testimonial_given']);
    aliasKey('registered_visitors', ['visitors', 'registered_visitor']);
    aliasKey('recommended_peers', ['recommended_friends', 'invited_friends', 'recommendations']);
    aliasKey('listed_requirements', ['requirements', 'listed_requirement']);

    return LastMonthActivityData(
      user: ActivityUser.fromJson(json['user'] ?? {}),
      period: ActivityPeriod.fromJson(json['period'] ?? {}),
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
      userId: json['user_id'] ?? '',
      displayName: json['display_name'] ?? '',
      businessName: json['business_name'] ?? json['company_name'],
      profilePhotoUrl: json['profile_photo_url'],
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
    return ActivityPeriod(
      month: json['month'] ?? '',
      year: json['year'] ?? 0,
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

    return ActivityCategory(
      count: json['count'] ?? 0,
      items: parsedItems,
      displayText: json['display_text'] ?? json['displayText'] ?? '',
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
      peerId: json['peer_id']?.toString(),
      peerName: json['peer_name']?.toString() ?? json['display_name']?.toString(),
      visitorName: json['visitor_name']?.toString(),
      companyName: json['company_name']?.toString() ?? json['business_name']?.toString(),
      friendName: json['friend_name']?.toString(),
      requirementId: json['requirement_id']?.toString(),
      requirementTitle: json['requirement_title']?.toString() ?? json['title']?.toString(),
      title: json['title']?.toString(),
      description: json['description']?.toString(),
      details: json['details']?.toString() ?? json['connected_with_name']?.toString(),
      amount: (json['amount'] as num?)?.toDouble(),
      date: json['date']?.toString() ?? json['meeting_date']?.toString() ?? json['deal_date']?.toString() ?? json['visit_date']?.toString() ?? json['invite_date']?.toString() ?? json['created_at']?.toString() ?? json['shared_date']?.toString(),
      status: json['status']?.toString(),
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
