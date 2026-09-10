import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:dio/dio.dart' as dio_pkg;
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart' as http_parser;
import 'package:unity/features/profile/domain/entities/profile_entity.dart';
import 'package:unity/services/api_service.dart';
import 'package:unity/core/constants/api_endpoints.dart';
import 'package:unity/services/auth_storage.dart';
import 'package:unity/features/profile/data/models/profile_view_model.dart';
import 'package:unity/widgets/upload_progress_overlay.dart';

/// ProfileService - Handles profile-related API calls
///
/// This service provides methods for:
/// - Completing/updating user profile
/// - Uploading profile picture
/// - Uploading cover photo
class ProfileService {
  final ApiService _apiService = ApiService();
  final AuthStorage _authStorage = AuthStorage();
  static String get baseUrl => ApiEndpoints.baseUrl;

  /// Global notifier tracking the active upload progress across the app.
  static final UploadProgressNotifier currentUploadProgress = UploadProgressNotifier();

  /// Downloads an image from a URL and saves it to a temporary file
  Future<File?> downloadImageFromUrl(String url) async {
    try {
      final response = await http.get(Uri.parse(url));
      if (response.statusCode == 200) {
        final bytes = response.bodyBytes;
        final tempDir = Directory.systemTemp;
        final fileName = url.split('/').last;
        final file = File('${tempDir.path}/cover_$fileName');
        await file.writeAsBytes(bytes);
        return file;
      }
      return null;
    } catch (e) {
      debugPrint('Error downloading image: $e');
      return null;
    }
  }

  /// Fetches user profile data
  ///
  /// API Endpoint: GET http://peersunity.com/api/v1/profile
  ///
  /// Makes a GET request to /profile endpoint to retrieve current user's profile.
  /// Uses the current user's token automatically (via ApiService).
  /// Token is retrieved from AuthStorage and included in Authorization header.
  ///
  /// Returns: Map with 'success' boolean, 'data' containing profile info, and 'message' string
  /// Expected data fields: display_name, designation, company_name, short_bio
  Future<Map<String, dynamic>> getProfile() async {
    try {
      final token = await _authStorage.getToken();
      if (token == null || token.isEmpty) {
        return {
          'success': false,
          'message': 'User not authenticated. Please login again.',
        };
      }

      final profileResponse = await _apiService.get(
        '/profile',
        requiresAuth: true,
      );

      if (profileResponse.statusCode == 200 ||
          profileResponse.statusCode == 201) {
        // debugPrint('DEBUG [/profile] RAW RESPONSE: ${profileResponse.body}');
        final profilePayload = jsonDecode(profileResponse.body);
        Map<String, dynamic> profileData = {};
        if (profilePayload is Map<String, dynamic>) {
          if (profilePayload.containsKey('data') &&
              profilePayload['data'] is Map<String, dynamic>) {
            profileData =
                Map<String, dynamic>.from(profilePayload['data'] as Map);
          } else {
            profileData = Map<String, dynamic>.from(profilePayload);
          }
        }

        // Fetch peer certificate status safely
        try {
          final certResponse = await _apiService.get(
            ApiEndpoints.myGlobalPeerCertificate,
            requiresAuth: true,
          );
          if (certResponse.statusCode == 200 ||
              certResponse.statusCode == 201) {
            final certPayload = jsonDecode(certResponse.body);
            if (certPayload is Map<String, dynamic>) {
              profileData['is_verified_peer'] =
                  certPayload['is_verified_peer'] == true;
            }
          }
        } catch (_) {}

        return {
          'success': true,
          'data': profileData,
          'message': 'Profile fetched successfully',
        };
      } else {
        return {
          'success': false,
          'message': _apiService.extractErrorMessage(profileResponse),
        };
      }
    } catch (e) {
      return {
        'success': false,
        'message': 'Failed to fetch profile: ${e.toString()}',
      };
    }
  }

