class CircleModel {
  final String id;
  final String name;
  final String tagline;
  final String bannerColor;
  final String icon;
  final int memberCount;
  final String activityFrequency;
  final String description;
  final List<CircleActivity> activities;
  final List<CircleMember> members;
  final List<CircleLeader> leaders;
  final bool isJoined;
  final String type;
  final String country;
  final String industryTag;
  final String launchDate;
  final String meetingDate;
  final String meetingRepeat;
  final String cityState;
  final String cityName;
  final String founderName;
  final String founderCity;
  final String founderCompany;
  final String directorName;
  final String directorCity;
  final String directorCompany;
  final String industryDirectorName;
  final String industryDirectorCity;
  final String industryDirectorCompany;
  final String stage;
  final String medalRank;
  final String ranking;
  final String? lastMessage;
  final DateTime? lastMessageTime;
  final int unreadCount;
  final bool isLeadershipMember;
  final List<Map<String, dynamic>> categories;
  final String? currentUserRole;

  CircleModel({
    required this.id,
    required this.name,
    required this.tagline,
    required this.bannerColor,
    required this.icon,
    required this.memberCount,
    required this.activityFrequency,
    required this.description,
    required this.activities,
    required this.members,
    required this.leaders,
    this.isJoined = false,
    this.type = '',
    this.country = '',
    this.industryTag = '',
    this.launchDate = '',
    this.meetingDate = '',
    this.meetingRepeat = '',
    this.cityState = '',
    this.cityName = '',
    this.founderName = '',
    this.founderCity = '',
    this.founderCompany = '',
    this.directorName = '',
    this.directorCity = '',
    this.directorCompany = '',
    this.industryDirectorName = '',
    this.industryDirectorCity = '',
    this.industryDirectorCompany = '',
    this.stage = '',
    this.medalRank = '',
    this.ranking = '',
    this.lastMessage,
    this.lastMessageTime,
    this.unreadCount = 0,
    this.isLeadershipMember = false,
    this.categories = const [],
    this.currentUserRole,
  });

  CircleModel copyWith({
    String? id,
    String? name,
    String? tagline,
    String? bannerColor,
    String? icon,
    int? memberCount,
    String? activityFrequency,
    String? description,
    List<CircleActivity>? activities,
    List<CircleMember>? members,
    List<CircleLeader>? leaders,
    bool? isJoined,
    String? type,
    String? country,
    String? industryTag,
    String? launchDate,
    String? meetingDate,
    String? meetingRepeat,
    String? cityState,
    String? cityName,
    String? founderName,
    String? founderCity,
    String? founderCompany,
    String? directorName,
    String? directorCity,
    String? directorCompany,
    String? industryDirectorName,
    String? industryDirectorCity,
    String? industryDirectorCompany,
    String? stage,
    String? medalRank,
    String? ranking,
    String? lastMessage,
    DateTime? lastMessageTime,
    int? unreadCount,
    bool? isLeadershipMember,
    List<Map<String, dynamic>>? categories,
    String? currentUserRole,
  }) {
    return CircleModel(
      id: id ?? this.id,
      name: name ?? this.name,
      tagline: tagline ?? this.tagline,
      bannerColor: bannerColor ?? this.bannerColor,
      icon: icon ?? this.icon,
      memberCount: memberCount ?? this.memberCount,
      activityFrequency: activityFrequency ?? this.activityFrequency,
      description: description ?? this.description,
      activities: activities ?? this.activities,
      members: members ?? this.members,
      leaders: leaders ?? this.leaders,
      isJoined: isJoined ?? this.isJoined,
      type: type ?? this.type,
      country: country ?? this.country,
      industryTag: industryTag ?? this.industryTag,
      launchDate: launchDate ?? this.launchDate,
      meetingDate: meetingDate ?? this.meetingDate,
      meetingRepeat: meetingRepeat ?? this.meetingRepeat,
      cityState: cityState ?? this.cityState,
      cityName: cityName ?? this.cityName,
      founderName: founderName ?? this.founderName,
      founderCity: founderCity ?? this.founderCity,
      founderCompany: founderCompany ?? this.founderCompany,
      directorName: directorName ?? this.directorName,
      directorCity: directorCity ?? this.directorCity,
      directorCompany: directorCompany ?? this.directorCompany,
      industryDirectorName: industryDirectorName ?? this.industryDirectorName,
      industryDirectorCity: industryDirectorCity ?? this.industryDirectorCity,
      industryDirectorCompany:
          industryDirectorCompany ?? this.industryDirectorCompany,
      stage: stage ?? this.stage,
      medalRank: medalRank ?? this.medalRank,
      ranking: ranking ?? this.ranking,
      lastMessage: lastMessage ?? this.lastMessage,
      lastMessageTime: lastMessageTime ?? this.lastMessageTime,
      unreadCount: unreadCount ?? this.unreadCount,
      isLeadershipMember: isLeadershipMember ?? this.isLeadershipMember,
      categories: categories ?? this.categories,
      currentUserRole: currentUserRole ?? this.currentUserRole,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'tagline': tagline,
      'banner_color': bannerColor,
      'icon': icon,
      'member_count': memberCount,
      'activity_frequency': activityFrequency,
      'description': description,
      'is_joined': isJoined,
      'type': type,
      'country': country,
      'industry_tag': industryTag,
      'launch_date': launchDate,
      'meeting_date': meetingDate,
      'meeting_repeat': meetingRepeat,
      'city_state': cityState,
      'city_name': cityName,
      'founder_name': founderName,
      'founder_city': founderCity,
      'founder_company': founderCompany,
      'director_name': directorName,
      'director_city': directorCity,
      'director_company': directorCompany,
      'industry_director_name': industryDirectorName,
      'industry_director_city': industryDirectorCity,
      'industry_director_company': industryDirectorCompany,
      'stage': stage,
      'medal_rank': medalRank,
      'ranking': ranking,
      'is_leadership_member': isLeadershipMember,
      'categories': categories,
      'current_user_role': currentUserRole,
    };
  }
}

