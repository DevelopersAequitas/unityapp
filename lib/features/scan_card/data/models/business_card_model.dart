import '../../domain/entities/business_card_entity.dart';
import '../../domain/entities/card_details.dart';

/// Reads and writes cards in the shape the server uses.
class BusinessCardModel {
  const BusinessCardModel._();

  static BusinessCardEntity fromJson(
    Map<String, dynamic> j, {
    required CardSource fallback,
    required String Function(String slug) linkFor,
  }) {
    String s(String key) => (j[key] ?? '').toString();
    final slug = s('slug');
    final source = switch (s('source')) {
      'mine' => CardSource.mine,
      'scanned' => CardSource.scanned,
      'manual' => CardSource.manual,
      _ => fallback,
    };
    return BusinessCardEntity(
      id: s('id'),
      slug: slug,
      source: source,
      shareUrl: s('share_url').isNotEmpty ? s('share_url') : linkFor(slug),
      note: s('note'),
      savedAt: DateTime.tryParse(s('saved_at'))?.toLocal(),
      details: CardDetails(
        name: s('name'),
        jobTitle: s('job_title'),
        company: s('company'),
        phone: s('phone'),
        email: s('email'),
        website: s('website'),
        address: s('address'),
      ),
    );
  }

  static Map<String, dynamic> toJson(CardDetails d) => {
    'name': d.name.trim(),
    'job_title': d.jobTitle.trim(),
    'company': d.company.trim(),
    'phone': d.phone.trim(),
    'email': d.email.trim(),
    'website': d.website.trim(),
    'address': d.address.trim(),
  };

  /// A list in the response, whether it is bare, under `data` or `items`.
  static List<Map<String, dynamic>> list(dynamic raw) {
    var v = raw;
    if (v is Map<String, dynamic>) v = v['data'] ?? v['items'] ?? const [];
    if (v is Map<String, dynamic>) v = v['items'] ?? const [];
    return v is List ? v.whereType<Map<String, dynamic>>().toList() : const [];
  }

  /// One card in the response, with or without a `data` wrapper.
  static Map<String, dynamic> one(dynamic raw) {
    if (raw is Map<String, dynamic>) {
      final inner = raw['data'];
      return inner is Map<String, dynamic> ? inner : raw;
    }
    throw const FormatException('Unexpected response');
  }
}
