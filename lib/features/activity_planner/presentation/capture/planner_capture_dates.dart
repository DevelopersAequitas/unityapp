/// Dates and times named in plain words. Only what is written is read: a
/// phrase like "this month" or "soon" is left alone.
class PlannerCaptureDates {
  final DateTime? day;
  final int? hour;
  final int minute;

  /// The text with the date and time phrases taken out.
  final String rest;

  const PlannerCaptureDates(this.day, this.hour, this.minute, this.rest);

  static const _weekdays = {
    'monday': 1,
    'tuesday': 2,
    'wednesday': 3,
    'thursday': 4,
    'friday': 5,
    'saturday': 6,
    'sunday': 7,
  };

  static final _day = RegExp(
    r'\b(?:(?:by|on|before|due|for)\s+)?(?:(next|this)\s+)?'
    r'(today|tomorrow|tmrw|day after tomorrow|monday|tuesday|wednesday|'
    r'thursday|friday|saturday|sunday)\b',
    caseSensitive: false,
  );
  static final _inDays = RegExp(
    r'\b(?:in)\s+(\d{1,2})\s+(day|days|week|weeks)\b',
    caseSensitive: false,
  );
  static final _time = RegExp(
    r'\b(?:at\s+)?(\d{1,2})(?::([0-5]\d))?\s?(am|pm)\b|'
    r'\b(?:at\s+)?([01]?\d|2[0-3]):([0-5]\d)\b',
    caseSensitive: false,
  );

  static PlannerCaptureDates read(String text, DateTime now) {
    final today = DateTime(now.year, now.month, now.day);
    var rest = text;
    DateTime? day;
    int? hour;
    var minute = 0;

    final time = _time.firstMatch(rest);
    if (time != null) {
      final meridiem = time.group(3)?.toLowerCase();
      var h = int.parse(time.group(meridiem != null ? 1 : 4)!);
      minute = int.parse(time.group(meridiem != null ? 2 : 5) ?? '0');
      if (meridiem != null) {
        if (h < 1 || h > 12) return PlannerCaptureDates(null, null, 0, text);
        h = h % 12 + (meridiem == 'pm' ? 12 : 0);
      }
      hour = h;
      rest = rest.replaceRange(time.start, time.end, ' ');
    }

    final span = _inDays.firstMatch(rest);
    final named = _day.firstMatch(rest);
    if (span != null) {
      final n = int.parse(span.group(1)!);
      final weeks = span.group(2)!.toLowerCase().startsWith('week');
      day = DateTime(today.year, today.month, today.day + n * (weeks ? 7 : 1));
      rest = rest.replaceRange(span.start, span.end, ' ');
    } else if (named != null) {
      final word = named.group(2)!.toLowerCase();
      final next = named.group(1)?.toLowerCase() == 'next';
      final plus = switch (word) {
        'today' => 0,
        'tomorrow' || 'tmrw' => 1,
        'day after tomorrow' => 2,
        _ => _untilWeekday(_weekdays[word]!, today.weekday, next),
      };
      day = DateTime(today.year, today.month, today.day + plus);
      rest = rest.replaceRange(named.start, named.end, ' ');
    } else if (hour != null) {
      // A time alone means the next time that clock reads that.
      final at = DateTime(today.year, today.month, today.day, hour, minute);
      day = at.isAfter(now)
          ? today
          : DateTime(today.year, today.month, today.day + 1);
    }
    return PlannerCaptureDates(day, hour, minute, rest);
  }

  static int _untilWeekday(int target, int current, bool next) {
    final diff = (target - current) % 7;
    return next && diff == 0 ? 7 : diff;
  }

  DateTime? get when => day == null
      ? null
      : DateTime(day!.year, day!.month, day!.day, hour ?? 0, minute);
}
