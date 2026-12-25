import '../../../../core/constants/api_endpoints.dart';
import '../../../../core/network/dio_client.dart';
import '../models/help_support_model.dart';

class HelpSupportRemoteDataSource {
  const HelpSupportRemoteDataSource(this._client);
  final DioClient _client;

  Future<HelpSupportModel> getHelpSupport() async {
    final response = await _client.dio.get<dynamic>(ApiEndpoints.helpSupport);
    final body = response.data;
    final data = body is Map ? body['data'] : null;
    if (data is! Map) throw const FormatException('No help details');
    return HelpSupportModel(Map<String, dynamic>.from(data));
  }
}
