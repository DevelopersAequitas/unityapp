import 'dart:io';
import 'package:dio/dio.dart';
import 'package:dio/io.dart';
import 'package:flutter/foundation.dart';
import 'package:unity_app/core/utils/media_url_utils.dart';
import '../cache/app_cache_keys.dart';
import '../cache/cache_store.dart';
import '../cache/hive_cache_store.dart';
import '../constants/app_environment.dart';
import '../services/activity_limits_service.dart';
import 'api_exception.dart';

class DioClient {
  late final Dio dio;
  final CacheStore? cacheStore;

  static String _resolveSafeBaseUrl() {
    try {
      final url = AppEnvironment.baseUrl.trim();
      final uri = Uri.tryParse(url);
      final isValid =
          uri != null &&
          (uri.scheme == 'https' || uri.scheme == 'http') &&
          uri.host.isNotEmpty;
      if (!isValid) {
        return AppEnvironment.defaultProdBaseUrl;
      }
      if (!AppEnvironment.isDevEnvironmentActive &&
          url.contains(AppEnvironment.defaultDevDomain)) {
        return AppEnvironment.prodBaseUrl;
      }
      return url;
    } catch (_) {
      return AppEnvironment.defaultProdBaseUrl;
    }
  }

  DioClient({this.cacheStore, Dio? customDio}) {
    dio =
        customDio ??
        Dio(
          BaseOptions(
            baseUrl: _resolveSafeBaseUrl(),
            connectTimeout: const Duration(seconds: 30),
            receiveTimeout: const Duration(seconds: 30),
            sendTimeout: const Duration(seconds: 30),
            headers: {
              'Content-Type': 'application/json',
              'Accept': 'application/json',
            },
          ),
        );

    if (!kIsWeb) {
      dio.httpClientAdapter = IOHttpClientAdapter(
        createHttpClient: () {
          final client = HttpClient();
          // Keep idleTimeout short so stale connections dropped by mobile networks
          // or reverse proxies are cleaned up before causing connection timeout errors.
          client.idleTimeout = const Duration(seconds: 10);
          client.connectionTimeout = const Duration(seconds: 30);
          return client;
        },
      );
    }

    dio.interceptors.addAll([
      _RetryInterceptor(dio: dio),
      // Must stay before the error-mapping interceptor below (which rejects
      // and skips later interceptors) so 403 limit errors are seen.
      InterceptorsWrapper(
        onResponse: (response, handler) {
          ActivityLimitsService.instance.handleResponseBody(response.data);
          handler.next(response);
        },
        onError: (error, handler) {
          ActivityLimitsService.instance.handleError(error);
          handler.next(error);
        },
      ),
      QueuedInterceptorsWrapper(
        onRequest: (options, handler) async {
          try {
            final store = cacheStore ?? HiveCacheStore();
            final rawToken = await store.get<dynamic>(
              AppCacheBoxes.authBox,
              AppCacheKeys.authToken,
            );
            final token = rawToken?.toString().trim() ?? '';
            if (token.isNotEmpty) {
              final userMap = await store.get<dynamic>(
                AppCacheBoxes.authBox,
                AppCacheKeys.authUser,
              );
              if (userMap is Map) {
                AppEnvironment.adjustEnvironmentForIdentifier(
                  userMap['email']?.toString(),
                  phone: userMap['phone']?.toString(),
                );
              } else {
                AppEnvironment.resetToDefault();
              }
              options.headers['Authorization'] = 'Bearer $token';
              MediaUrlUtils.setAuthToken(token);
            }
          } catch (_) {
            AppEnvironment.resetToDefault();
          }
          try {
            options.baseUrl = _resolveSafeBaseUrl();
          } catch (_) {
            options.baseUrl = AppEnvironment.defaultProdBaseUrl;
          }
          return handler.next(options);
        },
        onError: (DioException error, handler) {
          final message = _extractErrorMessage(error);
          final customError = _mapDioException(error, message);
          if (kDebugMode) {
            final p = error.requestOptions.path;
            final isMuted =
                p.contains('/chats') ||
                p.contains('/members/online-heartbeat') ||
                p.contains('/me/connection-requests');
            if (!isMuted) {
              debugPrint(
                '[HTTP] ERR ${error.response?.statusCode ?? error.type.name} '
                '${error.requestOptions.method} ${error.requestOptions.uri} -> '
                '$message | data=${error.response?.data}',
              );
            }
          }
          return handler.reject(
            DioException(
              requestOptions: error.requestOptions,
              error: customError,
              response: error.response,
              type: error.type,
              message: message,
            ),
          );
        },
      ),
      if (kDebugMode)
        InterceptorsWrapper(
          onRequest: (options, handler) {
            final p = options.path;
            final isMuted =
                p.contains('/chats') ||
                p.contains('/members/online-heartbeat') ||
                p.contains('/me/connection-requests');
            if (!isMuted) {
              debugPrint('[HTTP] -> ${options.method} ${options.uri}');
            }
            return handler.next(options);
          },
          onResponse: (response, handler) {
            final p = response.requestOptions.path;
            final isMuted =
                p.contains('/chats') ||
                p.contains('/members/online-heartbeat') ||
                p.contains('/me/connection-requests');
            if (!isMuted) {
              debugPrint(
                '[HTTP] <- ${response.statusCode} ${response.requestOptions.uri}',
              );
            }
            return handler.next(response);
          },
          onError: (DioException error, handler) {
            final p = error.requestOptions.path;
            final isMuted =
                p.contains('/chats') ||
                p.contains('/members/online-heartbeat') ||
                p.contains('/me/connection-requests');
            if (!isMuted) {
              debugPrint(
                '[HTTP] ERR ${error.response?.statusCode ?? '---'} ${error.requestOptions.uri} (${error.message}) | data=${error.response?.data}',
              );
            }
            return handler.next(error);
          },
        ),
    ]);
  }

