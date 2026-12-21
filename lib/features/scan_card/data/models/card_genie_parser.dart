import 'dart:convert';
import '../../domain/entities/card_details.dart';
import '../../domain/entities/scanned_card.dart';

/// Reads the answer of the PG Genie "scan_business_card" flow into a draft
/// card. The answer is JSON, but the server may wrap it (`data`, `result`,
/// `response`, `output`) or send it as text, possibly inside a code fence, so
/// this finds it wherever it is. Anything missing is left empty. Nothing is
/// invented, and the details are still a draft the member checks.
class CardGenieParser {
  const CardGenieParser._();

  static const _cardKeys = [
    'name',
    'full_name',
    'person_name',
    'email',
    'emails',
    'phone',
    'phones',
    'company',
    'company_name',
    'job_title',
    'designation',
    'is_business_card',
  ];

  static ScannedCard parse(dynamic raw) {
    final map = _find(raw, 0);
    if (map == null) return ScannedCard.empty;
    // The flow says so when the picture is not a business card.
    if (map['is_business_card'] == false || map['is_card'] == false) {
      return ScannedCard.empty;
    }
    final phones = _phones(map);
    final emails = _emails(map);
    final details = CardDetails(
      name: _text(map, const ['name', 'full_name', 'person_name']),
      jobTitle: _text(map, const [
        'job_title',
        'designation',
        'title',
        'position',
      ]),
      company: _text(map, const [
        'company',
        'company_name',
        'organization',
        'organisation',
      ]),
      phone: phones.isEmpty ? '' : phones.first,
      email: emails.isEmpty ? '' : emails.first,
      website: _text(map, const ['website', 'web', 'url', 'site']),
      address: _text(map, const ['address', 'business_address', 'location']),
    );
    return ScannedCard(
      details: details,
      // The model's reading of names, titles and addresses can be wrong, so
      // those fields ask the member to look at them.
      check: {
        if (details.name.isNotEmpty) CardField.name,
        if (details.jobTitle.isNotEmpty) CardField.jobTitle,
        if (details.company.isNotEmpty) CardField.company,
        if (details.address.isNotEmpty) CardField.address,
      },
      otherPhones: phones.length > 1 ? phones.sublist(1) : const [],
      otherEmails: emails.length > 1 ? emails.sublist(1) : const [],
    );
  }

  static Map<String, dynamic>? _find(dynamic v, int depth) {
    if (depth > 4) return null;
    if (v is Map) {
      final map = Map<String, dynamic>.from(v);
      if (_cardKeys.any(map.containsKey)) return map;
      for (final k in const ['data', 'result', 'response', 'output', 'json']) {
        final inner = _find(map[k], depth + 1);
        if (inner != null) return inner;
      }
      return null;
    }
    if (v is String) {
      final start = v.indexOf('{');
      final end = v.lastIndexOf('}');
      if (start < 0 || end <= start) return null;
      try {
        return _find(jsonDecode(v.substring(start, end + 1)), depth + 1);
      } catch (_) {
        return null;
      }
    }
    return null;
  }

  static String _text(Map<String, dynamic> m, List<String> keys) {
    for (final k in keys) {
      final v = m[k];
      if (v is String && v.trim().isNotEmpty)
        return v.replaceAll(RegExp(r'\s+'), ' ').trim();
      if (v is num) return '$v';
    }
    return '';
  }

  /// All values under a list key or a single key, in order, without repeats.
  static List<String> _all(
    Map<String, dynamic> m,
    String listKey,
    List<String> singleKeys,
  ) {
    final out = <String>[];
    void add(dynamic v) {
      final t = v is String ? v.trim() : (v is num ? '$v' : '');
      if (t.isNotEmpty && !out.contains(t)) out.add(t);
    }

    for (final k in singleKeys) {
      add(m[k]);
    }
    final list = m[listKey];
    if (list is List) {
      list.forEach(add);
    } else if (list is String) {
      list.split(RegExp(r'[,;/]')).forEach(add);
    }
    return out;
  }

  static List<String> _phones(Map<String, dynamic> m) => [
    for (final p in _all(m, 'phones', const [
      'phone',
      'mobile',
      'phone_number',
    ]))
      if (p.replaceAll(RegExp(r'\D'), '').length >= 7) _normalizePhone(p),
  ];

  static List<String> _emails(Map<String, dynamic> m) => [
    for (final e in _all(m, 'emails', const ['email', 'email_address']))
      if (e.contains('@')) e.toLowerCase(),
  ];

  /// Keeps the digits, a leading plus and one space between groups, so the
  /// number means the same as on the card.
  static String _normalizePhone(String raw) {
    // A plus before the first digit, even inside a bracket as in "(+91)".
    final plus = RegExp(r'^[^\d]*\+').hasMatch(raw) ? '+' : '';
    final groups = raw
        .replaceAll(RegExp(r'[^\d\s\-().]'), '')
        .split(RegExp(r'[\s\-().]+'))
        .where((g) => g.isNotEmpty);
    return '$plus${groups.join(' ')}';
  }
}
