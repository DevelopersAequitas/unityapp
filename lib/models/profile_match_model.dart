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

  factory ProfileMatchModel.fromJson(dynamic json) {
    if (json is! Map) {
      return ProfileMatchModel(
        score: 0,
        percentage: 0,
        level: '',
        matchedFields: const [],
      );
    }
    int parseScore(dynamic val) {
      if (val is num) return val.toInt();
      if (val is String) {
        return int.tryParse(val) ?? (double.tryParse(val)?.toInt() ?? 0);
      }
      return 0;
    }

    return ProfileMatchModel(
      score: parseScore(json['score']),
      percentage: parseScore(json['percentage']),
      level: json['level']?.toString() ?? '',
      matchedFields:
          (json['matched_fields'] as List?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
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
