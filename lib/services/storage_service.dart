import 'package:unity/services/auth_storage.dart';

/// StorageService - Delegates to AuthStorage for auth persistence
///
/// Uses AuthStorage which implements dual storage (secure + SharedPreferences)
/// to ensure login credentials persist across app updates.
class StorageService {
  final AuthStorage _authStorage = AuthStorage();

  Future<void> saveToken(String token) async {
    await _authStorage.saveToken(token);
  }

  Future<String?> getToken() async {
    return _authStorage.getToken();
  }

  Future<bool> isLoggedIn() async {
    return _authStorage.isLoggedIn();
  }

  Future<void> clearAuth() async {
    await _authStorage.clearToken();
  }

  Future<String?> getUserId() async {
    return _authStorage.getUserId();
  }
}
