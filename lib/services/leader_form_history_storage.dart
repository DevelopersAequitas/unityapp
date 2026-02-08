import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

/// Local storage for Leadership Interest form submissions (past filled forms).
/// Used to show history when backend does not provide a history API.
class LeaderFormHistoryStorage {
  static const String _key = 'leader_interest_submissions';

  /// Appends one submission to local history. Call after successful API submit.
  static Future<void> addSubmission(Map<String, dynamic> payload) async {
    final prefs = await SharedPreferences.getInstance();
    final list = await getSubmissions();
    list.insert(0, {
      'submitted_at': DateTime.now().toIso8601String(),
      ...payload,
    });
    await prefs.setString(_key, jsonEncode(list));
  }

  /// Returns all stored submissions (newest first).
  static Future<List<Map<String, dynamic>>> getSubmissions() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null || raw.isEmpty) return [];
    try {
      final list = jsonDecode(raw) as List<dynamic>?;
      if (list == null) return [];
      return list
          .map((e) => (e as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return [];
    }
  }
}
