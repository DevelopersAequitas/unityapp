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
  });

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
