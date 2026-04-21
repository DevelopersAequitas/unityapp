import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:unity/services/api_service.dart';
import 'package:unity/models/member_model.dart';

class ConnectionService {
  final ApiService _apiService = ApiService();

  /// Get all members
  Future<List<MemberListItem>> getAllMembers({
    int page = 1,
    int limit = 20,
  }) async {
    try {
      final response = await _apiService.get(
        '/members?page=$page&per_page=$limit',
        requiresAuth: true,
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        if (page == 1) {
          final prefs = await SharedPreferences.getInstance();
          await prefs.setString('cached_all_members', response.body);
        }

        final data = jsonDecode(response.body);
        List<dynamic> items = _extractItems(data);

        print('Extracted ${items.length} items from response');

        if (items.isEmpty) {
          print(
            'Warning: No items found in API response. Response structure: $data',
          );
        }

        final members = items.map((item) {
          if (item is Map<String, dynamic>) {
            try {
              return MemberListItem.fromJson(item);
            } catch (e) {
              print('Error parsing member item: $e. Item: $item');
              // Try to create a basic MemberListItem with available data
              return MemberListItem(
                id: item['id']?.toString() ?? '',
                displayName:
                    item['display_name']?.toString() ??
                    '${item['first_name'] ?? ''} ${item['last_name'] ?? ''}'
                        .trim() ??
                    'Unknown User',
                companyName: item['company_name']?.toString(),
                city: item['city'] is Map
                    ? item['city']['name']?.toString()
                    : item['city']?.toString(),
                profilePhotoUrl: item['profile_photo_url']?.toString(),
              );
            }
          }
          print('Warning: Item is not a Map, type: ${item.runtimeType}');
          throw Exception('Invalid item format: item is not a Map');
        }).toList();

        print('Successfully parsed ${members.length} members');
        return members;
      } else {
        final errorMsg = _apiService.extractErrorMessage(response);
        print('API error: ${response.statusCode} - $errorMsg');
        throw Exception(
          'Failed to load members: ${response.statusCode} - $errorMsg',
        );
      }
    } catch (e) {
      if (page == 1) {
        try {
          final prefs = await SharedPreferences.getInstance();
          final cached = prefs.getString('cached_all_members');
          if (cached != null) {
            final data = jsonDecode(cached);
            List<dynamic> items = _extractItems(data);
            return items.map((item) {
              if (item is Map<String, dynamic>) {
                try {
                  return MemberListItem.fromJson(item);
                } catch (_) {
                  return MemberListItem(
                    id: item['id']?.toString() ?? '',
                    displayName:
                        item['display_name']?.toString() ??
                        '${item['first_name'] ?? ''} ${item['last_name'] ?? ''}'
                            .trim() ??
                        'Unknown User',
                  );
                }
              }
              throw Exception('Invalid item format: item is not a Map');
            }).toList();
          }
        } catch (_) {}
      }
      print('Exception in getAllMembers: $e');
      throw Exception('Error loading members: $e');
    }
  }

