import 'dart:async';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:unity_app/core/constants/api_endpoints.dart';
import 'package:unity_app/core/network/dio_client.dart';
import 'package:unity_app/features/auth/data/datasources/auth_local_datasource.dart';
import 'package:unity_app/features/auth/data/datasources/auth_remote_datasource.dart';
import 'package:unity_app/features/auth/data/models/user_model.dart';
import 'package:unity_app/features/auth/data/repositories_impl/auth_repository_impl.dart';
import 'package:unity_app/features/auth/domain/usecases/logout_usecase.dart';

class _Local extends Fake implements AuthLocalDataSource {
  String? token = 'old';

  @override
  Future<({UserModel? user, String? token})> getAuthData() async =>
      (user: null, token: token);

  @override
  Future<void> clearAuthData() async {
    token = null;
  }
}

class _Transport extends Fake implements HttpClientAdapter {
  final request = Completer<RequestOptions>();
  final response = Completer<ResponseBody>();

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) {
    request.complete(options);
    return response.future;
  }
}

void main() {
  late _Local local;
  late _Transport transport;
  late LogoutUseCase logout;

  setUp(() {
    local = _Local();
    transport = _Transport();
    final client = DioClient();
    client.dio.httpClientAdapter = transport;
    logout = LogoutUseCase(
      AuthRepositoryImpl(
        remoteDataSource: AuthRemoteDataSourceImpl(dioClient: client),
        localDataSource: local,
      ),
    );
  });

  for (final status in [204, 401, 503]) {
    test('late HTTP $status leaves the next session intact', () async {
      final base = ApiEndpoints.baseUrl;
      await logout();
      expect(local.token, isNull);
      local.token = 'new';
      final request = await transport.request.future;
      expect(request.method, 'POST');
      expect(request.uri.toString(), '$base/auth/logout');
      expect(request.headers['Authorization'], 'Bearer old');
      expect(request.data, isNull);
      transport.response.complete(ResponseBody.fromString('', status));
      await Future<void>.delayed(Duration.zero);
      expect(local.token, 'new');
    });
  }

  test('expiry and blank tokens only clear local data', () async {
    await logout.clearExpiredSession();
    expect(local.token, isNull);
    local.token = ' ';
    await logout();
    await Future<void>.delayed(Duration.zero);
    expect(local.token, isNull);
    expect(transport.request.isCompleted, isFalse);
  });
}
