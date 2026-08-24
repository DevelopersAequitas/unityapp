import 'dart:convert';
import 'dart:async';
import 'package:http/http.dart' as http;
import 'package:unity/core/constants/api_endpoints.dart';
import 'package:unity/core/constants/app_environment.dart';
import 'package:unity/services/auth_storage.dart';
import 'package:unity/widgets/app_block_dialog.dart';
import 'package:flutter/foundation.dart';

/// ApiService - Centralized API service with automatic token injection
/// 
/// This service handles all HTTP requests to the backend API.
/// It automatically includes the Bearer token in the Authorization header
/// for all protected API calls.
/// 
/// Token Usage Flow:
/// 1. ApiService retrieves token from AuthStorage before each request
/// 2. Token is added to headers as: Authorization: Bearer
/// 3. If token is missing, request proceeds without auth header
/// 4. On 401 Unauthorized, token should be cleared and user redirected to login
class ApiService {
  // Base URL for the API
  static String get baseUrl => ApiEndpoints.baseUrl;
  
  final AuthStorage _authStorage = AuthStorage();

  Future<String?> getToken() async {
    return await _authStorage.getToken();
  }

  /// Helper to get Uri for an endpoint
  Uri getUri(String endpoint) {
    return endpoint.startsWith('http')
        ? Uri.parse(endpoint)
        : Uri.parse('$baseUrl$endpoint');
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
    bool suppressDialog = false,
  }) async {
    try {
      final uri = endpoint.startsWith('http')
          ? Uri.parse(endpoint)
          : Uri.parse('$baseUrl$endpoint');
      final headers = await _buildHeaders(requiresAuth: requiresAuth);
      
      // Ensure Accept header is set to request JSON
      headers['Accept'] = 'application/json';

      final response = await http
          .get(uri, headers: headers)
          .timeout(const Duration(seconds: 15));
      
      // Check for authentication errors
      if (isAuthenticationError(response, endpoint: endpoint)) {
        await _handleAuthError(response, suppressDialog: suppressDialog);
      }
      
      return response;
    } catch (e) {
      throw _handleException(e);
    }
  }

  Future<void> _handleAuthError(http.Response response, {bool suppressDialog = false}) async {
    final token = await _authStorage.getToken();
    await _authStorage.clearToken();
    if (token != null && token.isNotEmpty && !suppressDialog) {
      AppBlockDialog.showSessionExpiredDialogIfNeeded();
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
      final uri = endpoint.startsWith('http')
          ? Uri.parse(endpoint)
          : Uri.parse('$baseUrl$endpoint');
      final headers = await _buildHeaders(requiresAuth: requiresAuth);
      
      // Add Content-Type header for POST requests
      headers['Content-Type'] = 'application/json; charset=utf-8';
      headers['Accept'] = 'application/json';

      final response = await http.post(
        uri,
        headers: headers,
        body: body != null ? jsonEncode(body) : null,
      ).timeout(const Duration(seconds: 15));
      
      // Check for authentication errors (only for authenticated endpoints)
      if (requiresAuth && isAuthenticationError(response, endpoint: endpoint)) {
        await _handleAuthError(response);
      }
      
      return response;
    } catch (e) {
      throw _handleException(e);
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
      final uri = endpoint.startsWith('http')
          ? Uri.parse(endpoint)
          : Uri.parse('$baseUrl$endpoint');
      final headers = await _buildHeaders(requiresAuth: requiresAuth);
      headers['Content-Type'] = 'application/json; charset=utf-8';
      headers['Accept'] = 'application/json';

      final response = await http.put(
        uri,
        headers: headers,
        body: body != null ? jsonEncode(body) : null,
      ).timeout(const Duration(seconds: 15));
      
      // Check for authentication errors
      if (isAuthenticationError(response, endpoint: endpoint)) {
        await _handleAuthError(response);
      }
      
      return response;
    } catch (e) {
      throw _handleException(e);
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
      final uri = endpoint.startsWith('http')
          ? Uri.parse(endpoint)
          : Uri.parse('$baseUrl$endpoint');
      final headers = await _buildHeaders(requiresAuth: requiresAuth);
      headers['Content-Type'] = 'application/json; charset=utf-8';
      headers['Accept'] = 'application/json';

      final response = await http.patch(
        uri,
        headers: headers,
        body: body != null ? jsonEncode(body) : null,
      ).timeout(const Duration(seconds: 15));
      
      // Check for authentication errors
      if (isAuthenticationError(response, endpoint: endpoint)) {
        await _handleAuthError(response);
      }
      
      return response;
    } catch (e) {
      throw _handleException(e);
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
      final uri = endpoint.startsWith('http')
          ? Uri.parse(endpoint)
          : Uri.parse('$baseUrl$endpoint');
      final headers = await _buildHeaders(requiresAuth: requiresAuth);
      headers['Accept'] = 'application/json';

      final response = await http
          .delete(uri, headers: headers)
          .timeout(const Duration(seconds: 15));
      
      // Check for authentication errors
      if (isAuthenticationError(response, endpoint: endpoint)) {
        await _handleAuthError(response);
      }
      
      return response;
    } catch (e) {
      throw _handleException(e);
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
    final productName = AppEnvironment.product.name;
    headers['X-Product'] = productName;
    headers['X-App-Flavor'] = productName;
    if (AppEnvironment.product == Product.fampreneur) {
      headers['X-App-ID'] = 'fampreneur_mobile';
    } else if (AppEnvironment.product == Product.greenpreneur) {
      headers['X-App-ID'] = 'greenpreneur_mobile';
    } else {
      headers['X-App-ID'] = 'peers_mobile';
    }

    // Always attach Authorization header if token exists in AuthStorage
    final token = await _authStorage.getToken();
    if (token != null && token.isNotEmpty) {
      headers['Authorization'] = 'Bearer $token';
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
      if (response.statusCode == 401) {
        return 'Please login again to continue';
      }

      // Check if response is HTML (error page)
      final isHtml = _isHtmlResponse(response.body);

      // Try to parse JSON first (handles 403, 422, etc. with custom messages)
      if (!isHtml) {
        try {
          final data = jsonDecode(response.body);
          if (data is Map<String, dynamic>) {
            final rawMsg = data['message'] ?? 
                           data['error'] ?? 
                           data['errors']?.toString();
            if (rawMsg != null) {
              if (AppEnvironment.flavor == Flavor.dev) {
                return rawMsg.toString();
              }
              return _cleanTechnicalErrorMessage(rawMsg.toString());
            }
          }
        } catch (_) {}
      }

      if (AppEnvironment.flavor == Flavor.dev) {
        return 'Status ${response.statusCode}: ${response.body}';
      }

      if (response.statusCode == 403) {
        return 'Access denied. You do not have permission to perform this action.';
      }
      if (response.statusCode == 404) {
        return 'Service temporarily unavailable. Please try again later.';
      }
      if (response.statusCode >= 500) {
        return 'Server error. Please try again later.';
      }
      if (isHtml) {
        return 'Server error. Please try again later.';
      }
      
      return 'An error occurred. Please try again.';
    } catch (e) {
      if (AppEnvironment.flavor == Flavor.dev) {
        return 'Parse error: ${e.toString()}';
      }
      return 'An error occurred. Please try again.';
    }
  }

  String _cleanTechnicalErrorMessage(String message) {
    final lower = message.toLowerCase();
    
    if (lower.contains('could not be found') || 
        lower.contains('not found') || 
        lower.contains('no route') ||
        lower.contains('route api/v1/')) {
      // If the error message is related to user accounts, phone numbers, or emails,
      // return the actual message so the user knows the login/registration state.
      if (lower.contains('account') || 
          lower.contains('user') || 
          lower.contains('phone') || 
          lower.contains('email') || 
          lower.contains('number') || 
          lower.contains('profile') ||
          lower.contains('member') ||
          lower.contains('record')) {
        // Fall through to other checks or return the original message
      } else {
        return 'Service temporarily unavailable. Please try again later.';
      }
    }
    if (lower.contains('unauthorized') || lower.contains('unauthenticated')) {
      return 'Please login again to continue';
    }
    if (lower.contains('database') || 
        lower.contains('sql') || 
        lower.contains('server error') ||
        lower.contains('transaction') ||
        lower.contains('pgsql') ||
        lower.contains('mysql') ||
        lower.contains('sqlite') ||
        lower.contains('syntax error') ||
        lower.contains('exception') ||
        lower.contains('stacktrace') ||
        lower.contains('fatal') ||
        lower.contains('laravel') ||
        lower.contains('symfony') ||
        lower.contains('php') ||
        lower.contains('call to a member') ||
        lower.contains('undefined offset') ||
        lower.contains('null pointer') ||
        lower.contains('internal server error')) {
      return 'Something went wrong. Please try again later.';
    }
    
    // Strip standard prefixes
    String msg = message;
    if (msg.startsWith('Exception: ')) {
      msg = msg.substring('Exception: '.length);
    }
    if (msg.startsWith('Exception:')) {
      msg = msg.substring('Exception:'.length);
    }
    return msg;
  }

  Exception _handleException(dynamic e) {
    final errStr = e.toString().toLowerCase();
    if (errStr.contains('timeout') || errStr.contains('timed out')) {
      return Exception('Request timed out. Server is taking too long to respond. Please try again.');
    }
    if (errStr.contains('failed host lookup') ||
        errStr.contains('no address associated with hostname') ||
        errStr.contains('network is unreachable')) {
      return Exception('You are offline. Connect to network.');
    }
    if (AppEnvironment.flavor == Flavor.dev) {
      return Exception(e.toString());
    }
    return Exception('Request failed. Please try again later.');
  }

  /// Validates response and checks for authentication errors
  /// 
  /// Returns true if response indicates authentication failure
  bool isAuthenticationError(http.Response response, {String? endpoint}) {
    // Check status code
    // 401: Unauthorized (token expired or invalid) -> Clear token
    if (response.statusCode == 401) {
      return true;
    }
    
    // If the backend returns 404 for the /profile endpoint, 
    // the user's account has likely been deleted or is fully invalid.
    if (response.statusCode == 404 && endpoint != null && endpoint.endsWith('/profile')) {
      return true;
    }
    
    return false;
  }

  /// Triggers the Zoho webhook to sync membership status after a payment is made.
  Future<void> triggerZohoWebhook() async {
    try {
      final email = await _authStorage.getUserEmail() ?? '';
      final phone = await _authStorage.getUserPhone() ?? '';
      final userId = await _authStorage.getUserId() ?? '';
      
      final webhookUrl = '$baseUrl/billing/zoho/webhook?secret=5cf6c4939bc233c4117c9c585e1c890c11c9a8e1b3';
      
      final body = {
        'email': email,
        'phone': phone,
        'user_id': userId,
        'is_manual_trigger': true,
        'event_type': 'payment_success',
        'payload': {
          'subscription': {
            'customer': {
              'email': email,
              'phone': phone,
            },
          },
          'payment': {
            'customer': {
              'email': email,
              'phone': phone,
            },
          },
        },
      };

      debugPrint('Triggering Zoho webhook: $webhookUrl with body: $body');
      
      // Send a POST request to trigger the webhook
      final response = await post(
        webhookUrl,
        body: body,
        requiresAuth: false,
      );

      debugPrint('Zoho webhook response: status=${response.statusCode}, body=${response.body}');
    } catch (e) {
      debugPrint('Error triggering Zoho webhook: $e');
    }
  }
}

