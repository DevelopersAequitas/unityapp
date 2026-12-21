/// Small parsing helpers shared by the planner models.
class PlannerJson {
  const PlannerJson._();

  static String str(dynamic v) => (v ?? '').toString();

  static String? strOrNull(dynamic v) {
    if (v == null) return null;
    final s = v.toString();
    return s.isEmpty ? null : s;
  }

  static double number(dynamic v) {
    if (v is num) return v.toDouble();
    return double.tryParse('$v') ?? 0;
  }

  static double? numberOrNull(dynamic v) {
    if (v == null) return null;
    if (v is num) return v.toDouble();
    return double.tryParse('$v');
  }

  static int integer(dynamic v) => number(v).round();

  /// A plain calendar date (`YYYY-MM-DD`) kept as a local date with no time.
  static DateTime? date(dynamic v) {
    final parsed = DateTime.tryParse('$v');
    if (parsed == null) return null;
    return DateTime(parsed.year, parsed.month, parsed.day);
  }

  /// A UTC instant converted to local time.
  static DateTime? instant(dynamic v) => DateTime.tryParse('$v')?.toLocal();

  static String formatDate(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  static List<Map<String, dynamic>> maps(dynamic v) =>
      v is List ? v.whereType<Map<String, dynamic>>().toList() : const [];

  static Map<String, dynamic> unwrap(dynamic raw) {
    if (raw is Map<String, dynamic>) {
      final inner = raw['data'];
      return inner is Map<String, dynamic> ? inner : raw;
    }
    throw const FormatException('Unexpected response');
  }
}
