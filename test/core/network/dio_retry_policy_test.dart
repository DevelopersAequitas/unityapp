import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:unity_app/core/cache/cache_store.dart';
import 'package:unity_app/core/network/dio_client.dart';

/// Regression tests for QA finding NET-RETRY-01 (P2): `_RetryInterceptor`
/// retried every HTTP method on receive/send timeouts and 502/503/504, so a
/// POST that the server had already processed (create post / deal / order /
/// payment) could be executed up to three times.

class _NullCache extends Fake implements CacheStore {
  @override
  Future<T?> get<T>(String boxName, String key) async => null;
}

typedef _Outcome = Future<ResponseBody> Function(RequestOptions options);

class _CountingAdapter implements HttpClientAdapter {
  _CountingAdapter(this.outcome);

  final _Outcome outcome;
  int calls = 0;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) {
    calls++;
    return outcome(options);
  }

  @override
  void close({bool force = false}) {}
}

_Outcome _throws(DioExceptionType type) => (options) async =>
    throw DioException(requestOptions: options, type: type);

_Outcome _status(int code) =>
    (options) async => ResponseBody.fromString('{}', code);

Future<int> _send(String method, _Outcome outcome) async {
  final adapter = _CountingAdapter(outcome);
  final client = DioClient(
    cacheStore: _NullCache(),
    customDio: Dio(BaseOptions(baseUrl: 'https://example.invalid/api/v1')),
  );
  // DioClient's constructor installs its own IO adapter on any Dio it is
  // given, so the fake transport must be attached afterwards. This guarantees
  // the test never touches the network.
  client.dio.httpClientAdapter = adapter;
  try {
    await client.dio.request<dynamic>('/qa-probe', options: Options(method: method));
  } on DioException {
    // The final failure is expected; only the number of sends matters.
  }
  return adapter.calls;
}

void main() {
  group('non-idempotent requests must not be replayed once sent', () {
    for (final method in ['POST', 'PATCH']) {
      test('$method is NOT retried after a receive timeout', () async {
        expect(await _send(method, _throws(DioExceptionType.receiveTimeout)), 1);
      });

      test('$method is NOT retried after a send timeout', () async {
        expect(await _send(method, _throws(DioExceptionType.sendTimeout)), 1);
      });

      test('$method is NOT retried after 502/503/504', () async {
        for (final code in [502, 503, 504]) {
          expect(await _send(method, _status(code)), 1, reason: 'HTTP $code');
        }
      });

      test('$method IS retried when the connection was never established', () async {
        expect(
          await _send(method, _throws(DioExceptionType.connectionTimeout)),
          3,
        );
      });
    }
  });

  group('idempotent requests keep their resilience', () {
    test('GET is retried twice after a receive timeout', () async {
      expect(await _send('GET', _throws(DioExceptionType.receiveTimeout)), 3);
    });

    test('GET is retried twice after HTTP 503', () async {
      expect(await _send('GET', _status(503)), 3);
    });

    test('GET is not retried on a 404', () async {
      expect(await _send('GET', _status(404)), 1);
    });
  });
}
