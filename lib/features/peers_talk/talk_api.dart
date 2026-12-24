import 'package:flutter/foundation.dart';
import 'package:dio/dio.dart';
import '../../core/cache/app_cache_keys.dart';
import '../../core/cache/hive_cache_store.dart';
import '../../core/constants/api_endpoints.dart';
import '../../core/constants/app_environment.dart';
import '../../core/services/activity_limits_service.dart';

part 'session/talk_error.dart';
part 'session/talk_grant.dart';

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
          ApiEndpoints.peersTalkRooms,
          ApiEndpoints.peersTalkHighlights,
          ApiEndpoints.peersTalkMyRooms,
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
        '$base${ApiEndpoints.peersTalk}/$path',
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
          '${ApiEndpoints.peersTalk}/${path.split('?').first} -> $status '
          'in ${requestTimer.elapsedMilliseconds}ms',
        );
      }
      if (status < 200 ||
          status >= 300 ||
          result is! Json ||
          result['success'] == false ||
          result['status'] == false) {
        final err = result is Json ? result['error'] : null;
        // Free plan limits answer with a top-level error_code.
        final limitCode = result is Json && status == 403
            ? result['error_code']?.toString() ?? ''
            : '';
        if (limitCode.isNotEmpty) {
          ActivityLimitsService.instance.handleBlockedBody(result);
        }
        final code = err is Json ? err['code']?.toString() ?? '' : limitCode;
        final backendMessage = err is Json
            ? err['message']?.toString().trim() ?? ''
            : limitCode.isNotEmpty
            ? result['message']?.toString().trim() ?? ''
            : '';
        if (kDebugMode) {
          final traceMessage = backendMessage.isNotEmpty
              ? backendMessage
              : result is Json
              ? (result['message'] ?? result['detail'])?.toString()
              : result?.toString();
          debugPrint(
            '[Group Discussion API] ${method.toUpperCase()} '
            '${ApiEndpoints.peersTalk}/${path.split('?').first} -> $status'
            ' in ${requestTimer.elapsedMilliseconds}ms'
            '${code.isEmpty ? '' : ' code=$code'}'
            '${traceMessage == null || traceMessage.isEmpty ? '' : ' backend="$traceMessage"'}',
          );
        }
        throw TalkError(
          _failureMessage(status, code, backendMessage),
          status: status,
          code: code,
        );
      }
      // Only reads the usage counters, never the credentials.
      ActivityLimitsService.instance.handleResponseBody(result);
      final data = result['data'];
      if (data is Json) return data;
      if (data is List) {
        return {
          'items': data,
          'pagination': result['pagination'] ?? result['meta'],
        };
      }
      if (status == 204) return {};
      throw const TalkError('Something went wrong. Try again.');
    } on DioException catch (error) {
      if (kDebugMode) {
        debugPrint(
          '[Group Discussion API] ${method.toUpperCase()} '
          '${ApiEndpoints.peersTalk}/${path.split('?').first} connection failure '
          'in ${requestTimer.elapsedMilliseconds}ms '
          'type=${error.type.name} message=${error.message ?? 'none'}',
        );
      }
      throw const TalkError('Your connection dropped. Try again.');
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
    ApiEndpoints.peersTalkRooms,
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
  Future<Json> details(String id) =>
      request(ApiEndpoints.peersTalkRoom(segment(id)));
  Future<Json> setReminder(String id, bool enabled) => request(
    ApiEndpoints.peersTalkRoomReminder(segment(id)),
    method: enabled ? 'PUT' : 'DELETE',
  );
  Future<Json> participants(String session, int page) => request(
    ApiEndpoints.peersTalkSessionAction(
      segment(session),
      ApiEndpoints.peersTalkParticipants,
    ),
    query: {'page': page, 'per_page': 30},
  );
}
