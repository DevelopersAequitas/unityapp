import '../../domain/entities/planner_task_entity.dart';
import 'planner_capture_dates.dart';
import 'planner_capture_models.dart';

/// Reads one line of free text into a type, a title, a date and a priority.
class PlannerCaptureParser {
  const PlannerCaptureParser._();

  static final _prefixes = <(RegExp, PlannerCaptureType)>[
    (
      RegExp(r'^milestone\b\s*[:\-–]?\s*', caseSensitive: false),
      PlannerCaptureType.milestone,
    ),
    (
      RegExp(r'^remember\s+to\s+', caseSensitive: false),
      PlannerCaptureType.reminder,
    ),
    (
      RegExp(
        r'^(remind\s+me(\s+(to|about|that))?|reminder)\b\s*[:\-–]?\s*',
        caseSensitive: false,
      ),
      PlannerCaptureType.reminder,
    ),
    (
      RegExp(
        r'^(my\s+)?goal(\s+is(\s+to)?)?\b\s*[:\-–]?\s*',
        caseSensitive: false,
      ),
      PlannerCaptureType.goal,
    ),
    (
      RegExp(
        r'^(remember(\s+(this|that))?(\s+idea)?|idea|note(\s+to\s+self)?)'
        r'\b\s*[:\-–]?\s*',
        caseSensitive: false,
      ),
      PlannerCaptureType.note,
    ),
    (
      RegExp(r'^(todo|task)\b\s*[:\-–]?\s*', caseSensitive: false),
      PlannerCaptureType.task,
    ),
  ];

  static final _verb = RegExp(
    r'^(complete|finish|prepare|send|call|email|buy|pay|book|submit|write|'
    r'review|schedule|discuss|follow up|fix|update|plan|order|renew|file|'
    r'check|meet|visit|share|ask|arrange|confirm|draft|design|build)\b',
    caseSensitive: false,
  );
  static final _high = RegExp(
    r'\b(urgent(ly)?|asap|critical|high[\s-]priority)\b',
    caseSensitive: false,
  );
  static final _low = RegExp(r'\blow[\s-]priority\b', caseSensitive: false);
  static final _dangling = RegExp(
    r'\s+(at|by|on|before|for|due|in)$',
    caseSensitive: false,
  );

  static PlannerCaptureResult parse(String raw, DateTime now) {
    var text = raw.trim();
    if (text.isEmpty) return PlannerCaptureResult.empty;

    PlannerCaptureType? stated;
    for (final (pattern, type) in _prefixes) {
      final m = pattern.firstMatch(text);
      if (m != null) {
        stated = type;
        text = text.substring(m.end).trim();
        break;
      }
    }
    // Notes and goals keep their words as written, dates included.
    final keepsWords =
        stated == PlannerCaptureType.note || stated == PlannerCaptureType.goal;
    if (keepsWords) {
      return PlannerCaptureResult(
        type: stated!,
        isSure: true,
        title: _tidy(text).isEmpty ? raw.trim() : _tidy(text),
      );
    }

    final dates = PlannerCaptureDates.read(text, now);
    var rest = dates.rest;
    var priority = PlannerTaskPriority.medium;
    if (_high.hasMatch(rest) ||
        RegExp(r'\bimportant\b', caseSensitive: false).hasMatch(rest)) {
      priority = PlannerTaskPriority.high;
    }
    if (_low.hasMatch(rest)) priority = PlannerTaskPriority.low;
    rest = rest.replaceAll(_high, ' ').replaceAll(_low, ' ');
    final title = _tidy(rest).isEmpty ? raw.trim() : _tidy(rest);

    final hasDate = dates.when != null;
    final type =
        stated ??
        (hasDate || _verb.hasMatch(title)
            ? PlannerCaptureType.task
            : PlannerCaptureType.note);
    return PlannerCaptureResult(
      type: type,
      isSure: stated != null || hasDate || _verb.hasMatch(title),
      title: title,
      when: dates.when,
      hasTime: dates.hour != null,
      priority: priority,
    );
  }

  static String _tidy(String s) {
    var t = s.replaceAll(RegExp(r'\s+'), ' ').trim();
    t = t.replaceAll(RegExp(r'^[\s,.;:\-–]+|[\s,.;:\-–]+$'), '');
    while (_dangling.hasMatch(t)) {
      t = t.replaceAll(_dangling, '');
    }
    return t.trim();
  }
}
