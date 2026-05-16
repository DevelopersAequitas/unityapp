class ProfileMatchModel {
  final int score;
  final int percentage;
  final String level;
  final List<String> matchedFields;

  ProfileMatchModel({
    required this.score,
    required this.percentage,
    required this.level,
    required this.matchedFields,
  });

  factory ProfileMatchModel.fromJson(Map<String, dynamic> json) {
    return ProfileMatchModel(
      score: json['score'] as int? ?? 0,
      percentage: json['percentage'] as int? ?? 0,
      level: json['level']?.toString() ?? '',
      matchedFields: (json['matched_fields'] as List?)
              ?.map((e) => e.toString())
              .toList() ??
          [],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'score': score,
      'percentage': percentage,
      'level': level,
      'matched_fields': matchedFields,
    };
  }
}
