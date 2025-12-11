import 'package:unity/services/auth_storage.dart';

/// TokenHelper - Utility class for token extraction and management
/// 
/// Provides helper methods for extracting tokens from API responses
/// and managing token storage with verification.
class TokenHelper {
  static final AuthStorage _authStorage = AuthStorage();

  /// Extracts token from API response data
  /// 
  /// Supports multiple response formats:
  /// 1. { "data": { "token": { "access_token": "..." } } }
  /// 2. { "data": { "access_token": "..." } }
  /// 3. { "access_token": "..." }
  /// 4. { "token": "..." }
  /// 5. { "data": { "token": "..." } }
  static String? extractToken(dynamic data) {
    if (data == null) return null;

    try {
      if (data is! Map<String, dynamic>) {
        return null;
      }

      // Try nested structure: data.token.access_token
      final responseData = data['data'];
      if (responseData != null && responseData is Map) {
        final tokenData = responseData['token'];
        if (tokenData != null) {
          if (tokenData is Map) {
            // Structure: { "data": { "token": { "access_token": "..." } } }
            return tokenData['access_token'] as String?;
          } else if (tokenData is String) {
            // Structure: { "data": { "token": "..." } }
            return tokenData;
          }
        } else if (responseData['access_token'] != null) {
          // Structure: { "data": { "access_token": "..." } }
          return responseData['access_token'] as String?;
        }
      }

      // Try direct access_token
      if (data['access_token'] != null) {
        return data['access_token'] as String?;
      }

      // Try direct token
      if (data['token'] != null) {
        if (data['token'] is String) {
          return data['token'] as String?;
        } else if (data['token'] is Map) {
          return data['token']['access_token'] as String?;
        }
      }

      return null;
    } catch (e) {
      return null;
    }
  }

  /// Saves token and verifies it was saved correctly
  /// 
  /// Returns true if token was saved and verified, false otherwise
  static Future<bool> saveAndVerifyToken(String token) async {
    try {
      // Save token
      await _authStorage.saveToken(token);
      
      // Wait a moment for SharedPreferences to commit
      await Future.delayed(const Duration(milliseconds: 100));
      
      // Verify token was saved
      final savedToken = await _authStorage.getToken();
      
      if (savedToken == null || savedToken.isEmpty) {
        return false;
      }
      
      // Verify it matches what we tried to save
      if (savedToken.trim() != token.trim()) {
        return false;
      }
      
      return true;
    } catch (e) {
      return false;
    }
  }

  /// Gets valid token from storage
  /// 
  /// Returns token only if it exists and is not empty
  static Future<String?> getValidToken() async {
    try {
      final token = await _authStorage.getToken();
      if (token != null && token.isNotEmpty && token.trim().isNotEmpty) {
        return token.trim();
      }
      return null;
    } catch (e) {
      return null;
    }
  }
}
