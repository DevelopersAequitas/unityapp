import 'package:flutter/foundation.dart';
import 'package:dio/dio.dart';
import '../../core/cache/app_cache_keys.dart';
import '../../core/cache/hive_cache_store.dart';
import '../../core/constants/app_environment.dart';

typedef Json = Map<String, dynamic>;
List<Json> rows(dynamic value) =>
    value is List ? value.whereType<Json>().toList() : [];
String segment(dynamic id) {
  if (id is! String || !RegExp(r'^[a-zA-Z0-9_-]+$').hasMatch(id)) {
    throw const TalkError('Invalid room or participant identifier.');
  }
  return id;
}

class TalkError implements Exception {
  const TalkError(this.message, {this.code = '', this.status});
  final String message, code;
  final int? status;
  bool get terminal =>
      status == 401 ||
      status == 404 ||
      [
        'PARTICIPANT_REMOVED',
        'ROOM_FORBIDDEN',
        'SESSION_ENDED',
        'SESSION_NOT_FOUND',
      ].contains(code);
  @override
  String toString() => message;
}

// Isolated transport: credential responses must never enter Unity's HTTP logs or cache.
class TalkApi {
  TalkApi({Dio? client, Future<String> Function()? login})
    : _client =
          client ??
          Dio(
            BaseOptions(
              connectTimeout: const Duration(seconds: 12),
              receiveTimeout: const Duration(seconds: 15),
              sendTimeout: const Duration(seconds: 12),
            ),
          ),
      _login = login ?? _readLogin;
  final Dio _client;
  final Future<String> Function() _login;
  static Future<String> _readLogin() async {
    final token = await HiveCacheStore().get<dynamic>(
      AppCacheBoxes.authBox,
      AppCacheKeys.authToken,
    );
    return token?.toString().trim() ?? '';
  }

  Future<String> authorize(String path, String socket, String channel) async {
    final origin = Uri.parse(AppEnvironment.baseUrl);
    final login = await _login();
    if (origin.scheme != 'https' || login.isEmpty || !path.startsWith('/')) {
      throw const TalkError('Socket authorization unavailable.');
    }
    final response = await _client.post<dynamic>(
      origin.replace(path: path).toString(),
      data: {'socket_id': socket, 'channel_name': channel},
      options: Options(
        followRedirects: false,
        headers: {
          'Authorization': 'Bearer $login',
          'Accept': 'application/json',
        },
      ),
    );
    return response.data['auth'] as String;
  }

  Future<Json> request(
    String path, {
    String method = 'GET',
    Json? query,
    Json? body,
  }) async {
    final requestTimer = Stopwatch()..start();
    final traceDiscovery =
        kDebugMode &&
        {
          'rooms',
          'highlights',
          'my-rooms',
          'recommended',
        }.contains(path.split('/').first);
    final base = AppEnvironment.baseUrl;
    if (Uri.parse(base).scheme != 'https') {
      throw const TalkError('Secure connection required.');
    }
    final login = await _login();
    if (login.isEmpty) {
      throw const TalkError('Please sign in again.', status: 401);
    }
    try {
      Future<Response<dynamic>> send() => _client.request<dynamic>(
        '$base/peers-talk/$path',
        queryParameters: query,
        data: body ?? (method == 'POST' ? <String, dynamic>{} : null),
        options: Options(
          method: method,
          followRedirects: false,
          validateStatus: (_) => true,
          headers: {
            'Authorization': 'Bearer $login',
            'Accept': 'application/json',
            'Cache-Control': 'no-store',
          },
          contentType: Headers.jsonContentType,
        ),
      );
      var response = await send();
      // Only replay safe reads. Replaying a reaction would undo it.
      for (
        int retry = 0;
        method == 'GET' && response.statusCode == 429 && retry < 2;
        retry++
      ) {
        final seconds =
            int.tryParse(response.headers.value('retry-after') ?? '') ??
            (1 << retry);
        if (seconds > 8) break;
        await Future<void>.delayed(Duration(seconds: seconds.clamp(1, 8)));
        if (await _login() != login || AppEnvironment.baseUrl != base) break;
        response = await send();
      }
      final result = response.data;
      final status = response.statusCode ?? 0;
      if (traceDiscovery) {
        debugPrint(
          '[Group Discussion timing] ${method.toUpperCase()} '
          '/peers-talk/${path.split('?').first} -> $status '
          'in ${requestTimer.elapsedMilliseconds}ms',
        );
      }
      if (status < 200 ||
          status >= 300 ||
          result is! Json ||
          result['success'] == false ||
          result['status'] == false) {
        final err = result is Json ? result['error'] : null;
        final code = err is Json ? err['code']?.toString() ?? '' : '';
        final backendMessage = err is Json
            ? err['message']?.toString().trim() ?? ''
            : '';
        if (kDebugMode) {
          final traceMessage = backendMessage.isNotEmpty
              ? backendMessage
              : result is Json
              ? (result['message'] ?? result['detail'])?.toString()
              : result?.toString();
          debugPrint(
            '[Group Discussion API] ${method.toUpperCase()} '
            '/peers-talk/${path.split('?').first} -> $status'
            ' in ${requestTimer.elapsedMilliseconds}ms'
            '${code.isEmpty ? '' : ' code=$code'}'
            '${traceMessage == null || traceMessage.isEmpty ? '' : ' backend="$traceMessage"'}',
          );
        }
        throw TalkError(
          switch (status) {
            401 => 'Your login expired. Please sign in again.',
            403 =>
              code == 'ROOM_FORBIDDEN' && backendMessage.isNotEmpty
                  ? backendMessage
                  : 'You no longer have permission for this action.',
            404 => 'This room or session is unavailable.',
            409 =>
              code == 'SESSION_ENDED'
                  ? 'This conversation has ended.'
                  : 'The room changed or is full. Refresh and try again.',
            422 =>
              backendMessage.isNotEmpty
                  ? backendMessage
                  : 'Check the room details and try again.',
            429 => 'Please wait before trying again.',
            503 => 'Audio is unavailable. Try again later.',
            _ => 'Could not load Group Discussion. Please retry.',
          },
          status: status,
          code: code,
        );
      }
      final data = result['data'];
      if (data is Json) return data;
      if (data is List) {
        return {
          'items': data,
          'pagination': result['pagination'] ?? result['meta'],
        };
      }
      if (status == 204) return {};
      throw const TalkError('Unexpected Group Discussion response.');
    } on DioException catch (error) {
      if (kDebugMode) {
        debugPrint(
          '[Group Discussion API] ${method.toUpperCase()} '
          '/peers-talk/${path.split('?').first} connection failure '
          'in ${requestTimer.elapsedMilliseconds}ms '
          'type=${error.type.name} message=${error.message ?? 'none'}',
        );
      }
      throw const TalkError('Connection interrupted. Please retry.');
    }
  }