  /// Get single member details
  Future<MemberDetail> getMemberDetail(String memberId) async {
    try {
      final response = await _apiService.get(
        '/members/$memberId',
        requiresAuth: true,
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = jsonDecode(response.body);
        if (data is Map<String, dynamic> && data.containsKey('data')) {
          return MemberDetail.fromJson(data['data'] as Map<String, dynamic>);
        }
        throw Exception('Invalid response format');
      } else {
        throw Exception('Failed to load member: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Error loading member: $e');
    }
  }

  /// Send connection request
  Future<ConnectionResponse> sendConnectionRequest(String memberId) async {
    try {
      final response = await _apiService.post(
        '/members/$memberId/connections',
        requiresAuth: true,
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = jsonDecode(response.body);
        if (data is Map<String, dynamic> && data.containsKey('data')) {
          return ConnectionResponse.fromJson(
            data['data'] as Map<String, dynamic>,
          );
        }
        throw Exception('Invalid response format');
      } else {
        final errorMsg = _apiService.extractErrorMessage(response);
        throw Exception(errorMsg);
      }
    } catch (e) {
      throw Exception('Error sending connection request: $e');
    }
  }

  /// Get connection requests (requests received by current user)
  Future<List<ConnectionRequest>> getConnectionRequests() async {
    try {
      final response = await _apiService.get(
        '/me/connection-requests',
        requiresAuth: true,
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = jsonDecode(response.body);
        List<dynamic> items = [];

        // Handle different response structures
        if (data is Map<String, dynamic>) {
          if (data.containsKey('data')) {
            if (data['data'] is List) {
              // Direct list in data field: { "data": [...] }
              items = data['data'] as List<dynamic>;
            } else if (data['data'] is Map &&
                data['data'].containsKey('items')) {
              // Nested items: { "data": { "items": [...] } }
              items = data['data']['items'] as List<dynamic>;
            } else if (data['data'] is Map &&
                data['data'].containsKey('data')) {
              // Double nested: { "data": { "data": [...] } }
              final nestedData = data['data']['data'];
              if (nestedData is List) {
                items = nestedData;
              }
            }
          } else if (data.containsKey('items')) {
            items = data['items'] as List<dynamic>;
          }
        } else if (data is List) {
          // Direct list response
          items = data;
        }

        print('Found ${items.length} connection requests');

        return items.map((item) {
          if (item is Map<String, dynamic>) {
            return ConnectionRequest.fromJson(item);
          }
          throw Exception('Invalid item format: ${item.runtimeType}');
        }).toList();
      } else {
        final errorMsg = _apiService.extractErrorMessage(response);
        throw Exception('Failed to load connection requests: $errorMsg');
      }
    } catch (e) {
      print('Error loading connection requests: $e');
      throw Exception('Error loading connection requests: $e');
    }
  }

  /// Accept connection request
  Future<ConnectionResponse> acceptConnectionRequest(String requesterId) async {
    try {
      final response = await _apiService.post(
        '/members/$requesterId/connections/accept',
        requiresAuth: true,
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = jsonDecode(response.body);
        if (data is Map<String, dynamic> && data.containsKey('data')) {
          return ConnectionResponse.fromJson(
            data['data'] as Map<String, dynamic>,
          );
        }
        throw Exception('Invalid response format');
      } else {
        final errorMsg = _apiService.extractErrorMessage(response);
        throw Exception(errorMsg);
      }
    } catch (e) {
      throw Exception('Error accepting connection request: $e');
    }
  }

  /// Delete/Remove connection
  Future<void> deleteConnection(String memberId) async {
    try {
      final response = await _apiService.delete(
        '/members/$memberId/connections',
        requiresAuth: true,
      );

      if (response.statusCode != 200 &&
          response.statusCode != 201 &&
          response.statusCode != 204) {
        final errorMsg = _apiService.extractErrorMessage(response);
        throw Exception(errorMsg);
      }
    } catch (e) {
      throw Exception('Error deleting connection: $e');
    }
  }

  /// Cancel connection request using request ID
  Future<void> cancelConnectionRequest(String requestId) async {
    try {
      final response = await _apiService.delete(
        '/connections/sent/$requestId',
        requiresAuth: true,
      );

      if (response.statusCode != 200 &&
          response.statusCode != 201 &&
          response.statusCode != 204) {
        final errorMsg = _apiService.extractErrorMessage(response);
        throw Exception(errorMsg);
      }
    } catch (e) {
      throw Exception('Error cancelling connection request: $e');
    }
  }

  /// Cancel connection request using member ID (legacy method)
  Future<void> cancelConnectionRequestByMemberId(String memberId) async {
    try {
      final response = await _apiService.delete(
        '/members/$memberId/connections',
        requiresAuth: true,
      );

      if (response.statusCode != 200 &&
          response.statusCode != 201 &&
          response.statusCode != 204) {
        final errorMsg = _apiService.extractErrorMessage(response);
        throw Exception(errorMsg);
      }
    } catch (e) {
      throw Exception('Error cancelling connection request: $e');
    }
  }

  /// Get my connections (list of connected members)
  Future<List<MemberListItem>> getMyConnections({
    int page = 1,
    int limit = 20,
  }) async {
    try {
      final response = await _apiService.get(
        '/connections?page=$page&per_page=$limit',
        requiresAuth: true,
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        if (page == 1) {
          final prefs = await SharedPreferences.getInstance();
          await prefs.setString('cached_my_connections', response.body);
        }

        final data = jsonDecode(response.body);
        List<dynamic> items = [];

        // Handle the new API structure: { "data": { "items": [...] } }
        if (data is Map<String, dynamic>) {
          if (data.containsKey('data')) {
            if (data['data'] is Map && data['data'].containsKey('items')) {
              items = data['data']['items'] as List<dynamic>;
            } else if (data['data'] is List) {
              items = data['data'] as List<dynamic>;
            }
          } else if (data.containsKey('items')) {
            items = data['items'] as List<dynamic>;
          }
        } else if (data is List) {
          items = data;
        }

        print('Found ${items.length} connections in API response');

        // Debug: Print response structure if items are empty
        if (items.isEmpty) {
          print('Warning: No items extracted from connections response.');
          print('Response status: ${response.statusCode}');
          print('Response body: ${response.body}');
          print('Parsed data structure: $data');
          print(
            'Data keys: ${data is Map ? (data).keys.toList() : 'Not a Map'}',
          );
        } else {
          print(
            'Successfully extracted ${items.length} items from connections response',
          );
        }

        return items.map((item) {
          if (item is Map<String, dynamic>) {
            try {
              // New API structure: item has 'user' object
              final userData = item['user'];

              if (userData == null || userData is! Map<String, dynamic>) {
                print('Warning: No user data in connection item');
                print('Item data: $item');
                throw Exception('Invalid user data format');
              }

              final id = userData['id']?.toString() ?? '';
              String displayName =
                  userData['display_name']?.toString() ??
                  '${userData['first_name'] ?? ''} ${userData['last_name'] ?? ''}'
                      .trim();
              if (displayName.isEmpty) {
                displayName = 'Unknown User';
              }

              final profilePhotoUrl = userData['profile_photo_url']?.toString();
              final companyName = userData['company_name']?.toString();

              // Handle city - can be string or object
              String? city;
              if (userData['city'] != null) {
                if (userData['city'] is String) {
                  city = userData['city'] as String;
                } else if (userData['city'] is Map &&
                    userData['city']['name'] != null) {
                  city = userData['city']['name'].toString();
                }
              }

              print(
                'Parsed connection: $displayName ($id) - Company: $companyName',
              );

              return MemberListItem(
                id: id,
                displayName: displayName,
                companyName: companyName,
                city: city,
                profilePhotoUrl: profilePhotoUrl,
              );
            } catch (e) {
              print('Error parsing connection item: $e');
              print('Item data: $item');
              rethrow;
            }
          }
          print('Warning: Item is not a Map, type: ${item.runtimeType}');
          throw Exception('Invalid item format: item is not a Map');
        }).toList();
      } else {
        print('Error: API returned status ${response.statusCode}');
        print('Response body: ${response.body}');
        final errorMsg = _apiService.extractErrorMessage(response);
        throw Exception(
          'Failed to load connections: ${response.statusCode} - $errorMsg',
        );
      }
    } catch (e) {
      print('Error in getMyConnections: $e');
      if (e is Exception) {
        rethrow;
      }
      throw Exception('Error loading connections: $e');
    }
  }
}

List<dynamic> _extractItems(dynamic data) {
  print('_extractItems called with data type: ${data.runtimeType}');

  if (data is Map<String, dynamic>) {
    print('Data keys: ${data.keys.toList()}');

    // Try data.data.items (nested structure)
    if (data.containsKey('data') && data['data'] is Map) {
      final dataMap = data['data'] as Map<String, dynamic>;
      print('Found nested data map, keys: ${dataMap.keys.toList()}');

      if (dataMap.containsKey('items') && dataMap['items'] is List) {
        final items = dataMap['items'] as List<dynamic>;
        print('Found items in data.data.items: ${items.length} items');
        return items;
      }
      if (dataMap.containsKey('data') && dataMap['data'] is List) {
        final items = dataMap['data'] as List<dynamic>;
        print('Found items in data.data.data: ${items.length} items');
        return items;
      }
    }
    // Try data.items
    if (data.containsKey('items') && data['items'] is List) {
      final items = data['items'] as List<dynamic>;
      print('Found items in data.items: ${items.length} items');
      return items;
    }
    // Try data.data (direct list)
    if (data.containsKey('data') && data['data'] is List) {
      final items = data['data'] as List<dynamic>;
      print('Found items in data.data: ${items.length} items');
      return items;
    }
    // Try data.members (alternative field name)
    if (data.containsKey('members') && data['members'] is List) {
      final items = data['members'] as List<dynamic>;
      print('Found items in data.members: ${items.length} items');
      return items;
    }
    // Try data.connections (alternative field name)
    if (data.containsKey('connections') && data['connections'] is List) {
      final items = data['connections'] as List<dynamic>;
      print('Found items in data.connections: ${items.length} items');
      return items;
    }

    print('Warning: Could not find items list in response structure');
  } else if (data is List) {
    // If the response is directly a list
    print('Data is directly a list: ${data.length} items');
    return data;
  }

  print('Returning empty list - no items found');
  return [];
}

// Models for connection API responses
// MemberListItem is imported from member_model.dart

class ConnectionResponse {
  final String? id;
  final bool isApproved;
  final DateTime? approvedAt;
  final DateTime? createdAt;
  final ConnectionUser? requester;
  final ConnectionUser? addressee;

