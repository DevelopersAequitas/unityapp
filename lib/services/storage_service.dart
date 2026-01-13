import 'package:shared_preferences/shared_preferences.dart';

class StorageService {
  static const String _tokenKey = 'auth_token';
  static const String _isLoggedInKey = 'is_logged_in';

  // Save authentication token
  // This method now includes verification to ensure token is properly saved
  // This matches the behavior of AuthStorage.saveToken() for consistency
  Future<void> saveToken(String token) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      
      // Trim token to remove any whitespace
      final trimmedToken = token.trim();
      
      if (trimmedToken.isEmpty) {
        throw Exception('Cannot save empty token');
      }
      
      // Save token first
      final tokenSaved = await prefs.setString(_tokenKey, trimmedToken);
      if (!tokenSaved) {
        throw Exception('Failed to save token to SharedPreferences');
      }
      
      // Save login flag
      final flagSaved = await prefs.setBool(_isLoggedInKey, true);
      if (!flagSaved) {
        throw Exception('Failed to save login flag to SharedPreferences');
      }
      
      // Force commit to ensure data is persisted
      // This is critical for ensuring token is saved to disk
      await prefs.reload();
      
      // Verify it was saved correctly
      final savedToken = prefs.getString(_tokenKey);
      if (savedToken == null || savedToken.isEmpty) {
        throw Exception('Token verification failed: token is null or empty after save');
      }
      
      if (savedToken.trim() != trimmedToken) {
        throw Exception('Token verification failed: saved token does not match');
      }
    } catch (e) {
      throw Exception('Failed to save token: $e');
    }
  }

  // Get authentication token
  // Reloads SharedPreferences to ensure we have latest data from disk
  Future<String?> getToken() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      // Reload to ensure we have latest data from disk
      await prefs.reload();
      final token = prefs.getString(_tokenKey);
      // Return token only if it's not empty
      if (token != null && token.isNotEmpty && token.trim().isNotEmpty) {
        return token;
      }
      return null;
    } catch (e) {
      return null;
    }
  }

  // Check if user is logged in
  // Reloads SharedPreferences to ensure we have latest data from disk
  Future<bool> isLoggedIn() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      
      // Reload to ensure we have latest data from disk
      // This is critical for accurate token checking
      await prefs.reload();
      
      // Check token first (most reliable indicator)
      final token = prefs.getString(_tokenKey);
      final hasValidToken = token != null && token.isNotEmpty && token.trim().isNotEmpty;
      
      // If token exists, user is logged in (regardless of flag)
      // This ensures token persistence works even if flag is incorrect
      if (hasValidToken) {
        return true;
      }
      
      // If no token, check flag as secondary indicator
      final isLoggedInFlag = prefs.getBool(_isLoggedInKey) ?? false;
      
      // Return true only if both flag is true and token exists
      return isLoggedInFlag && hasValidToken;
    } catch (e) {
      // On any error, return false (user is not logged in)
      return false;
    }
  }

  // Clear authentication data (logout)
  Future<void> clearAuth() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_tokenKey);
    await prefs.setBool(_isLoggedInKey, false);
  }
}

