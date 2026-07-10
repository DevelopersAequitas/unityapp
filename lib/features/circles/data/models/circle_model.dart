import '../../domain/entities/circle_entity.dart';

class CircleModel extends CircleEntity {
  const CircleModel({
    required super.id,
    required super.name,
    required super.tagline,
    required super.bannerColor,
    required super.icon,
    required super.memberCount,
    required super.activityFrequency,
    required super.description,
    super.isJoined = false,
    super.type = '',
    super.cityName = '',
    super.founderName = '',
    super.industryTag = '',
    super.ranking = '',
    super.isLeadershipMember = false,
    super.categories = const [],
    super.currentUserRole,
    super.liveEventsCount = 0,
    super.todayEventsCount = 0,
    super.upcomingEventsCount = 0,
  });

  factory CircleModel.fromJson(Map<String, dynamic> json) {
    final id = (json['id'] ?? json['circle_id'] ?? '').toString();
    final name = (json['name'] ?? json['title'] ?? 'Circle').toString();
    String tagline = (json['tagline'] ?? json['subtitle'] ?? '').toString();

    final dynamic cityJson = json['city'];
    final String cityName = cityJson is Map<String, dynamic>
        ? (cityJson['name'] ?? '').toString()
        : '';
    final String type = (json['type'] ?? '').toString();
    final String description = (json['description'] ?? json['details'] ?? '')
        .toString();

    if (tagline.isEmpty) tagline = description;

    final String bannerColor =
        (json['banner_color'] ?? json['color'] ?? 'purple').toString();
    final String icon = (json['icon'] ?? 'project').toString();

    final int memberCount =
        _parseInt(json['member_count']) ??
        _parseInt(json['members_count']) ??
        _parseInt(json['members']) ??
        0;

    final String activityFrequency =
        (json['meeting_frequency'] ??
                json['activity_frequency'] ??
                json['activity'] ??
                '')
            .toString();

<<<<<<< HEAD
    final bool isJoined =
        json['is_member'] == true ||
=======
    final bool isJoined = json['is_member'] == true ||
        json['is_member']?.toString() == 'true' ||
        json['is_member']?.toString() == '1' ||
        json['is_joined'] == true ||
        json['is_joined']?.toString() == 'true' ||
        json['is_joined']?.toString() == '1' ||
        json['isJoined'] == true ||
        json['isJoined']?.toString() == 'true' ||
        json['isJoined']?.toString() == '1' ||
>>>>>>> 4c7e500617db1331dbe16d8ca7b7098507288e19
        (json['member_status']?.toString().toLowerCase() == 'approved');

    final List<dynamic> industryTags = json['industry_tags'] is List
        ? json['industry_tags']
        : [];

    final dynamic founderJson = json['founder'];
    final dynamic rankingJson = json['circle_ranking'];

    final int liveEventsCount = _parseInt(json['live_events_count']) ?? 0;
    final int todayEventsCount = _parseInt(json['today_events_count']) ?? 0;
    final int upcomingEventsCount =
        _parseInt(json['upcoming_events_count']) ?? 0;

    return CircleModel(
      id: id,
      name: name,
      tagline: tagline,
      bannerColor: bannerColor,
      icon: icon,
      memberCount: memberCount,
      activityFrequency: activityFrequency,
      description: description,
      isJoined: isJoined,
      type: type,
      cityName: cityName,
      founderName: founderJson is Map<String, dynamic>
          ? (founderJson['display_name'] ?? founderJson['name'] ?? '')
          : (json['founder_name'] ?? '').toString(),
      industryTag: industryTags.isNotEmpty
          ? industryTags.join(', ')
          : (json['industry_tag'] ?? json['industry'] ?? '').toString(),
      ranking: rankingJson is Map<String, dynamic>
          ? (rankingJson['rank'] ?? '').toString()
          : (json['ranking'] ?? '').toString(),
      isLeadershipMember:
          (json['current_user']?['is_leadership_member'] == true ||
          json['current_user']?['is_leadership_member']?.toString() == '1' ||
          json['is_leadership_member'] == true ||
          json['is_leadership_member']?.toString() == '1'),
      categories:
          (json['categories'] as List<dynamic>?)
              ?.whereType<Map<String, dynamic>>()
              .toList() ??
          const [],
      currentUserRole: json['role']?.toString(),
      liveEventsCount: liveEventsCount,
      todayEventsCount: todayEventsCount,
      upcomingEventsCount: upcomingEventsCount,
    );
  }

  static int? _parseInt(dynamic value) {
    if (value == null) return null;
    if (value is int) return value;
    if (value is String) return int.tryParse(value);
    return null;
  }
}

class CircleJoinRequestModel extends CircleJoinRequestEntity {
  const CircleJoinRequestModel({
    required super.id,
    required super.circleId,
    required super.circleName,
    required super.reasonForJoining,
    required super.status,
    required super.statusLabel,
    required super.displayStatus,
    required super.paymentStatus,
    required super.requestedAt,
  });

  factory CircleJoinRequestModel.fromJson(Map<String, dynamic> json) {
    final String id = (json['id'] ?? '').toString();
    final String circleId = (json['circle_id'] ?? '').toString();
    final String reasonForJoining = (json['reason_for_joining'] ?? '')
        .toString();
    final String status = (json['status'] ?? '').toString();
    final String statusLabel = (json['status_label'] ?? '').toString();
    final String displayStatus = (json['display_status'] ?? statusLabel)
        .toString();
    final String paymentStatus = (json['payment_status'] ?? '').toString();

    final String requestedAtRaw =
        (json['requested_at'] ?? json['created_at'] ?? '').toString();
    DateTime requestedAt;
    try {
      requestedAt = DateTime.parse(requestedAtRaw);
    } catch (_) {
      requestedAt = DateTime.now();
    }

    String circleName = '';
    final circleJson = json['circle'];
    if (circleJson is Map<String, dynamic>) {
      circleName = (circleJson['name'] ?? '').toString();
    }

    return CircleJoinRequestModel(
      id: id,
      circleId: circleId,
      circleName: circleName,
      reasonForJoining: reasonForJoining,
      status: status,
      statusLabel: statusLabel,
      displayStatus: displayStatus,
      paymentStatus: paymentStatus,
      requestedAt: requestedAt,
    );
  }
}
