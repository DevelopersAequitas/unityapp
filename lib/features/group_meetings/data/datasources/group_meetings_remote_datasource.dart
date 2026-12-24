import 'package:dio/dio.dart';
import '../../../../core/constants/api_endpoints.dart';
import '../../../../core/network/dio_client.dart';

abstract class GroupMeetingsRemoteDataSource {
  Future<dynamic> config();
  Future<dynamic> list(String tab, int page);
  Future<dynamic> get(String id);
  Future<dynamic> create(Map<String, dynamic> body, String requestKey);
  Future<dynamic> update(String id, Map<String, dynamic> body);
  Future<dynamic> removeGuest(String id, String peerId, int version);

  /// respond, guests, confirm, leave, cancel or complete.
  Future<dynamic> action(
    String id,
    String action, [
    Map<String, dynamic> body = const {},
  ]);
}

class GroupMeetingsRemoteDataSourceImpl
    implements GroupMeetingsRemoteDataSource {
  final DioClient dioClient;

  const GroupMeetingsRemoteDataSourceImpl({required this.dioClient});

  Dio get _dio => dioClient.dio;

  @override
  Future<dynamic> config() async =>
      (await _dio.get(ApiEndpoints.groupMeetingConfig)).data;

  @override
  Future<dynamic> list(String tab, int page) async => (await _dio.get(
    ApiEndpoints.groupMeetings,
    queryParameters: {'tab': tab, 'page': page},
  )).data;

  @override
  Future<dynamic> get(String id) async =>
      (await _dio.get(ApiEndpoints.groupMeeting(id))).data;

  @override
  Future<dynamic> create(Map<String, dynamic> body, String requestKey) async =>
      (await _dio.post(
        ApiEndpoints.groupMeetings,
        data: body,
        options: Options(headers: {'Idempotency-Key': requestKey}),
      )).data;

  @override
  Future<dynamic> update(String id, Map<String, dynamic> body) async =>
      (await _dio.patch(ApiEndpoints.groupMeeting(id), data: body)).data;

  @override
  Future<dynamic> removeGuest(String id, String peerId, int version) async =>
      (await _dio.delete(
        ApiEndpoints.groupMeetingGuest(id, peerId),
        data: {'version': version},
      )).data;

  @override
  Future<dynamic> action(
    String id,
    String action, [
    Map<String, dynamic> body = const {},
  ]) async => (await _dio.post(
    ApiEndpoints.groupMeetingAction(id, action),
    data: body,
  )).data;
}
