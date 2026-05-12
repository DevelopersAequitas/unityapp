import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:unity/core/constants/api_endpoints.dart';
import 'package:unity/services/auth_storage.dart';

/// ApiService - Centralized API service with automatic token injection
/// 
/// This service handles all HTTP requests to the backend API.
/// It automatically includes the Bearer token in the Authorization header
/// for all protected API calls.
/// 
/// Token Usage Flow:
/// 1. ApiService retrieves token from AuthStorage before each request
/// 2. Token is added to headers as: Authorization: Bearer <token>
/// 3. If token is missing, request proceeds without auth header
/// 4. On 401 Unauthorized, token should be cleared and user redirected to login
class ApiService {
  // Base URL for the API
  static const String baseUrl = ApiEndpoints.baseUrl;
  
  final AuthStorage _authStorage = AuthStorage();

  Future<String?> getToken() async {
    return await _authStorage.getToken();
  }

  /// Helper to get Uri for an endpoint
  Uri getUri(String endpoint) {
    return Uri.parse('$baseUrl$endpoint');
  }

  /// Makes a GET request to the specified endpoint
  /// 
  /// Automatically includes Authorization header if token exists.
  /// 
  /// [endpoint] - API endpoint (e.g., '/users/profile')
  /// [requiresAuth] - Whether this endpoint requires authentication (default: true)
  /// 
  /// Returns HTTP response
  Future<http.Response> get(
    String endpoint, {
    bool requiresAuth = true,
  }) async {
    try {
      final uri = Uri.parse('$baseUrl$endpoint');
      final headers = await _buildHeaders(requiresAuth: requiresAuth);
      
      // Ensure Accept header is set to request JSON
      headers['Accept'] = 'application/json';

      final response = await http.get(uri, headers: headers);
      
      // Check for authentication errors
      if (isAuthenticationError(response)) {
        // Clear token if authentication failed
        await _authStorage.clearToken();
      }
      
      return response;
    } catch (e) {
      throw Exception('GET request failed: $e');
    }
  }

  /// Makes a POST request to the specified endpoint
  /// 
  /// Automatically includes Authorization header if token exists.
  /// 
  /// [endpoint] - API endpoint (e.g., '/auth/register')
  /// [body] - Request body as Map (will be converted to JSON)
  /// [requiresAuth] - Whether this endpoint requires authentication (default: false for login/register)
  /// 
  /// Returns: HTTP response
  Future<http.Response> post(
    String endpoint, {
    Map<String, dynamic>? body,
    bool requiresAuth = false,
  }) async {
    try {
      final uri = Uri.parse('$baseUrl$endpoint');
      final headers = await _buildHeaders(requiresAuth: requiresAuth);
      
      // Add Content-Type header for POST requests
      headers['Content-Type'] = 'application/json; charset=utf-8';
      headers['Accept'] = 'application/json';

      final response = await http.post(
        uri,
        headers: headers,
        body: body != null ? jsonEncode(body) : null,
      );
      
      // Check for authentication errors (only for authenticated endpoints)
      if (requiresAuth && isAuthenticationError(response)) {
        // Clear token if authentication failed
        await _authStorage.clearToken();
      }
      
      return response;
    } catch (e) {
      throw Exception('POST request failed: $e');
    }
  }

  /// Makes a PUT request to the specified endpoint
  /// 
  /// Automatically includes Authorization header if token exists.
  Future<http.Response> put(
    String endpoint, {
    Map<String, dynamic>? body,
    bool requiresAuth = true,
  }) async {
    try {
      final uri = Uri.parse('$baseUrl$endpoint');
      final headers = await _buildHeaders(requiresAuth: requiresAuth);
      headers['Content-Type'] = 'application/json; charset=utf-8';
      headers['Accept'] = 'application/json';

      final response = await http.put(
        uri,
        headers: headers,
        body: body != null ? jsonEncode(body) : null,
      );
      
      // Check for authentication errors
      if (isAuthenticationError(response)) {
        // Clear token if authentication failed
        await _authStorage.clearToken();
      }
      
      return response;
    } catch (e) {
      throw Exception('PUT request failed: $e');
    }
  }

