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
    );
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
  final String? role;
  final String? bio;

  CircleMember({
    required this.id,
    required this.name,
    required this.username,
    required this.avatar,
    this.role,
    this.bio,
  });
}

class CircleLeader {
  final String id;
  final String name;
  final String username;
  final String avatar;
  final String role; // Founder, Lead Organizer, Admin, Moderator

  CircleLeader({
    required this.id,
    required this.name,
    required this.username,
    required this.avatar,
    required this.role,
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

