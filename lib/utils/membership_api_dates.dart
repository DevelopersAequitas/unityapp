// Shared parsing for membership-related dates from API JSON (nested keys,
// alternate names, unix timestamps, and `yyyy-MM-dd HH:mm:ss` strings).

DateTime? parseApiDateTime(dynamic value) {
  if (value == null) return null;
  
  if (value is int) {
    DateTime? result;
    if (value > 1000000000000000) {
      // Microseconds
      result = DateTime.fromMicrosecondsSinceEpoch(value, isUtc: true);
    } else if (value > 100000000000) {
      // Milliseconds
      result = DateTime.fromMillisecondsSinceEpoch(value, isUtc: true);
    } else if (value > 100000000) {
      // Seconds
      result = DateTime.fromMillisecondsSinceEpoch(value * 1000, isUtc: true);
    }
    
    if (result != null) {
      if (result.year < 1970 || result.year > 2100) return null;
      return result;
    }
    return null;
  }
  
  if (value is double) {
    return parseApiDateTime(value.round());
  }
  
  if (value is Map) {
    // If it's a map, it must contain a 'date' or 'value' key that we can parse as a string or int
    final map = value.cast<dynamic, dynamic>();
    return parseApiDateTime(map['date'] ?? map['value'] ?? map['datetime'] ?? map['at']);
  }

  final s = value.toString().trim();
  if (s.isEmpty) return null;
  
  // Handle yyyy-MM-dd HH:mm:ss
  if (RegExp(r'^\d{4}-\d{2}-\d{2} \d').hasMatch(s)) {
    final tS = s.replaceFirst(' ', 'T');
    final parsed = DateTime.tryParse(tS);
    if (parsed != null && parsed.year >= 1970 && parsed.year <= 2100) {
      return parsed;
    }
  }

  var parsed = DateTime.tryParse(s);
  if (parsed != null) {
    if (parsed.year >= 1970 && parsed.year <= 2100) return parsed;
  }
  
  return null;
}

String _normKey(String key) =>
    key.trim().toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');

bool _isStartMembershipKey(String key) {
  final n = _normKey(key);
  // Exclude common non-date keys that might contain 'start' or 'membership'
  if (n.contains('id') || n.contains('token') || n.contains('price') || n.contains('amount')) {
    return false;
  }
  return (n.contains('membership') &&
          (n.contains('start') || n.endsWith('from') || n == 'from')) ||
      n == 'membershipstartsat' ||
      n == 'membershipstartat' ||
      n == 'membershipstartdate' ||
      n == 'startdate' ||
      n == 'startsat' ||
      n == 'startat';
}

bool _isEndMembershipKey(String key) {
  final n = _normKey(key);
  // Exclude common non-date keys that might contain 'end' or 'membership'
  if (n.contains('id') || n.contains('token') || n.contains('price') || n.contains('amount')) {
    return false;
  }
  return (n.contains('membership') &&
          (n.contains('end') || n.contains('expiry') || n.endsWith('to') || n == 'to')) ||
      n == 'membershipexpiry' ||
      n == 'membershipexpirydt' ||
      n == 'membershipexpirydate' ||
      n == 'membershipendsat' ||
      n == 'membershipendat' ||
      n == 'membershipenddate' ||
      n == 'enddate' ||
      n == 'endsat' ||
      n == 'endat';
}

bool _isCircleFallbackKey(String key, {required bool isEnd}) {
  final n = _normKey(key);
  return isEnd
      ? (n == 'circleexpiresat' || n == 'circleendat')
      : (n == 'circlejoinedat' || n == 'circlestartat');
}

DateTime? _searchMembershipDateDeep(
  dynamic node, {
  required bool isEnd,
  required int depth,
}) {
  if (node == null || depth > 8) return null;

  final direct = parseApiDateTime(node);
  if (direct != null) return direct;

  if (node is Map) {
    final map = node.cast<dynamic, dynamic>();

    // 1) Exact/synonym key first pass
    final exactKeys = isEnd
        ? <String>[
            'membership_ends_at',
            'membership_end_at',
            'membership_end_date',
            'membershipEndAt',
            'MembershipEndDate',
            'membership_expiry',
            'membershipExpiry',
            'membership_expiry_date',
            'membership_end',
            'expires_at',
            'expiry_date',
            'valid_till',
            'end_date',
            'ends_at',
            'end_at',
            'to',
          ]
        : <String>[
            'membership_starts_at',
            'membership_start_at',
            'membership_start_date',
            'membershipStartAt',
            'MembershipStartDate',
            'membership_start',
            'joined_at',
            'joining_date',
            'join_date',
            'start_date',
            'starts_at',
            'start_at',
            'from',
          ];
    for (final key in exactKeys) {
      final parsed = parseApiDateTime(map[key]);
      if (parsed != null) return parsed;
    }

    // 2) Heuristic membership key names
    for (final entry in map.entries) {
      final k = entry.key.toString();
      final matched = isEnd ? _isEndMembershipKey(k) : _isStartMembershipKey(k);
      if (matched) {
        final parsed = parseApiDateTime(entry.value);
        if (parsed != null) return parsed;
      }
    }

    // 3) Recurse maps/lists
    for (final entry in map.entries) {
      final val = entry.value;
      if (val is Map || val is List) {
        final parsed =
            _searchMembershipDateDeep(val, isEnd: isEnd, depth: depth + 1);
        if (parsed != null) return parsed;
      }
    }

    // 4) Circle fallback keys 
    for (final entry in map.entries) {
      if (_isCircleFallbackKey(entry.key.toString(), isEnd: isEnd)) {
        final parsed = parseApiDateTime(entry.value);
        if (parsed != null) return parsed;
      }
    }
  } else if (node is List) {
    for (final item in node) {
      final parsed =
          _searchMembershipDateDeep(item, isEnd: isEnd, depth: depth + 1);
      if (parsed != null) return parsed;
    }
  }
  return null;
}

/// Reads membership start/end from JSON wherever the API nests it.
DateTime? membershipDateFromProfileMap(
  Map<String, dynamic> profileData, {
  required bool isEnd,
}) {
  return _searchMembershipDateDeep(profileData, isEnd: isEnd, depth: 0);
}
