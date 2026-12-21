import '../entities/card_details.dart';

/// Reads the card details out of a vCard or MECARD QR code, the kind printed
/// on most business cards. Returns null when [raw] holds neither.
class CardVCard {
  const CardVCard._();

  static bool looksLike(String raw) {
    final t = raw.trimLeft().toUpperCase();
    return t.startsWith('BEGIN:VCARD') || t.startsWith('MECARD:');
  }

  static CardDetails? parse(String raw) {
    if (!looksLike(raw)) return null;
    final fields = raw.trimLeft().toUpperCase().startsWith('MECARD:')
        ? _mecard(raw.trim())
        : _vcard(raw);
    final name = (fields['FN'] ?? fields['N'] ?? '').trim();
    if (name.isEmpty) return null;
    return CardDetails(
      name: name,
      jobTitle: fields['TITLE'] ?? '',
      company: fields['ORG'] ?? '',
      phone: fields['TEL'] ?? '',
      email: fields['EMAIL'] ?? '',
      website: fields['URL'] ?? '',
      address: fields['ADR'] ?? '',
    );
  }

  static Map<String, String> _vcard(String raw) {
    // A line that starts with a space or tab continues the one before it.
    final text = raw
        .replaceAll('\r\n', '\n')
        .replaceAll(RegExp(r'\n[ \t]'), '');
    final out = <String, String>{};
    String? structuredName;
    for (final line in text.split('\n')) {
      final colon = line.indexOf(':');
      if (colon < 1) continue;
      final key = line.substring(0, colon).split(';').first.toUpperCase();
      final value = line.substring(colon + 1);
      switch (key) {
        case 'N':
          // Family;Given;Middle;Prefix;Suffix
          final p = value.split(';');
          structuredName = [
            if (p.length > 1) p[1],
            p.first,
          ].map(_unescape).where((s) => s.isNotEmpty).join(' ');
        case 'ORG':
          out.putIfAbsent('ORG', () => _unescape(value.split(';').first));
        case 'ADR':
          out.putIfAbsent(
            'ADR',
            () => value
                .split(';')
                .map(_unescape)
                .where((s) => s.isNotEmpty)
                .join(', '),
          );
        case 'FN' || 'TITLE' || 'TEL' || 'EMAIL' || 'URL':
          out.putIfAbsent(key, () => _unescape(value));
      }
    }
    if (structuredName != null && structuredName.isNotEmpty) {
      out.putIfAbsent('N', () => structuredName!);
    }
    return out;
  }

  /// `MECARD:N:Last,First;TEL:123;EMAIL:a@b.c;;`
  static Map<String, String> _mecard(String raw) {
    final out = <String, String>{};
    for (final part in raw.substring(7).split(';')) {
      final colon = part.indexOf(':');
      if (colon < 1) continue;
      final key = part.substring(0, colon).toUpperCase();
      final value = _unescape(part.substring(colon + 1));
      switch (key) {
        case 'N':
          out['N'] = value.contains(',')
              ? value.split(',').reversed.map((s) => s.trim()).join(' ')
              : value;
        case 'TEL' || 'EMAIL' || 'URL' || 'ADR':
          out.putIfAbsent(key, () => value);
        case 'ORG':
          out['ORG'] = value;
        case 'TITLE':
          out['TITLE'] = value;
      }
    }
    return out;
  }

  static String _unescape(String s) => s
      .replaceAll(r'\n', ' ')
      .replaceAll(r'\N', ' ')
      .replaceAll(r'\,', ',')
      .replaceAll(r'\;', ';')
      .replaceAll(r'\\', r'\')
      .trim();
}