  Future<Json> post(String path, [Json? body]) =>
      request(path, method: 'POST', body: body);
  Future<Json> rooms({
    String? industry,
    String search = '',
    String? cursor,
    String? status,
    String? scope,
    String? scopeId,
  }) => request(
    'rooms',
    query: {
      if (search.isNotEmpty) 'q': search,
      'cursor': ?cursor,
      'status': ?status,
      'scope': ?scope,
      'scope_id': ?scopeId,
      'industry_category_id': ?industry,
      'limit': 30,
    },
  );
  Future<Json> details(String id) => request('rooms/${segment(id)}');
  Future<Json> setReminder(String id, bool enabled) => request(
    'rooms/${segment(id)}/reminder',
    method: enabled ? 'PUT' : 'DELETE',
  );
  Future<Json> participants(String session, int page) => request(
    'sessions/${segment(session)}/participants',
    query: {'page': page, 'per_page': 30},
  );
}

class TalkGrant {
  TalkGrant._(
    this.session,
    this.app,
    this.channel,
    this.uid,
    this.token,
    this.expires,
    this.renew,
    this.role,
    this.publish,
  );
  final String session, app, channel, token, role;
  final int uid;
  final DateTime expires, renew;
  final bool publish;
  factory TalkGrant.parse(Json data, {String? expected, DateTime? now}) {
    const invalid = TalkError('Invalid or expired audio access. Please retry.');
    String field(String name) {
      final v = data[name];
      if (v is! String || v.trim().isEmpty) throw invalid;
      return v.trim();
    }

    final session = segment(field('session_id')), role = field('role');
    final uid = data['rtc_uid'], allowed = data['can_publish_audio'];
    final expires = DateTime.tryParse(field('expires_at')),
        renew = DateTime.tryParse(field('renew_after'));
    if ((expected != null && session != expected) ||
        uid is! int ||
        uid <= 0 ||
        uid > 0xffffffff ||
        allowed is! bool ||
        !['host', 'speaker', 'moderator', 'listener'].contains(role) ||
        expires == null ||
        renew == null ||
        !expires.isUtc ||
        !renew.isUtc ||
        !expires.isAfter(now ?? DateTime.now()) ||
        !renew.isBefore(expires)) {
      throw invalid;
    }
    return TalkGrant._(
      session,
      field('app_id'),
      field('channel_name'),
      uid,
      field('token'),
      expires,
      renew,
      role,
      allowed,
    );
  }
  void verifyRenewal(TalkGrant next) {
    if (next.app != app ||
        next.session != session ||
        next.uid != uid ||
        next.channel != channel) {
      throw const TalkError('The audio session changed. Rejoin the room.');
    }
  }
}
