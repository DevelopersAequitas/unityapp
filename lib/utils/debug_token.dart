import 'package:shared_preferences/shared_preferences.dart';
import 'package:unity/services/auth_storage.dart';

/// DebugToken - Utility for debugging token storage issues
/// 
/// Use this to verify token is being saved and retrieved correctly
class DebugToken {
  static final AuthStorage _authStorage = AuthStorage();

  /// Debug method to check token status
  /// 
  /// This helps identify if token is being saved/retrieved correctly
  static Future<Map<String, dynamic>> checkTokenStatus() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.reload();
      
      final token = prefs.getString('auth_token');
      final isLoggedInFlag = prefs.getBool('is_logged_in') ?? false;
      final isLoggedIn = await _authStorage.isLoggedIn();
      final retrievedToken = await _authStorage.getToken();
      
      return {
        'token_exists': token != null,
        'token_value': token != null ? '${token.substring(0, token.length > 20 ? 20 : token.length)}...' : null,
        'token_length': token?.length ?? 0,
        'is_logged_in_flag': isLoggedInFlag,
        'is_logged_in_method': isLoggedIn,
        'retrieved_token_exists': retrievedToken != null,
        'retrieved_token_length': retrievedToken?.length ?? 0,
      };
    } catch (e) {
      return {
        'error': e.toString(),
      };
    }
  }
}