  /// Makes a PATCH request to the specified endpoint
  /// 
  /// Automatically includes Authorization header if token exists.
  Future<http.Response> patch(
    String endpoint, {
    Map<String, dynamic>? body,
    bool requiresAuth = true,
  }) async {
    try {
      final uri = Uri.parse('$baseUrl$endpoint');
      final headers = await _buildHeaders(requiresAuth: requiresAuth);
      headers['Content-Type'] = 'application/json; charset=utf-8';
      headers['Accept'] = 'application/json';

      final response = await http.patch(
        uri,
        headers: headers,
        body: body != null ? jsonEncode(body) : null,
      );
      
      // Check for authentication errors
      if (isAuthenticationError(response)) {
        // Clear token if authentication failed
        await _authStorage.clearToken();
      }
      
      return response;
    } catch (e) {
      throw Exception('PATCH request failed: $e');
    }
  }

  /// Makes a DELETE request to the specified endpoint
  /// 
  /// Automatically includes Authorization header if token exists.
  Future<http.Response> delete(
    String endpoint, {
    bool requiresAuth = true,
  }) async {
    try {
      final uri = Uri.parse('$baseUrl$endpoint');
      final headers = await _buildHeaders(requiresAuth: requiresAuth);
      headers['Accept'] = 'application/json';

      final response = await http.delete(uri, headers: headers);
      
      // Check for authentication errors
      if (isAuthenticationError(response)) {
        // Clear token if authentication failed
        await _authStorage.clearToken();
      }
      
      return response;
    } catch (e) {
      throw Exception('DELETE request failed: $e');
    }
  }

  /// Builds headers for HTTP requests
  /// 
  /// Automatically adds Authorization: Bearer token header if:
  /// 1. requiresAuth is true
  /// 2. Token exists in AuthStorage
  /// 
  /// This ensures all protected API calls include the authentication token.
  Future<Map<String, String>> _buildHeaders({required bool requiresAuth}) async {
    final headers = <String, String>{};

    if (requiresAuth) {
      // Retrieve token from storage
      final token = await _authStorage.getToken();
      
      // Add Authorization header if token exists
      if (token != null && token.isNotEmpty) {
        headers['Authorization'] = 'Bearer $token';
      }
    }

    return headers;
  }

  /// Checks if response body is HTML (error page) instead of JSON
  /// 
  /// Returns true if response appears to be HTML
  bool _isHtmlResponse(String body) {
    if (body.isEmpty) return false;
    final trimmed = body.trim();
    return trimmed.startsWith('<!DOCTYPE') || 
           trimmed.startsWith('<!doctype') ||
           trimmed.startsWith('<html') ||
           trimmed.startsWith('<HTML');
  }

  /// Handles API response and extracts error messages
  /// 
  /// Parses the response body and extracts error messages from API.
  /// Handles HTML error pages (401/403) and JSON responses.
  /// Returns a user-friendly error message.
  String extractErrorMessage(http.Response response) {
    try {
      // Check if response is HTML (error page)
      if (_isHtmlResponse(response.body)) {
        // HTML error page usually means authentication failed
        if (response.statusCode == 401 || response.statusCode == 403) {
          return 'Please login again to continue';
        }
        return 'Server error. Please try again later.';
      }

      // Try to parse as JSON
      final data = jsonDecode(response.body);
      
      // Try different common error message fields
      if (data is Map<String, dynamic>) {
        return data['message'] ?? 
               data['error'] ?? 
               data['errors']?.toString() ?? 
               'An error occurred';
      }
      
      return 'An error occurred';
    } catch (e) {
      // If JSON parsing fails and it's not HTML, return generic error
      if (_isHtmlResponse(response.body)) {
        if (response.statusCode == 401 || response.statusCode == 403) {
          return 'Please login again to continue';
        }
        return 'Server error. Please try again later.';
      }
      return 'An error occurred';
    }
  }

  /// Validates response and checks for authentication errors
  /// 
  /// Returns true if response indicates authentication failure
  bool isAuthenticationError(http.Response response) {
    // Check status code
    // 401: Unauthorized (token expired or invalid) -> Clear token
    // 403: Forbidden (user doesn't have permission for this specific resource) -> Do NOT clear token
    if (response.statusCode == 401) {
      return true;
    }
    
    // We no longer return true for arbitrary HTML responses, 
    // as they could be 500/404 errors that shouldn't log the user out.
    // The statusCode check above is the definitive source for auth errors.
    
    return false;
  }
}

