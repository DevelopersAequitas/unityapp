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
    final highlights = json['highlights'] as Map<String, dynamic>? ?? {};
    return NewsletterModel(
      id: json['id']?.toString() ?? '',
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
      categoryId: json['category_id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      circlesCount: json['circles_count'] is int
          ? json['circles_count']
          : int.tryParse(json['circles_count']?.toString() ?? '') ?? 0,
      iconSlug: json['icon_slug']?.toString() ?? '',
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

  ActiveImpactCycleModel({
    required this.cycleName,
    required this.startDate,
    required this.endDate,
    required this.userProgressPercentage,
    required this.userTotalPoints,
    required this.targetPoints,
    required this.rankInCycle,
  });

  factory ActiveImpactCycleModel.fromJson(Map<String, dynamic> json) {
    return ActiveImpactCycleModel(
      cycleName: json['cycle_name']?.toString() ?? '',
      startDate: json['start_date']?.toString() ?? '',
      endDate: json['end_date']?.toString() ?? '',
      userProgressPercentage: json['user_progress_percentage'] is num
          ? (json['user_progress_percentage'] as num).toDouble()
          : double.tryParse(json['user_progress_percentage']?.toString() ?? '') ?? 0.0,
      userTotalPoints: json['user_total_points'] is int
          ? json['user_total_points']
          : int.tryParse(json['user_total_points']?.toString() ?? '') ?? 0,
      targetPoints: json['target_points'] is int
          ? json['target_points']
          : int.tryParse(json['target_points']?.toString() ?? '') ?? 0,
      rankInCycle: json['rank_in_cycle'] is int
          ? json['rank_in_cycle']
          : int.tryParse(json['rank_in_cycle']?.toString() ?? '') ?? 0,
    );
  }
}