  /// Updates/Completes user profile
  ///
  /// API Endpoint: PUT http://peersunity.com/api/v1/profile
  ///
  /// Makes a PUT request to /profile endpoint with all profile data.
  /// Uses the current user's token automatically (via ApiService).
  /// Token is retrieved from AuthStorage and included in Authorization header.
  ///
  /// [profilePhotoId] - ID of the profile photo (from /files/upload)
  /// [coverPhotoId] - ID of the cover photo (from /files/upload)
  /// [city] - City name as string (optional)
  ///
  /// Returns: Map with 'success' boolean and 'message' string
  Future<Map<String, dynamic>> updateProfile({
    ProfileEntity? profile,
    Map<String, dynamic>? data,
  }) async {
    try {
      final token = await _authStorage.getToken();
      if (token == null || token.isEmpty) {
        return {
          'success': false,
          'message': 'User not authenticated. Please login again.',
        };
      }

      final Map<String, dynamic> body =
          profile?.toUpdatePayload() ?? data ?? <String, dynamic>{};

      final response = await _apiService.put(
        '/profile',
        body: body,
        requiresAuth: true,
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        final responseData = jsonDecode(response.body);
        return {
          'success': true,
          'data': responseData,
          'message': 'Profile updated successfully',
        };
      } else {
        return {
          'success': false,
          'message': _apiService.extractErrorMessage(response),
        };
      }
    } catch (e) {
      return {
        'success': false,
        'message': 'Failed to update profile: ${e.toString()}',
      };
    }
  }

