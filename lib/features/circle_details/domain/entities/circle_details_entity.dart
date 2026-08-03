import 'package:equatable/equatable.dart';
import '../../../circle_join/domain/entities/circle_category.dart';

class CircleLeaderEntity extends Equatable {
  final String id;
  final String role;
  final String name;
  final String city;
  final String company;
  final String avatar;

  const CircleLeaderEntity({
    required this.id,
    required this.role,
    required this.name,
    this.city = '',
    this.company = '',
    this.avatar = '',
  });

  @override
  List<Object?> get props => [id, role, name, city, company, avatar];
}

class CircleDetailsEntity extends Equatable {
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
  final String country;
  final String industryTag;
  final String launchDate;
  final String meetingDate;
  final String meetingRepeat;
  final String cityState;
  final String founderName;
  final String founderCity;
  final String founderCompany;
  final String founderId;
  final String directorName;
  final String directorCity;
  final String directorCompany;
  final String directorId;
  final String industryDirectorName;
  final String industryDirectorCity;
  final String industryDirectorCompany;
  final String industryDirectorId;
  final String dedName;
  final String dedCity;
  final String dedCompany;
  final String dedId;
  final String stage;
  final String ranking;
  final String rankingTitle;
  final List<CircleMemberEntity> members;
  final List<CircleCategoryEntity> categories;
  final List<CircleLeaderEntity> regionalLeadership;
  final List<CircleLeaderEntity> circleLeadership;

  const CircleDetailsEntity({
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
    this.country = '',
    this.industryTag = '',
    this.launchDate = '',
    this.meetingDate = '',
    this.meetingRepeat = '',
    this.cityState = '',
    this.founderName = '',
    this.founderCity = '',
    this.founderCompany = '',
    this.founderId = '',
    this.directorName = '',
    this.directorCity = '',
    this.directorCompany = '',
    this.directorId = '',
    this.industryDirectorName = '',
    this.industryDirectorCity = '',
    this.industryDirectorCompany = '',
    this.industryDirectorId = '',
    this.dedName = '',
    this.dedCity = '',
    this.dedCompany = '',
    this.dedId = '',
    this.stage = '',
    this.ranking = '',
    this.rankingTitle = '',
    this.members = const [],
    this.categories = const [],
    this.regionalLeadership = const [],
    this.circleLeadership = const [],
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
        country,
        industryTag,
        launchDate,
        meetingDate,
        meetingRepeat,
        cityState,
        founderName,
        founderCity,
        founderCompany,
        founderId,
        directorName,
        directorCity,
        directorCompany,
        directorId,
        industryDirectorName,
        industryDirectorCity,
        industryDirectorCompany,
        industryDirectorId,
        dedName,
        dedCity,
        dedCompany,
        dedId,
        stage,
        ranking,
        rankingTitle,
        members,
        categories,
        regionalLeadership,
        circleLeadership,
      ];

  CircleDetailsEntity copyWith({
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
    String? country,
    String? industryTag,
    String? launchDate,
    String? meetingDate,
    String? meetingRepeat,
    String? cityState,
    String? founderName,
    String? founderCity,
    String? founderCompany,
    String? founderId,
    String? directorName,
    String? directorCity,
    String? directorCompany,
    String? directorId,
    String? industryDirectorName,
    String? industryDirectorCity,
    String? industryDirectorCompany,
    String? industryDirectorId,
    String? dedName,
    String? dedCity,
    String? dedCompany,
    String? dedId,
    String? stage,
    String? ranking,
    String? rankingTitle,
    List<CircleMemberEntity>? members,
    List<CircleCategoryEntity>? categories,
    List<CircleLeaderEntity>? regionalLeadership,
    List<CircleLeaderEntity>? circleLeadership,
  }) {
    return CircleDetailsEntity(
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
      country: country ?? this.country,
      industryTag: industryTag ?? this.industryTag,
      launchDate: launchDate ?? this.launchDate,
      meetingDate: meetingDate ?? this.meetingDate,
      meetingRepeat: meetingRepeat ?? this.meetingRepeat,
      cityState: cityState ?? this.cityState,
      founderName: founderName ?? this.founderName,
      founderCity: founderCity ?? this.founderCity,
      founderCompany: founderCompany ?? this.founderCompany,
      founderId: founderId ?? this.founderId,
      directorName: directorName ?? this.directorName,
      directorCity: directorCity ?? this.directorCity,
      directorCompany: directorCompany ?? this.directorCompany,
      directorId: directorId ?? this.directorId,
      industryDirectorName: industryDirectorName ?? this.industryDirectorName,
      industryDirectorCity: industryDirectorCity ?? this.industryDirectorCity,
      industryDirectorCompany: industryDirectorCompany ?? this.industryDirectorCompany,
      industryDirectorId: industryDirectorId ?? this.industryDirectorId,
      dedName: dedName ?? this.dedName,
      dedCity: dedCity ?? this.dedCity,
      dedCompany: dedCompany ?? this.dedCompany,
      dedId: dedId ?? this.dedId,
      stage: stage ?? this.stage,
      ranking: ranking ?? this.ranking,
      rankingTitle: rankingTitle ?? this.rankingTitle,
      members: members ?? this.members,
      categories: categories ?? this.categories,
      regionalLeadership: regionalLeadership ?? this.regionalLeadership,
      circleLeadership: circleLeadership ?? this.circleLeadership,
    );
  }
}

class CircleMemberEntity extends Equatable {
  final String id;
  final String name;
  final String username;
  final String avatar;
  final String? city;
  final String? role;
  final String? bio;
  final String? designation;
  final String? companyName;
  final String? category;
  final int? lifeImpactedCount;

  const CircleMemberEntity({
    required this.id,
    required this.name,
    required this.username,
    required this.avatar,
    this.city,
    this.role,
    this.bio,
    this.designation,
    this.companyName,
    this.category,
    this.lifeImpactedCount,
  });

  @override
  List<Object?> get props => [
        id,
        name,
        username,
        avatar,
        city,
        role,
        bio,
        designation,
        companyName,
        category,
        lifeImpactedCount,
      ];
}