  static String _extractErrorMessage(DioException error) {
    if (error.type == DioExceptionType.sendTimeout) {
      return 'Upload timed out. Please check your connection and try again.';
    }
    if (error.type == DioExceptionType.connectionTimeout ||
        error.type == DioExceptionType.receiveTimeout) {
      return 'Connection timed out. Please try again.';
    }
    final respData = error.response?.data;
    if (respData is Map) {
      final map = Map<String, dynamic>.from(respData);
      if (map['errors'] is Map && (map['errors'] as Map).isNotEmpty) {
        final errMap = map['errors'] as Map;
        final messages = <String>[];
        for (final entry in errMap.entries) {
          final val = entry.value;
          if (val is List && val.isNotEmpty) {
            messages.add('${entry.key}: ${val.first}');
          } else if (val is String && val.trim().isNotEmpty) {
            messages.add('${entry.key}: $val');
          }
        }
        if (messages.isNotEmpty) {
          return messages.join(' | ');
        }
      }
      final msg = map['message'] ?? map['error'] ?? map['detail'];
      if (msg != null && msg.toString().trim().isNotEmpty) {
        return msg.toString().trim();
      }
      return 'HTTP ${error.response?.statusCode ?? ''} error: $map';
    }
    if (respData is String && respData.trim().isNotEmpty) {
      final trimmed = respData.trim();
      if (trimmed.toLowerCase().contains('<html') ||
          trimmed.toLowerCase().contains('<!doctype')) {
        return 'HTTP ${error.response?.statusCode ?? ''} HTML error response';
      }
      return trimmed.length > 300 ? '${trimmed.substring(0, 300)}...' : trimmed;
    }
    return error.message ?? 'Network connection error (${error.type.name})';
  }

  static ApiException _mapDioException(DioException error, String message) {
    final status = error.response?.statusCode;
    final method = error.requestOptions.method;
    final url = error.requestOptions.uri.toString();
    final data = error.response?.data;

    if (status == 401 || status == 403) {
      return UnauthorizedException(message, status, data, method, url);
    }
    if (status != null && status >= 500) {
      return ServerException(message, status, data, method, url);
    }
    if (error.type == DioExceptionType.connectionTimeout ||
        error.type == DioExceptionType.sendTimeout ||
        error.type == DioExceptionType.receiveTimeout ||
        error.type == DioExceptionType.connectionError) {
      return NetworkException(message, method, url);
    }
    return ApiException(
      message: message,
      statusCode: status,
      data: data,
      requestMethod: method,
      requestUrl: url,
    );
  }
}

class _RetryInterceptor extends Interceptor {
  final Dio dio;
  static const int _maxRetries = 2;

  _RetryInterceptor({required this.dio});

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final requestOptions = err.requestOptions;
    final retryCount = (requestOptions.extra['_retryCount'] as int?) ?? 0;

    final shouldRetry = _isRetryable(err) && retryCount < _maxRetries;

    if (shouldRetry) {
      final nextRetry = retryCount + 1;
      requestOptions.extra['_retryCount'] = nextRetry;

      final delayMs = 350 * nextRetry;
      if (kDebugMode) {
        debugPrint(
          '[DioRetry] Retrying request ($nextRetry/$_maxRetries) in ${delayMs}ms for ${requestOptions.uri} due to ${err.type}',
        );
      }

      await Future.delayed(Duration(milliseconds: delayMs));

      try {
        final response = await dio.fetch(requestOptions);
        return handler.resolve(response);
      } on DioException catch (retryErr) {
        return handler.next(retryErr);
      } catch (e) {
        return handler.next(err);
      }
    }

    return handler.next(err);
  }

  bool _isRetryable(DioException error) {
    if (error.type == DioExceptionType.cancel) return false;

    // POST/PATCH are not idempotent: after a send/receive timeout or a 5xx the
    // server may already have executed the request. Replaying it would
    // duplicate posts, deals, orders and payments. Only retry them when the
    // connection was never established, i.e. the request cannot have been
    // processed.
    final method = error.requestOptions.method.toUpperCase();
    if (method == 'POST' || method == 'PATCH') {
      return error.type == DioExceptionType.connectionTimeout;
    }

    // Retry on connection drops, timeouts, and socket exceptions
    if (error.type == DioExceptionType.connectionTimeout ||
        error.type == DioExceptionType.sendTimeout ||
        error.type == DioExceptionType.receiveTimeout ||
        error.type == DioExceptionType.connectionError) {
      return true;
    }

    // Retry on temporary server bad gateways
    final status = error.response?.statusCode;
    if (status != null && (status == 502 || status == 503 || status == 504)) {
      return true;
    }

    if (error.error is SocketException || error.error is HttpException) {
      return true;
    }

    return false;
  }
}
