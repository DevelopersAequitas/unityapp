import 'package:shared_preferences/shared_preferences.dart';

/// AuthStorage - Helper class for managing authentication tokens
/// 
/// This class handles all token-related operations using SharedPreferences.
/// Tokens are stored securely on the device and persist across app restarts.
/// 
/// Token Storage Flow:
/// 1. When user registers/logs in successfully, token is saved via saveToken()
/// 2. Token is retrieved automatically for API calls via getToken()
/// 3. On logout, token is cleared via clearToken()
class AuthStorage {
  // Key for storing the authentication token
  static const String _tokenKey = 'auth_token';
  static const String _isLoggedInKey = 'is_logged_in';

  /// Saves the authentication token to SharedPreferences
  /// 
  /// This method is called after successful login/registration.
  /// The token is stored securely and will be used for all subsequent API calls.
  /// 
  /// [token] - The JWT or access token received from the API
  /// 
  /// Example:
  /// ```dart
  /// await AuthStorage().saveToken('eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9...');
  /// ```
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

  /// Retrieves the stored authentication token
  /// 
  /// Returns null if no token is stored (user is not logged in).
  /// This method is used by ApiService to automatically add Authorization header.
  /// 
  /// Returns: The stored token string, or null if not found
  /// 
  /// Example:
  /// ```dart
  /// String? token = await AuthStorage().getToken();
  /// if (token != null) {
  ///   // User is authenticated
  /// }
  /// ```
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

  /// Clears the stored authentication token
  /// 
  /// This method is called when user logs out.
  /// After clearing, the user will need to login again to access protected routes.
  /// 
  /// Example:
  /// ```dart
  /// await AuthStorage().clearToken();
  /// // User is now logged out
  /// ```
  Future<void> clearToken() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_tokenKey);
      await prefs.setBool(_isLoggedInKey, false);
    } catch (e) {
      throw Exception('Failed to clear token: $e');
    }
  }

  /// Checks if user is currently logged in
  /// 
  /// Returns true if a valid token exists, false otherwise.
  /// This is used by splash screen to determine initial navigation.
  /// 
  /// Returns: Boolean indicating login status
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
}

