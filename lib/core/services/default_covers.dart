import 'package:dio/dio.dart';
import '../constants/api_endpoints.dart';
import '../constants/app_environment.dart';

enum CoverCategory { profile }

class CoverOption {
  final String id;
  final String title;
  final String url;
  const CoverOption(this.id, this.title, this.url);
}

class CoverCatalog {
  final CoverOption? primary;
  final List<CoverOption> covers;
  const CoverCatalog(this.primary, this.covers);

  factory CoverCatalog.parse(
    dynamic response,
    CoverCategory category,
    String baseUrl,
  ) {
    if (response is! Map ||
        response['success'] != true ||
        response['data'] is! Map) {
      throw const FormatException('Invalid cover catalog');
    }
    final data = response['data'] as Map;
    CoverOption? parseOption(dynamic entry) {
      if (entry is! Map ||
          (entry['category'] != null && entry['category'] != category.name)) {
        return null;
      }
      final id = entry['id']?.toString().trim() ?? '';
      final raw = entry['image_url']?.toString().trim() ?? '';
      if (id.isEmpty || raw.isEmpty) return null;
      final parsed = Uri.tryParse(raw);
      if (parsed == null) return null;
      final uri = raw.startsWith('/')
          ? Uri.parse(baseUrl).resolveUri(parsed)
          : parsed;
      if (!const {'http', 'https'}.contains(uri.scheme) ||
          uri.host.isEmpty ||
          uri.userInfo.isNotEmpty) {
        return null;
      }
      return CoverOption(
        id,
        entry['title']?.toString().trim() ?? '',
        uri.toString(),
      );
    }

    final items = <String, CoverOption>{};
    final list = data['covers'];
    if (list is List) {
      for (final entry in list) {
        final cover = parseOption(entry);
        if (cover != null) items.putIfAbsent(cover.id, () => cover);
      }
    }
    final primary =
        parseOption(data['default_cover']) ?? items.values.firstOrNull;
    if (primary != null && !items.containsKey(primary.id)) {
      return CoverCatalog(primary, [primary, ...items.values]);
    }
    return CoverCatalog(primary, items.values.toList(growable: false));
  }
}

/// Share in-flight requests across cards. Keep DEV and production results separate.
class DefaultCovers {
  static final _cache =
      <
        (String, CoverCategory),
        ({DateTime expires, Future<CoverCatalog> future})
      >{};
  // This public endpoint needs neither credentials nor session error handling.
  static final _client = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 8),
      receiveTimeout: const Duration(seconds: 10),
      headers: {'Accept': 'application/json'},
    ),
  );

  static Future<CoverCatalog> load(
    CoverCategory category, {
    bool refresh = false,
  }) {
    // The DEV catalog builds media links from the request host. Only the
    // devunity host serves those files, so keep this override local to covers.
    final api = Uri.parse(ApiEndpoints.baseUrl);
    final base = api.host == AppEnvironment.defaultDevDomain
        ? api.replace(host: 'devunity.peersglobal.com').toString()
        : api.toString();
    final key = (base, category);
    final now = DateTime.now();
    final cached = _cache[key];
    if (!refresh && cached != null && now.isBefore(cached.expires)) {
      return cached.future;
    }
    final future = _fetch(base, category);
    _cache[key] = (
      expires: now.add(const Duration(minutes: 3)),
      future: future,
    );
    return future;
  }

  static Future<CoverCatalog> _fetch(
    String base,
    CoverCategory category,
  ) async {
    final response = await _client.get<dynamic>(
      '$base${ApiEndpoints.defaultCovers}',
      queryParameters: {'category': category.name},
    );
    return CoverCatalog.parse(response.data, category, base);
  }
}