  ConnectionResponse({
    this.id,
    required this.isApproved,
    this.approvedAt,
    this.createdAt,
    this.requester,
    this.addressee,
  });

  factory ConnectionResponse.fromJson(Map<String, dynamic> json) {
    return ConnectionResponse(
      id: json['id']?.toString(),
      isApproved: json['is_approved'] as bool? ?? false,
      approvedAt: json['approved_at'] != null
          ? DateTime.tryParse(json['approved_at'].toString())
          : null,
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString())
          : null,
      requester: json['requester'] != null
          ? ConnectionUser.fromJson(json['requester'] as Map<String, dynamic>)
          : null,
      addressee: json['addressee'] != null
          ? ConnectionUser.fromJson(json['addressee'] as Map<String, dynamic>)
          : null,
    );
  }
}

class ConnectionUser {
  final String id;
  final String displayName;
  final String firstName;
  final String lastName;
  final String? profilePhotoUrl;

  ConnectionUser({
    required this.id,
    required this.displayName,
    required this.firstName,
    required this.lastName,
    this.profilePhotoUrl,
  });

  factory ConnectionUser.fromJson(Map<String, dynamic> json) {
    return ConnectionUser(
      id: json['id']?.toString() ?? '',
      displayName: json['display_name']?.toString() ?? '',
      firstName: json['first_name']?.toString() ?? '',
      lastName: json['last_name']?.toString() ?? '',
      profilePhotoUrl: json['profile_photo_url']?.toString(),
    );
  }
}

class ConnectionRequest {
  final String id;
  final bool isApproved;
  final DateTime? approvedAt;
  final DateTime createdAt;
  final ConnectionUser requester;
  final ConnectionUser addressee;

  ConnectionRequest({
    required this.id,
    required this.isApproved,
    this.approvedAt,
    required this.createdAt,
    required this.requester,
    required this.addressee,
  });

  factory ConnectionRequest.fromJson(Map<String, dynamic> json) {
    return ConnectionRequest(
      id: json['id']?.toString() ?? '',
      isApproved: json['is_approved'] as bool? ?? false,
      approvedAt: json['approved_at'] != null
          ? DateTime.tryParse(json['approved_at'].toString())
          : null,
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'].toString())
          : DateTime.now(),
      requester: json['requester'] != null
          ? ConnectionUser.fromJson(json['requester'] as Map<String, dynamic>)
          : throw Exception('Requester is required'),
      addressee: json['addressee'] != null
          ? ConnectionUser.fromJson(json['addressee'] as Map<String, dynamic>)
          : throw Exception('Addressee is required'),
    );
  }
}
