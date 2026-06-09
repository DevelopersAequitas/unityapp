import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:unity/models/post_model.dart';

class LinkMetadataRetriever {
  static final Map<String, LinkPreview> _cache = {};

  static String? extractFirstUrl(String text) {
    if (text.isEmpty) return null;
    final urlRegex = RegExp(
      r'(https?://[^\s]+|www\.[^\s]+|[a-zA-Z0-9-]+\.[a-zA-Z]{2,}[^\s]*)',
      caseSensitive: false,
    );
    final match = urlRegex.firstMatch(text);
    if (match != null) {
      String url = match.group(0)!;
      if (!url.startsWith('http://') && !url.startsWith('https://')) {
        url = 'https://$url';
      }
      return url;
    }
    return null;
  }

  static Future<LinkPreview?> getMetadata(String url) async {
    final trimmedUrl = url.trim();
    if (trimmedUrl.isEmpty) return null;

    String cleanUrl = trimmedUrl;
    if (!cleanUrl.startsWith('http://') && !cleanUrl.startsWith('https://')) {
      cleanUrl = 'https://$cleanUrl';
    }

    if (_cache.containsKey(cleanUrl)) {
      return _cache[cleanUrl];
    }

    try {
      final response = await http.get(
        Uri.parse(cleanUrl),
        headers: {
          'User-Agent': 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/91.0.4472.124 Safari/537.36',
          'Accept': 'text/html,application/xhtml+xml,application/xml;q=0.9,image/webp,*/*;q=0.8',
        },
      ).timeout(const Duration(seconds: 4));

      if (response.statusCode == 200) {
        // Decode body using utf8 to handle special characters correctly
        String html;
        try {
          html = utf8.decode(response.bodyBytes);
        } catch (_) {
          html = response.body;
        }

        // Extract title
        String? title;
        final ogTitleMatch = RegExp(r'''<meta[^>]*property=["']og:title["'][^>]*content=["'](.*?)["']''', caseSensitive: false).firstMatch(html) ??
                             RegExp(r'''<meta[^>]*content=["'](.*?)["'][^>]*property=["']og:title["']''', caseSensitive: false).firstMatch(html) ??
                             RegExp(r'''<meta[^>]*name=["']title["'][^>]*content=["'](.*?)["']''', caseSensitive: false).firstMatch(html);
        if (ogTitleMatch != null) {
          title = ogTitleMatch.group(1);
        } else {
          final titleMatch = RegExp(r'<title[^>]*>(.*?)</title>', caseSensitive: false).firstMatch(html);
          if (titleMatch != null) {
            title = titleMatch.group(1);
          }
        }
        title = _decodeHtmlEntities(title ?? '').trim();

        // Extract description
        String? description;
        final ogDescMatch = RegExp(r'''<meta[^>]*property=["']og:description["'][^>]*content=["'](.*?)["']''', caseSensitive: false).firstMatch(html) ??
                            RegExp(r'''<meta[^>]*content=["'](.*?)["'][^>]*property=["']og:description["']''', caseSensitive: false).firstMatch(html) ??
                            RegExp(r'''<meta[^>]*name=["']description["'][^>]*content=["'](.*?)["']''', caseSensitive: false).firstMatch(html);
        if (ogDescMatch != null) {
          description = ogDescMatch.group(1);
        }
        description = _decodeHtmlEntities(description ?? '').trim();

        // Extract image
        String? imageUrl;
        final ogImageMatch = RegExp(r'''<meta[^>]*property=["']og:image["'][^>]*content=["'](.*?)["']''', caseSensitive: false).firstMatch(html) ??
                             RegExp(r'''<meta[^>]*content=["'](.*?)["'][^>]*property=["']og:image["']''', caseSensitive: false).firstMatch(html);
        if (ogImageMatch != null) {
          imageUrl = ogImageMatch.group(1);
        }

        // Extract site name
        String? siteName;
        final ogSiteMatch = RegExp(r'''<meta[^>]*property=["']og:site_name["'][^>]*content=["'](.*?)["']''', caseSensitive: false).firstMatch(html) ??
                            RegExp(r'''<meta[^>]*content=["'](.*?)["'][^>]*property=["']og:site_name["']''', caseSensitive: false).firstMatch(html);
        if (ogSiteMatch != null) {
          siteName = ogSiteMatch.group(1);
        } else {
          try {
            siteName = Uri.parse(cleanUrl).host;
          } catch (_) {}
        }
        siteName = _decodeHtmlEntities(siteName ?? '').trim();

        if (title.isEmpty) {
          try {
            title = Uri.parse(cleanUrl).host;
          } catch (_) {
            title = cleanUrl;
          }
        }

        final preview = LinkPreview(
          url: cleanUrl,
          title: title,
          description: description.isNotEmpty ? description : null,
          imageUrl: imageUrl != null && imageUrl.startsWith('http') ? imageUrl : null,
          siteName: siteName.isNotEmpty ? siteName : null,
        );

        _cache[cleanUrl] = preview;
        return preview;
      }
    } catch (_) {}

    // Fallback: return domain name link preview if scraping fails
    try {
      final host = Uri.parse(cleanUrl).host;
      if (host.isNotEmpty) {
        final fallback = LinkPreview(
          url: cleanUrl,
          title: host,
          siteName: host,
        );
        _cache[cleanUrl] = fallback;
        return fallback;
      }
    } catch (_) {}

    return null;
  }

  static String _decodeHtmlEntities(String text) {
    return text
        .replaceAll('&amp;', '&')
        .replaceAll('&lt;', '<')
        .replaceAll('&gt;', '>')
        .replaceAll('&quot;', '"')
        .replaceAll('&#39;', "'")
        .replaceAll('&apos;', "'");
  }
}
