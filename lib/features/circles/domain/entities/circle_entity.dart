import 'package:equatable/equatable.dart';

class CircleEntity extends Equatable {
  final String id;
  final String name;
  final String tagline;
  final String bannerColor;
  final String icon;
  final int memberCount;
  final String activityFrequency;
  final String description;
  final bool isJoined;
  final String type;
  final String cityName;
  final String founderName;
  final String industryTag;
  final String ranking;
  final bool isLeadershipMember;
  final List<Map<String, dynamic>> categories;
  final String? currentUserRole;
  final int liveEventsCount;
  final int todayEventsCount;
  final int upcomingEventsCount;

  const CircleEntity({
    required this.id,
    required this.name,
    required this.tagline,
    required this.bannerColor,
    required this.icon,
    required this.memberCount,
    required this.activityFrequency,
    required this.description,
    this.isJoined = false,
    this.type = '',
    this.cityName = '',
    this.founderName = '',
    this.industryTag = '',
    this.ranking = '',
    this.isLeadershipMember = false,
    this.categories = const [],
    this.currentUserRole,
    this.liveEventsCount = 0,
    this.todayEventsCount = 0,
    this.upcomingEventsCount = 0,
  });

  CircleEntity copyWith({
    String? id,
    String? name,
    String? tagline,
    String? bannerColor,
    String? icon,
    int? memberCount,
    String? activityFrequency,
    String? description,
    bool? isJoined,
    String? type,
    String? cityName,
    String? founderName,
    String? industryTag,
    String? ranking,
    bool? isLeadershipMember,
    List<Map<String, dynamic>>? categories,
    String? currentUserRole,
    int? liveEventsCount,
    int? todayEventsCount,
    int? upcomingEventsCount,
  }) {
    return CircleEntity(
      id: id ?? this.id,
      name: name ?? this.name,
      tagline: tagline ?? this.tagline,
      bannerColor: bannerColor ?? this.bannerColor,
      icon: icon ?? this.icon,
      memberCount: memberCount ?? this.memberCount,
      activityFrequency: activityFrequency ?? this.activityFrequency,
      description: description ?? this.description,
      isJoined: isJoined ?? this.isJoined,
      type: type ?? this.type,
      cityName: cityName ?? this.cityName,
      founderName: founderName ?? this.founderName,
      industryTag: industryTag ?? this.industryTag,
      ranking: ranking ?? this.ranking,
      isLeadershipMember: isLeadershipMember ?? this.isLeadershipMember,
      categories: categories ?? this.categories,
      currentUserRole: currentUserRole ?? this.currentUserRole,
      liveEventsCount: liveEventsCount ?? this.liveEventsCount,
      todayEventsCount: todayEventsCount ?? this.todayEventsCount,
      upcomingEventsCount: upcomingEventsCount ?? this.upcomingEventsCount,
    );
  }

  @override
  List<Object?> get props => [
        id,
        name,
        tagline,
        bannerColor,
        icon,
        memberCount,
        activityFrequency,
        description,
        isJoined,
        type,
        cityName,
        founderName,
        industryTag,
        ranking,
        isLeadershipMember,
        categories,
        currentUserRole,
        liveEventsCount,
        todayEventsCount,
        upcomingEventsCount,
      ];
}

class CircleJoinRequestEntity extends Equatable {
  final String id;
  final String circleId;
  final String circleName;
  final String reasonForJoining;
  final String status;
  final String statusLabel;
  final String displayStatus;
  final String paymentStatus;
  final DateTime requestedAt;

  const CircleJoinRequestEntity({
    required this.id,
    required this.circleId,
    required this.circleName,
    required this.reasonForJoining,
    required this.status,
    required this.statusLabel,
    required this.displayStatus,
    required this.paymentStatus,
    required this.requestedAt,
  });

  @override
  List<Object?> get props => [
        id,
        circleId,
        circleName,
        reasonForJoining,
        status,
        statusLabel,
        displayStatus,
        paymentStatus,
        requestedAt,
      ];
}