class CircleActivity {
  final String id;
  final DateTime date;
  final String title;
  final String description;

  CircleActivity({
    required this.id,
    required this.date,
    required this.title,
    required this.description,
  });
}

class CircleMember {
  final String id;
  final String name;
  final String username;
  final String avatar;
  final String? companyName;
  final String? role;
  final String? bio;
  final String? medalRank;

  CircleMember({
    required this.id,
    required this.name,
    required this.username,
    required this.avatar,
    this.companyName,
    this.role,
    this.bio,
    this.medalRank,
  });
}

class CircleLeader {
  final String id;
  final String name;
  final String username;
  final String avatar;
  final String role; // Founder, Lead Organizer, Admin, Moderator
  final String? medalRank;

  CircleLeader({
    required this.id,
    required this.name,
    required this.username,
    required this.avatar,
    required this.role,
    this.medalRank,
  });
}

class CalendarEvent {
  final String id;
  final String title;
  final DateTime date;
  final String time;
  final String? description;
  final String? icon;

  CalendarEvent({
    required this.id,
    required this.title,
    required this.date,
    required this.time,
    this.description,
    this.icon,
  });
}

class GalleryItem {
  final String id;
  final String? imageUrl;
  final String? videoUrl;
  final String type; // 'image' or 'video'
  final DateTime date;

  GalleryItem({
    required this.id,
    this.imageUrl,
    this.videoUrl,
    required this.type,
    required this.date,
  });
}

class CircleJoinRequest {
  final String id;
  final String circleId;
  final String circleName;
  final String reasonForJoining;
  final String status;
  final String statusLabel;
  final String displayStatus;
  final String paymentStatus;
  final DateTime requestedAt;
  CircleJoinRequest({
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
}

class CirclePackage {
  final String circleId;
  final String circleName;
  final String addonCode;
  final String addonName;
  final String amount;
  final String currency;
  final int durationMonths;
  final bool joinable;

  CirclePackage({
    required this.circleId,
    required this.circleName,
    required this.addonCode,
    required this.addonName,
    required this.amount,
    required this.currency,
    required this.durationMonths,
    required this.joinable,
  });
}
