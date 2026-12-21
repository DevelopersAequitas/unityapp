import 'package:flutter/foundation.dart';

/// Reads the text out of a PG Genie prompt-flow reply. The flow may answer
/// with a plain string, or an object holding the text under one of [keys],
/// either at the top level or inside `data`, `result`, `response` or `output`.
class PlannerAiText {
  const PlannerAiText._();

  /// Other names a flow may use for its answer, tried after [keys].
  static const List<String> _fallbackKeys = [
    'transcription',
    'content',
    'reply',
    'answer',
  ];

  static String read(dynamic raw, List<String> keys) {
    final text = _find(raw, [...keys, ..._fallbackKeys], 0).trim();
    if (text.isEmpty) {
      // Shows what the server sent, so a flow that answers in an unexpected
      // shape can be fixed in the admin panel.
      if (kDebugMode) {
        final body = '$raw';
        debugPrint(
          '[PG Genie] no text found in the reply: '
          '${body.length > 600 ? body.substring(0, 600) : body}',
        );
      }
      throw const FormatException('PG Genie did not return any text');
    }
    return text;
  }

  static String _find(dynamic v, List<String> keys, int depth) {
    if (v is String) return v;
    if (v is! Map || depth > 3) return '';
    for (final k in keys) {
      final hit = v[k];
      if (hit is String && hit.trim().isNotEmpty) return hit;
    }
    for (final k in const ['data', 'result', 'response', 'output']) {
      final inner = _find(v[k], keys, depth + 1);
      if (inner.isNotEmpty) return inner;
    }
    return '';
  }
}