  /// Uploads file (image or video) to the files/upload endpoint
  ///
  /// Makes a multipart/form-data request to upload file.
  /// Token is automatically included.
  ///
  /// Returns: Map with 'success' boolean, 'message' string, and 'file_id' if successful
  Future<Map<String, dynamic>> uploadFile(
    File file, {
    void Function(int sent, int total)? onProgress,
  }) async {
    final uploadId = DateTime.now().millisecondsSinceEpoch;
    _debugUploaddebugPrint(uploadId, '📤 UPLOAD_START');

    try {
      // Get token to verify user is authenticated
      final token = await _authStorage.getToken();
      if (token == null || token.isEmpty) {
        _debugUploaddebugPrint(uploadId, '❌ NO_AUTH_TOKEN');
        return {
          'success': false,
          'message': 'User not authenticated. Please login again.',
        };
      }
      _debugUploaddebugPrint(uploadId, '🔐 AUTH_TOKEN_ACQUIRED');

      final fileName = file.path.split(RegExp(r'[/\\]')).last;
      final fileExtension = fileName.contains('.') ? fileName.split('.').last.toLowerCase() : '';
      final isVideo = [
        'mp4',
        'mov',
        'avi',
        'mkv',
        'webm',
      ].contains(fileExtension);

      _debugUploaddebugPrint(
        uploadId,
        '🎯 FILE_TYPE: extension=$fileExtension, isVideo=$isVideo, platform=${Platform.operatingSystem}',
      );

      currentUploadProgress.start(
        statusText: isVideo ? 'Uploading video...' : 'Uploading media...',
      );

      // Determine content type
      String contentTypeStr;
      if (isVideo) {
        if (Platform.isIOS && fileExtension == 'mov') {
          contentTypeStr = 'video/quicktime';
        } else {
          contentTypeStr = 'video/$fileExtension';
        }
      } else {
        switch (fileExtension) {
          case 'jpg':
          case 'jpeg':
            contentTypeStr = 'image/jpeg';
            break;
          case 'png':
            contentTypeStr = 'image/png';
            break;
          case 'gif':
            contentTypeStr = 'image/gif';
            break;
          case 'webp':
            contentTypeStr = 'image/webp';
            break;
          default:
            contentTypeStr = 'image/jpeg';
        }
      }

      final mimeParts = contentTypeStr.split('/');
      final mediaType = http_parser.MediaType(
        mimeParts.first,
        mimeParts.length > 1 ? mimeParts[1] : 'octet-stream',
      );

      final dio = dio_pkg.Dio(
        dio_pkg.BaseOptions(
          connectTimeout: const Duration(minutes: 5),
          sendTimeout: const Duration(minutes: 30),
          receiveTimeout: const Duration(minutes: 30),
          headers: {
            'Authorization': 'Bearer $token',
            'Accept': 'application/json',
            'Cache-Control': 'no-cache, no-store, must-revalidate',
            'Pragma': 'no-cache',
            'Expires': '0',
          },
        ),
      );

      final formData = dio_pkg.FormData.fromMap({
        'file': await dio_pkg.MultipartFile.fromFile(
          file.path,
          filename: fileName,
          contentType: mediaType,
        ),
      });

      final uploadUrl = '$baseUrl/files/upload';
      _debugUploaddebugPrint(
        uploadId,
        '📦 SENDING_DIO_REQUEST_TO: $uploadUrl ($fileName, $contentTypeStr)',
      );

      final response = await dio.post(
        uploadUrl,
        data: formData,
        onSendProgress: (sent, total) {
          if (total > 0 && kDebugMode) {
            final progress = (sent / total * 100).toStringAsFixed(1);
            debugPrint('📤 UPLOAD_PROGRESS[$uploadId]: $progress% ($sent / $total bytes)');
          }
          currentUploadProgress.updateProgress(
            sent,
            total,
            statusText: isVideo ? 'Uploading video...' : 'Uploading media...',
          );
          if (onProgress != null && total > 0) {
            onProgress(sent, total);
          }
        },
      );

      _debugUploaddebugPrint(
        uploadId,
        '📨 RESPONSE_RECEIVED: statusCode=${response.statusCode}',
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        _debugUploaddebugPrint(
          uploadId,
          '✅ RESPONSE_SUCCESS: statusCode=${response.statusCode}',
        );

        final dynamic rawData = response.data;
        Map<String, dynamic> data;
        if (rawData is Map<String, dynamic>) {
          data = rawData;
        } else if (rawData is String) {
          data = jsonDecode(rawData);
        } else {
          data = <String, dynamic>{};
        }

        // Check if there is a nested original failure response from Laravel/Nestjs
        if (data['data'] is Map<String, dynamic>) {
          final nestedData = data['data'] as Map<String, dynamic>;
          if (nestedData['original'] is Map<String, dynamic>) {
            final original = nestedData['original'] as Map<String, dynamic>;
            if (original['success'] == false) {
              final errMsg = original['message']?.toString() ?? 'Upload rejected by server';
              _debugUploaddebugPrint(uploadId, '❌ SERVER_REJECTED_UPLOAD: $errMsg');
              return {
                'success': false,
                'message': errMsg,
              };
            }
          }
        }

        // Extract file ID from response - API returns 'id' directly in the response
        String? fileId;
        String? fileUrl;
        try {
          // Check direct keys first
          fileId = data['id']?.toString() ??
              data['file_id']?.toString() ??
              data['fileId']?.toString() ??
              data['file_url']?.toString() ??
              data['fileUrl']?.toString() ??
              data['url']?.toString() ??
              data['path']?.toString();

          // Check nested 'file' object
          if (fileId == null && data['file'] is Map<String, dynamic>) {
            final nested = data['file'] as Map<String, dynamic>;
            fileId = nested['id']?.toString() ??
                nested['file_id']?.toString() ??
                nested['fileId']?.toString() ??
                nested['file_url']?.toString() ??
                nested['fileUrl']?.toString() ??
                nested['url']?.toString() ??
                nested['path']?.toString();
          }

          // Check nested 'data' object or list
          if (fileId == null) {
            if (data['data'] is Map<String, dynamic>) {
              final nested = data['data'] as Map<String, dynamic>;
              fileId = nested['id']?.toString() ??
                  nested['file_id']?.toString() ??
                  nested['fileId']?.toString() ??
                  nested['file_url']?.toString() ??
                  nested['fileUrl']?.toString() ??
                  nested['url']?.toString() ??
                  nested['path']?.toString();
            } else if (data['data'] is List) {
              final list = data['data'] as List;
              if (list.isNotEmpty && list.first is Map) {
                final firstItem = list.first as Map<String, dynamic>;
                fileId = firstItem['id']?.toString() ??
                    firstItem['file_id']?.toString() ??
                    firstItem['fileId']?.toString() ??
                    firstItem['file_url']?.toString() ??
                    firstItem['fileUrl']?.toString() ??
                    firstItem['url']?.toString() ??
                    firstItem['path']?.toString();
              }
            }
          }

          // Ultimate fallback: scan for any string values in root keys matching id/url/path
          if (fileId == null) {
            for (final entry in data.entries) {
              final k = entry.key.toLowerCase();
              if (entry.value != null &&
                  (k.contains('id') || k.contains('url') || k.contains('path') || k.contains('file'))) {
                if (entry.value is! Map && entry.value is! List) {
                  fileId = entry.value.toString();
                  break;
                }
              }
            }
          }

          // Extract file URL if present, fallback to fileId
          fileUrl = data['url']?.toString() ?? data['file_url']?.toString() ?? data['fileUrl']?.toString();
          if (fileUrl == null && data['data'] is Map<String, dynamic>) {
            fileUrl = data['data']['url']?.toString() ?? data['data']['file_url']?.toString() ?? data['data']['fileUrl']?.toString();
          }
        } catch (e) {
          _debugUploaddebugPrint(uploadId, '❌ ERROR_EXTRACTING_FILE_ID: $e');
        }

        if (fileId == null) {
          _debugUploaddebugPrint(
            uploadId,
            '❌ FILE_ID_EXTRACTION_FAILED: response=$data',
          );
          return {
            'success': false,
            'message':
                'Upload successful but could not extract file ID from response. Response: $data',
          };
        }

        _debugUploaddebugPrint(uploadId, '🎁 FILE_ID_EXTRACTED: $fileId');
        _debugUploaddebugPrint(uploadId, '✅ UPLOAD_COMPLETE_SUCCESS');

        return {
          'success': true,
          'data': data,
          'file_id': fileId,
          'file_url': fileUrl ?? fileId,
          'message': 'File uploaded successfully',
        };
      } else {
        _debugUploaddebugPrint(
          uploadId,
          '❌ UPLOAD_FAILED: statusCode=${response.statusCode}',
        );
        return {
          'success': false,
          'message': 'Server error: ${response.statusCode}',
        };
      }
    } on dio_pkg.DioException catch (e) {
      _debugUploaddebugPrint(uploadId, '❌ DIO_EXCEPTION: ${e.type} status=${e.response?.statusCode}');
      String errorMessage = 'Failed to upload video';
      if (e.type == dio_pkg.DioExceptionType.sendTimeout ||
          e.type == dio_pkg.DioExceptionType.receiveTimeout ||
          e.type == dio_pkg.DioExceptionType.connectionTimeout ||
          e.response?.statusCode == 504) {
        errorMessage = 'Upload timed out. Please check your network connection and try again.';
      } else if (e.response?.statusCode == 413) {
        errorMessage = 'Server reported payload too large (413). Please select a compressed file.';
      } else if (e.response?.data is Map && e.response?.data['message'] != null) {
        errorMessage = e.response?.data['message'].toString() ?? errorMessage;
      } else if (e.message != null && e.message!.isNotEmpty) {
        errorMessage = e.message!;
      }

      return {
        'success': false,
        'message': errorMessage,
      };
    } catch (e) {
      _debugUploaddebugPrint(uploadId, '💥 EXCEPTION_CAUGHT: $e');
      return {
        'success': false,
        'message': 'Error uploading file: ${e.toString()}',
      };
    } finally {
      currentUploadProgress.finish();
    }
  }

