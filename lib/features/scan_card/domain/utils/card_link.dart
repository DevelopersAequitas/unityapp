/// Finds the card code in a link such as a scanned QR code holds.
///
/// Card links look like `https://peersglobal.com/app/share?type=card&id=CODE`
/// or `https://peersglobal.com/c/CODE`. Only Peers addresses are accepted, so
/// a stranger's QR is never sent to the server as a card.
class CardLink {
  const CardLink._();

  static const _hosts = ['peersglobal.com', 'peersunity.com'];

  /// The card code in [raw], or null when [raw] is not a Peers card link.
  static String? slugFrom(String raw) {
    final text = raw.trim();
    if (text.isEmpty || text.contains(RegExp(r'\s'))) return null;
    final uri = Uri.tryParse(text.contains('://') ? text : 'https://$text');
    if (uri == null || !_isPeersHost(uri.host)) return null;

    final type = uri.queryParameters['type']?.toLowerCase();
    final id = uri.queryParameters['id']?.trim();
    if ((type == 'card' || type == 'business_card') &&
        id != null &&
        id.isNotEmpty) {
      return id;
    }
    final segments = uri.pathSegments.where((s) => s.isNotEmpty).toList();
    for (var i = 0; i < segments.length - 1; i++) {
      final s = segments[i].toLowerCase();
      if (s == 'c' || s == 'card' || s == 'cards') {
        return segments[i + 1].replaceAll(RegExp(r'\.vcf$'), '');
      }
    }
    return null;
  }

  static bool _isPeersHost(String host) {
    final h = host.toLowerCase();
    return _hosts.any((d) => h == d || h.endsWith('.$d'));
  }
}
