class NewsletterModel {
  final String id;
  final String publishedDate;
  final String title;
  final String contentHtml;
  final int newMembersCount;
  final String topCircle;

  NewsletterModel({
    required this.id,
    required this.publishedDate,
    required this.title,
    required this.contentHtml,
    required this.newMembersCount,
    required this.topCircle,
  });

  factory NewsletterModel.fromJson(Map<String, dynamic> json) {
    final highlights = json['highlights'] is Map
        ? Map<String, dynamic>.from(json['highlights'] as Map)
        : <String, dynamic>{};
    return NewsletterModel(
      id: json['newsletter_id']?.toString() ?? json['id']?.toString() ?? '',
      publishedDate: json['published_date']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      contentHtml: json['content_html']?.toString() ?? '',
      newMembersCount: highlights['new_members_count'] is int
          ? highlights['new_members_count']
          : int.tryParse(highlights['new_members_count']?.toString() ?? '') ?? 0,
      topCircle: highlights['top_circle']?.toString() ?? '',
    );
  }
}

class CircleCategoryModel {
  final String categoryId;
  final String name;
  final int circlesCount;
  final String iconSlug;

  CircleCategoryModel({
    required this.categoryId,
    required this.name,
    required this.circlesCount,
    required this.iconSlug,
  });

  factory CircleCategoryModel.fromJson(Map<String, dynamic> json) {
    return CircleCategoryModel(
      categoryId: json['id']?.toString() ?? json['category_id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      circlesCount: json['circles_count'] is int
          ? json['circles_count']
          : int.tryParse(json['circles_count']?.toString() ?? '') ?? 0,
      iconSlug: json['icon_slug']?.toString() ?? json['slug']?.toString() ?? json['circle_key']?.toString() ?? '',
    );
  }
}

class ActiveImpactCycleModel {
  final String cycleName;
  final String startDate;
  final String endDate;
  final double userProgressPercentage;
  final int userTotalPoints;
  final int targetPoints;
  final int rankInCycle;
  final String? badgeTier;

  ActiveImpactCycleModel({
    required this.cycleName,
    required this.startDate,
    required this.endDate,
    required this.userProgressPercentage,
    required this.userTotalPoints,
    required this.targetPoints,
    required this.rankInCycle,
    this.badgeTier,
  });

  factory ActiveImpactCycleModel.fromJson(Map<String, dynamic> json) {
    final userStats = json['user_stats'] is Map
        ? Map<String, dynamic>.from(json['user_stats'] as Map)
        : null;

    final String cycleName = json['cycle_name']?.toString() ?? '';
    final String startDate = json['start_date']?.toString() ?? '';
    final String endDate = json['ends_at']?.toString() ?? json['end_date']?.toString() ?? '';

    int userTotalPoints = 0;
    if (userStats != null) {
      final pe = userStats['points_earned'];
      if (pe is num) {
        userTotalPoints = pe.toInt();
      } else if (pe != null) {
        userTotalPoints = int.tryParse(pe.toString()) ?? 0;
      }
    } else {
      final utp = json['user_total_points'];
      if (utp is num) {
        userTotalPoints = utp.toInt();
      } else if (utp != null) {
        userTotalPoints = int.tryParse(utp.toString()) ?? 0;
      }
    }

    int targetPoints = 0;
    if (userStats != null) {
      final nmp = userStats['next_milestone_points'];
      if (nmp is num) {
        targetPoints = nmp.toInt();
      } else if (nmp != null) {
        targetPoints = int.tryParse(nmp.toString()) ?? 0;
      }
    } else {
      final tp = json['target_points'];
      if (tp is num) {
        targetPoints = tp.toInt();
      } else if (tp != null) {
        targetPoints = int.tryParse(tp.toString()) ?? 0;
      }
    }

    int rankInCycle = 0;
    if (userStats != null) {
      final cr = userStats['current_rank'];
      if (cr is num) {
        rankInCycle = cr.toInt();
      } else if (cr != null) {
        rankInCycle = int.tryParse(cr.toString()) ?? 0;
      }
    } else {
      final ric = json['rank_in_cycle'];
      if (ric is num) {
        rankInCycle = ric.toInt();
      } else if (ric != null) {
        rankInCycle = int.tryParse(ric.toString()) ?? 0;
      }
    }

    double userProgressPercentage = 0.0;
    if (json['user_progress_percentage'] is num) {
      userProgressPercentage = (json['user_progress_percentage'] as num).toDouble();
    } else if (json['user_progress_percentage'] != null) {
      userProgressPercentage = double.tryParse(json['user_progress_percentage'].toString()) ?? 0.0;
    } else if (targetPoints > 0) {
      userProgressPercentage = ((userTotalPoints / targetPoints) * 100).clamp(0.0, 100.0);
    }

    final String? badgeTier = userStats?['badge_tier']?.toString();

    return ActiveImpactCycleModel(
      cycleName: cycleName,
      startDate: startDate,
      endDate: endDate,
      userProgressPercentage: userProgressPercentage,
      userTotalPoints: userTotalPoints,
      targetPoints: targetPoints,
      rankInCycle: rankInCycle,
      badgeTier: badgeTier,
    );
  }
}