  void _debugUploaddebugPrint(int uploadId, String message) {
    if (kDebugMode) {
      debugPrint('📤 FILE_UPLOAD[$uploadId]: $message');
    }
  }

  /// Uploads profile picture
  ///
  /// First uploads to /files/upload, then returns the file URL.
  /// This URL should be used in the profile update request.
  ///
  /// Returns: Map with 'success' boolean, 'message' string, and 'file_url' if successful
  Future<Map<String, dynamic>> uploadProfilePicture(File imageFile) async {
    // Upload file to /files/upload endpoint
    return await uploadFile(imageFile);
  }

  /// Uploads cover photo
  ///
  /// Makes a multipart/form-data request to upload cover photo.
  /// Token is automatically included.
  ///
  /// Returns: Map with 'success' boolean, 'message' string, and 'file_id' if successful
  Future<Map<String, dynamic>> uploadCoverPhoto(File imageFile) async {
    try {
      // Get token to verify user is authenticated
      final token = await _authStorage.getToken();
      if (token == null || token.isEmpty) {
        return {
          'success': false,
          'message': 'User not authenticated. Please login again.',
        };
      }

      // Create multipart request
      final uri = Uri.parse('$baseUrl/profile/cover');
      final request = http.MultipartRequest('POST', uri);

      // Add authorization header
      request.headers['Authorization'] = 'Bearer $token';
      request.headers['Accept'] = 'application/json';

      // Add image file
      final fileStream = http.ByteStream(imageFile.openRead());
      final fileLength = await imageFile.length();
      final multipartFile = http.MultipartFile(
        'cover_photo',
        fileStream,
        fileLength,
        filename: imageFile.path.split('/').last,
      );
      request.files.add(multipartFile);

      // Send request
      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);

      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = jsonDecode(response.body);

        // Extract file_id from response
        String? fileId;
        try {
          if (data is Map<String, dynamic>) {
            fileId = data['file_id'] as String?;
            if (fileId == null) {
              final fileData = data['file'] as Map<String, dynamic>?;
              fileId = fileData?['id'] as String?;
            }
            if (fileId == null) {
              final dataField = data['data'] as Map<String, dynamic>?;
              fileId = dataField?['file_id'] as String?;
            }
          }
        } catch (e) {
          // File ID extraction failed, but upload was successful
        }

        return {
          'success': true,
          'data': data,
          'file_id': fileId,
          'message': 'Cover photo uploaded successfully',
        };
      } else {
        return {
          'success': false,
          'message': _apiService.extractErrorMessage(response),
        };
      }
    } catch (e) {
      return {
        'success': false,
        'message': 'Error uploading image: ${e.toString()}',
      };
    }
  }

  /// Updates user's online status
  ///
  /// API Endpoint: POST http://peersunity.com/api/v1/members/update-online-status
  /// body: { "is_online": true/false }
  Future<Map<String, dynamic>> updateOnlineStatus(bool isOnline) async {
    try {
      final response = await _apiService.post(
        ApiEndpoints.updateOnlineStatus,
        body: {'is_online': isOnline},
        requiresAuth: true,
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        return {
          'success': true,
          'data': jsonDecode(response.body)['data'],
          'message': 'Online status updated successfully',
        };
      } else {
        return {
          'success': false,
          'message': _apiService.extractErrorMessage(response),
        };
      }
    } catch (e) {
      return {
        'success': false,
        'message': 'Network error. Please check your connection.',
      };
    }
  }

  /// Updates user's local timezone
  ///
  /// Since the dedicated /profile/timezone endpoint is not available,
  /// this attempts to update the timezone field on the user profile via PATCH or PUT /profile.
  Future<Map<String, dynamic>> updateTimezone(String timezone) async {
    try {
      debugPrint(
        '[TimezoneUpdate] Attempting to update timezone to "$timezone" via PATCH /profile...',
      );
      final patchResponse = await _apiService.patch(
        '/profile',
        body: {'timezone': timezone},
        requiresAuth: true,
      );

      debugPrint(
        '[TimezoneUpdate] PATCH /profile status: ${patchResponse.statusCode}',
      );
      debugPrint('[TimezoneUpdate] PATCH /profile body: ${patchResponse.body}');

      if (patchResponse.statusCode == 200 || patchResponse.statusCode == 201) {
        return {
          'success': true,
          'data': jsonDecode(patchResponse.body),
          'message': 'Timezone updated successfully via PATCH /profile',
        };
      }

      // If PATCH is not supported (404/405/400) or returns validation error, try PUT
      debugPrint(
        '[TimezoneUpdate] Attempting to update timezone via PUT /profile...',
      );
      final putResponse = await _apiService.put(
        '/profile',
        body: {'timezone': timezone},
        requiresAuth: true,
      );

      debugPrint(
        '[TimezoneUpdate] PUT /profile status: ${putResponse.statusCode}',
      );
      debugPrint('[TimezoneUpdate] PUT /profile body: ${putResponse.body}');

      if (putResponse.statusCode == 200 || putResponse.statusCode == 201) {
        return {
          'success': true,
          'data': jsonDecode(putResponse.body),
          'message': 'Timezone updated successfully via PUT /profile',
        };
      }

      // If both fail, return the error message from the PUT request
      return {
        'success': false,
        'message': _apiService.extractErrorMessage(putResponse),
      };
    } catch (e) {
      debugPrint('[TimezoneUpdate] Exception updating timezone: $e');
      return {
        'success': false,
        'message': 'Network error or exception occurred: $e',
      };
    }
  }

  /// Fetches online status for current user's connections

  ///
  /// API Endpoint: GET http://peersunity.com/api/v1/members/my-connections-online-status
  Future<Map<String, dynamic>> getConnectionsOnlineStatus() async {
    try {
      final response = await _apiService.get(
        ApiEndpoints.connectionsOnlineStatus,
        requiresAuth: true,
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        return {
          'success': true,
          'data': jsonDecode(response.body)['data'],
          'message': 'Connections status fetched successfully',
        };
      } else {
        return {
          'success': false,
          'message': _apiService.extractErrorMessage(response),
        };
      }
    } catch (e) {
      return {
        'success': false,
        'message': 'Network error. Please check your connection.',
      };
    }
  }

  /// Fetches the current user's followers count.
  ///
  /// API Endpoint: GET http://peersunity.com/api/v1/me/followers
  Future<Map<String, dynamic>> getMyFollowersCount() async {
    try {
      final response = await _apiService.get(
        ApiEndpoints.myFollowers,
        requiresAuth: true,
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        final decoded = jsonDecode(response.body);
        final data = decoded is Map<String, dynamic> ? decoded['data'] : null;

        int followersCount = 0;
        if (data is List) {
          followersCount = data.length;
        } else if (data is Map<String, dynamic>) {
          final total = data['total'];
          final items = data['items'];
          final nestedData = data['data'];

          if (total is int) {
            followersCount = total;
          } else if (total != null) {
            followersCount = int.tryParse(total.toString()) ?? 0;
          } else if (items is List) {
            followersCount = items.length;
          } else if (nestedData is List) {
            followersCount = nestedData.length;
          }
        }

        return {
          'success': true,
          'followers_count': followersCount,
          'data': data,
          'message': 'Followers count fetched successfully',
        };
      }

      return {
        'success': false,
        'message': _apiService.extractErrorMessage(response),
      };
    } catch (e) {
      return {
        'success': false,
        'message': 'Network error. Please check your connection.',
      };
    }
  }
  /// Sends a follow request for another user.
  Future<Map<String, dynamic>> followUser(String userId) async {
    debugPrint('DEBUG: ProfileService.followUser called for userId: $userId');
    try {
      final url = ApiEndpoints.followUser(userId);
      debugPrint('DEBUG: POST Request to: $url');
      final response = await _apiService.post(url, requiresAuth: true);

      debugPrint('DEBUG: Follow API Response Status: ${response.statusCode}');
      debugPrint('DEBUG: Follow API Response Body: ${response.body}');

      if (response.statusCode >= 200 && response.statusCode < 300) {
        dynamic data;
        try {
          if (response.body.isNotEmpty) {
            data = jsonDecode(response.body);
          }
        } catch (e) {
          debugPrint('DEBUG: JSON decode exception (non-fatal): $e');
        }
        final mapData = (data is Map) ? data : {};
        return {
          'success': true,
          'status': true,
          'data': mapData['data'],
          'message': mapData['message'] ?? 'Follow request sent successfully',
        };
      }

      final errorMsg = _apiService.extractErrorMessage(response);
      debugPrint('DEBUG: Follow API Error Message: $errorMsg');
      return {'success': false, 'status': false, 'message': errorMsg};
    } catch (e) {
      debugPrint('DEBUG: ProfileService.followUser EXCEPTION: $e');
      return {
        'success': false,
        'status': false,
        'message': 'Network error. Please check your connection.',
      };
    }
  }

  /// Sends an unfollow request for another user.
  Future<Map<String, dynamic>> unfollowUser(String userId) async {
    debugPrint('DEBUG: ProfileService.unfollowUser called for userId: $userId');
    try {
      final url = ApiEndpoints.unfollowUser(userId);
      debugPrint('DEBUG: DELETE Request to: $url');
      final response = await _apiService.delete(url, requiresAuth: true);

      debugPrint('DEBUG: Unfollow API Response Status: ${response.statusCode}');
      debugPrint('DEBUG: Unfollow API Response Body: ${response.body}');

      if (response.statusCode >= 200 && response.statusCode < 300) {
        dynamic data;
        try {
          if (response.body.isNotEmpty) {
            data = jsonDecode(response.body);
          }
        } catch (e) {
          debugPrint('DEBUG: JSON decode exception (non-fatal): $e');
        }
        final mapData = (data is Map) ? data : {};
        return {
          'success': true,
          'status': true,
          'data': mapData['data'],
          'message': mapData['message'] ?? 'Unfollowed successfully',
        };
      }

      final errorMsg = _apiService.extractErrorMessage(response);
      debugPrint('DEBUG: Unfollow API Error Message: $errorMsg');
      return {'success': false, 'status': false, 'message': errorMsg};
    } catch (e) {
      debugPrint('DEBUG: ProfileService.unfollowUser EXCEPTION: $e');
      return {
        'success': false,
        'status': false,
        'message': 'Network error. Please check your connection.',
      };
    }
  }

  // /// Follows or unfollows a user depending on the API's behavior
  // ///
  // /// API Endpoint: POST /api/v1/users/{userId}/follow
  // Future<Map<String, dynamic>> followUser(String userId) async {
  //   try {
  //     final response = await _apiService.post(
  //       ApiEndpoints.followUser(userId),
  //       requiresAuth: true,
  //     );

  //     if (response.statusCode == 200 || response.statusCode == 201) {
  //       final decoded = jsonDecode(response.body);
  //       return {
  //         'success': true,
  //         'status': true,
  //         'data': decoded['data'],
  //         'message':
  //             decoded['message'] ?? 'Follow request processed successfully',
  //       };
  //     } else {
  //       return {
  //         'success': false,
  //         'status': false,
  //         'message': _apiService.extractErrorMessage(response),
  //       };
  //     }
  //   } catch (e) {
  //     return {
  //       'success': false,
  //       'status': false,
  //       'message': 'Network error. Please check your connection.',
  //     };
  //   }
  // }

  /// Fetches followers count and list for a specific user.
  ///
  /// API Endpoint: GET http://peersunity.com/api/v1/users/{userId}/followers/count
  Future<Map<String, dynamic>> getFollowers(String userId) async {
    try {
      final response = await _apiService.get(
        ApiEndpoints.userFollowersCount(userId),
        requiresAuth: true,
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = jsonDecode(response.body);
        return {
          'success': true,
          'data': data,
          'message': 'Followers fetched successfully',
        };
      }

      return {
        'success': false,
        'message': _apiService.extractErrorMessage(response),
      };
    } catch (e) {
      return {
        'success': false,
        'message': 'Network error. Please check your connection.',
      };
    }
  }

  /// Fetches the current user's Global Peer Certificate.
  /// 
  /// API Endpoint: GET http://peersunity.com/api/v1/my/global-peer-certificate
  Future<Map<String, dynamic>> getMyGlobalPeerCertificate() async {
    try {
      final response = await _apiService.get(
        ApiEndpoints.myGlobalPeerCertificate,
        requiresAuth: true,
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        final decoded = jsonDecode(response.body);
        return {
          'success': true,
          'data': decoded,
          'message': 'Certificate fetched successfully',
        };
      }

      return {
        'success': false,
        'message': _apiService.extractErrorMessage(response),
      };
    } catch (e) {
      return {
        'success': false,
        'message': 'Network error. Please check your connection.',
      };
    }
  }

  /// Regenerates the current user's Global Peer Certificate.
  /// 
  /// API Endpoint: POST http://peersunity.com/api/v1/my/global-peer-certificate/regenerate
  Future<Map<String, dynamic>> regenerateMyGlobalPeerCertificate() async {
    try {
      final response = await _apiService.post(
        ApiEndpoints.regenerateGlobalPeerCertificate,
        requiresAuth: true,
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        final decoded = jsonDecode(response.body);
        return {
          'success': true,
          'data': decoded,
          'message': 'Certificate regenerated successfully',
        };
      }

      return {
        'success': false,
        'message': _apiService.extractErrorMessage(response),
      };
    } catch (e) {
      return {
        'success': false,
        'message': 'Network error. Please check your connection.',
      };
    }
  }

  /// Records a profile view when viewing another user's profile.
  /// 
  /// API Endpoint: POST https://dev.peersunity.com/api/v1/profile/view
  /// Request Body: `{"viewed_id": "<viewed_user_uuid>"}`
  Future<Map<String, dynamic>> recordProfileView(String viewedId) async {
    try {
      if (viewedId.trim().isEmpty) {
        return {'success': false, 'message': 'Invalid user ID'};
      }

      final response = await _apiService.post(
        ApiEndpoints.recordProfileView,
        body: {'viewed_id': viewedId},
        requiresAuth: true,
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        final decoded = jsonDecode(response.body);
        return {
          'success': true,
          'data': decoded['data'] ?? decoded,
          'message': decoded['message'] ?? 'Profile view recorded successfully',
        };
      }

      return {
        'success': false,
        'message': _apiService.extractErrorMessage(response),
      };
    } catch (e) {
      debugPrint('[ProfileService] recordProfileView error: $e');
      return {
        'success': false,
        'message': 'Failed to record profile view: $e',
      };
    }
  }

  /// Retrieves total profile views and chronological viewer history.
  /// 
  /// API Endpoint: GET https://dev.peersunity.com/api/v1/profile/views
  Future<Map<String, dynamic>> getProfileViews() async {
    try {
      final response = await _apiService.get(
        ApiEndpoints.profileViewsHistory,
        requiresAuth: true,
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        final decoded = jsonDecode(response.body);
        Map<String, dynamic> dataMap = {};
        if (decoded is Map<String, dynamic>) {
          if (decoded['data'] is Map<String, dynamic>) {
            dataMap = Map<String, dynamic>.from(decoded['data'] as Map);
          } else {
            dataMap = decoded;
          }
        }

        final parsedResponse = ProfileViewsResponseModel.fromJson(dataMap);

        return {
          'success': true,
          'data': parsedResponse,
          'message': decoded['message'] ?? 'Profile views retrieved successfully',
        };
      }

      return {
        'success': false,
        'message': _apiService.extractErrorMessage(response),
      };
    } catch (e) {
      debugPrint('[ProfileService] getProfileViews error: $e');
      return {
        'success': false,
        'message': 'Failed to retrieve profile views: $e',
      };
    }
  }
}

