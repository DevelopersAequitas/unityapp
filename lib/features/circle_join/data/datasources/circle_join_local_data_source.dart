import 'package:shared_preferences/shared_preferences.dart';

class CircleJoinLocalDataSource {
  static const String _requestIdKeyPrefix = 'join_request_id_';
  static const String _circleIdKeyPrefix = 'join_circle_id_';
  static const String _statusKeyPrefix = 'join_status_';

  Future<void> saveJoinRequest({
    required String circleId,
    required String requestId,
    required String status,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('$_requestIdKeyPrefix$circleId', requestId);
    await prefs.setString('$_circleIdKeyPrefix$requestId', circleId);
    await prefs.setString('$_statusKeyPrefix$requestId', status);
  }

  Future<String?> getRequestId(String circleId) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('$_requestIdKeyPrefix$circleId');
  }

  Future<String?> getCircleId(String requestId) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('$_circleIdKeyPrefix$requestId');
  }

  Future<String?> getStatus(String requestId) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('$_statusKeyPrefix$requestId');
  }

  Future<void> updateStatus(String requestId, String status) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('$_statusKeyPrefix$requestId', status);
  }

  Future<void> removeJoinRequest(String circleId) async {
    final prefs = await SharedPreferences.getInstance();
    final requestId = await getRequestId(circleId);
    if (requestId != null) {
      await prefs.remove('$_requestIdKeyPrefix$circleId');
      await prefs.remove('$_circleIdKeyPrefix$requestId');
      await prefs.remove('$_statusKeyPrefix$requestId');
    }
  }
}
