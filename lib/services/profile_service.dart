import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:unity/features/profile/domain/entities/profile_entity.dart';
import 'package:unity/services/api_service.dart';
import 'package:unity/core/constants/api_endpoints.dart';
import 'package:unity/services/auth_storage.dart';
import 'package:intl/intl.dart';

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
      // Get token to verify user is authenticated
      final token = await _authStorage.getToken();
      if (token == null || token.isEmpty) {
        return {
          'success': false,
          'message': 'User not authenticated. Please login again.',
        };
      }

      // Try to get saved user ID to run requests in parallel
      final savedUserId = await _authStorage.getUserId();

      if (savedUserId != null && savedUserId.isNotEmpty && savedUserId != '1') {
        // Fetch basic profile, member details and certificate status in parallel
        final results = await Future.wait([
          _apiService.get('/profile', requiresAuth: true),
          _apiService.get('/members/$savedUserId', requiresAuth: true),
          _apiService.get(ApiEndpoints.myGlobalPeerCertificate, requiresAuth: true)
              .catchError((_) => http.Response('{}', 404)),
        ]);

        final profileResponse = results[0];
        final memberResponse = results[1];
        final certResponse = results[2];

        if (profileResponse.statusCode == 200 ||
            profileResponse.statusCode == 201) {
          final profilePayload = jsonDecode(profileResponse.body);
          Map<String, dynamic> profileData = {};
          if (profilePayload is Map<String, dynamic>) {
            if (profilePayload.containsKey('data')) {
              profileData = profilePayload['data'] is Map<String, dynamic>
                  ? profilePayload['data'] as Map<String, dynamic>
                  : profilePayload;
            } else {
              profileData = profilePayload;
            }
          }

          if (memberResponse.statusCode == 200 ||
              memberResponse.statusCode == 201) {
            final memberPayload = jsonDecode(memberResponse.body);
            if (memberPayload is Map<String, dynamic> &&
                memberPayload.containsKey('data')) {
              final memberData = memberPayload['data'] as Map<String, dynamic>;
              memberData.forEach((key, value) {
                if (value != null) {
                  profileData[key] = value;
                }
              });
            }
          }

          if (certResponse.statusCode == 200 || certResponse.statusCode == 201) {
            try {
              final certPayload = jsonDecode(certResponse.body);
              if (certPayload is Map<String, dynamic>) {
                profileData['is_verified_peer'] = certPayload['is_verified_peer'] == true;
              }
            } catch (_) {}
          }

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
      } else {
        // Fallback: Fetch sequentially if userId is not in AuthStorage yet
        final profileResponse = await _apiService.get(
          '/profile',
          requiresAuth: true,
        );

        if (profileResponse.statusCode == 200 ||
            profileResponse.statusCode == 201) {
          final profilePayload = jsonDecode(profileResponse.body);
          Map<String, dynamic> profileData = {};
          if (profilePayload is Map<String, dynamic>) {
            if (profilePayload.containsKey('data')) {
              profileData = profilePayload['data'] is Map<String, dynamic>
                  ? profilePayload['data'] as Map<String, dynamic>
                  : profilePayload;
            } else {
              profileData = profilePayload;
            }
          }

          final userId = profileData['id']?.toString();
          if (userId != null && userId.isNotEmpty && userId != '1') {
            await _authStorage.saveUserId(userId);
            try {
              // Fetch member details and certificate status in parallel
              final enrichResults = await Future.wait([
                _apiService.get('/members/$userId', requiresAuth: true),
                _apiService.get(ApiEndpoints.myGlobalPeerCertificate, requiresAuth: true)
                    .catchError((_) => http.Response('{}', 404)),
              ]);

              final memberResponse = enrichResults[0];
              final certResponse = enrichResults[1];

              if (memberResponse.statusCode == 200 ||
                  memberResponse.statusCode == 201) {
                final memberPayload = jsonDecode(memberResponse.body);
                if (memberPayload is Map<String, dynamic> &&
                    memberPayload.containsKey('data')) {
                  final memberData =
                      memberPayload['data'] as Map<String, dynamic>;
                  memberData.forEach((key, value) {
                    if (value != null) {
                      profileData[key] = value;
                    }
                  });
                }
              }

              if (certResponse.statusCode == 200 || certResponse.statusCode == 201) {
                final certPayload = jsonDecode(certResponse.body);
                if (certPayload is Map<String, dynamic>) {
                  profileData['is_verified_peer'] = certPayload['is_verified_peer'] == true;
                }
              }
            } catch (e) {
              debugPrint('Enriched profile fetch failed: $e');
            }
          }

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
      }
    } catch (e) {
      return {
        'success': false,
        'message': 'Network error. Please check your connection.',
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
    required String firstName,
    required String lastName,
    required String companyName,
    required String designation,
    required String about,
    required String gender,
    required DateTime dob,
    required int experienceYears,
    required String experienceSummary,
    String? city,
    String? phone,
    required List<String> skills,
    required List<String> interests,
    String? linkedin,
    String? facebook,
    String? instagram,
    String? website,
    String? profilePhotoId,
    String? coverPhotoId,
    String? introVideoId,

    // New fields
    String? businessType,
    String? state,
    String? country,
    String? preferredLanguage,
    String? businessSubCategory,
    String? mainBusinessCategoryId,
    String? businessCategoryId,
    String? companyType,
    int? yearOfEstablishment,
    String? annualRevenueRange,
    String? numberOfEmployees,
    String? gstNumber,
    String? businessWebsite,
    String? superpower,
    List<String>? iCanHelpWith,
    List<String>? iAmLookingFor,
    List<String>? businessKeywords,
    String? productsServicesOffered,
    String? secondaryMobile,
    String? linkedinProfile,
    String? instagramHandle,
    String? twitterHandle,
    String? facebookProfile,
    String? youtubeChannel,
    String? otherWebsite,
    String? contactVisibility,
    String? businessAddress,
    String? businessCity,
    String? businessState,
    String? businessPincode,
    String? businessCountry,
    double? googleMapsLatitude,
    double? googleMapsLongitude,
    List<String>? industriesOfInterest,
    List<String>? collaborationGoals,
    String? preferredMeetingFormat,
    bool? willingToMentor,
    bool? openToCrossCityCollaboration,
    bool? openToSpeakingAtEvents,
    List<ProfileMediaEntity>? media,
    String? timezone,
  }) async {
    try {
      // Get token to verify user is authenticated
      final token = await _authStorage.getToken();
      if (token == null || token.isEmpty) {
        return {
          'success': false,
          'message': 'User not authenticated. Please login again.',
        };
      }

      // Prepare request body
      final body = {
        'first_name': firstName,
        'last_name': lastName,
        'company_name': companyName,
        'designation': designation,
        'about': about,
        'gender': gender,
        'dob': DateFormat('yyyy-MM-dd').format(dob),
        'experience_years': experienceYears,
        'experience_summary': experienceSummary,
        if (city != null && city.isNotEmpty) 'city': city,
        if (phone != null && phone.isNotEmpty) 'phone': phone,
        if (state != null && state.isNotEmpty) 'state': state,
        if (country != null && country.isNotEmpty) 'country': country,
        if (preferredLanguage != null && preferredLanguage.isNotEmpty)
          'preferred_language': preferredLanguage,

        'business_type': businessType,
        'business_sub_category': businessSubCategory,
        if (mainBusinessCategoryId != null && mainBusinessCategoryId.isNotEmpty)
          'main_business_category_id': mainBusinessCategoryId,
        if (businessCategoryId != null && businessCategoryId.isNotEmpty)
          'business_category_id': businessCategoryId,
        'company_type': companyType,
        'year_of_establishment': yearOfEstablishment,
        'annual_revenue_range': annualRevenueRange,
        'number_of_employees': numberOfEmployees,
        'gst_number': gstNumber,
        'business_website': businessWebsite,

        'superpower': superpower,
        'i_can_help_with': iCanHelpWith,
        'i_am_looking_for': iAmLookingFor,
        'business_keywords': businessKeywords,
        'products_services_offered': productsServicesOffered,
        'secondary_mobile': secondaryMobile,

        'linkedin_profile': linkedinProfile,
        'instagram_handle': instagramHandle,
        'twitter_handle': twitterHandle,
        'facebook_profile': facebookProfile,
        'youtube_channel': youtubeChannel,
        'other_website': otherWebsite,
        'contact_visibility': contactVisibility,

        'business_address': businessAddress,
        'business_city': businessCity,
        'business_state': businessState,
        'business_pincode': businessPincode,
        'business_country': businessCountry,
        'google_maps_latitude': googleMapsLatitude,
        'google_maps_longitude': googleMapsLongitude,

        'industries_of_interest': industriesOfInterest,
        'collaboration_goals': collaborationGoals,
        'preferred_meeting_format': preferredMeetingFormat,
        'willing_to_mentor': willingToMentor,
        'open_to_cross_city_collaboration': openToCrossCityCollaboration,
        'open_to_speaking_at_events': openToSpeakingAtEvents,

        'skills': skills,
        'interests': interests,
        'social_links': {
          if (linkedin != null && linkedin.isNotEmpty) 'linkedin': linkedin,
          if (facebook != null && facebook.isNotEmpty) 'facebook': facebook,
          if (instagram != null && instagram.isNotEmpty) 'instagram': instagram,
          if (website != null && website.isNotEmpty) 'website': website,
        },
        if (media != null) 'media': media.map((m) => m.toJson()).toList(),
        // Add profile photo ID if provided
        if (profilePhotoId != null && profilePhotoId.isNotEmpty)
          'profile_photo_id': profilePhotoId,
        // Add cover photo ID if provided
        if (coverPhotoId != null && coverPhotoId.isNotEmpty)
          'cover_photo_id': coverPhotoId,
        // Add intro video ID if provided
        if (introVideoId != null && introVideoId.isNotEmpty)
          'intro_video_id': introVideoId,
        'timezone': timezone,
      };

      // Make PUT request to http://peersunity.com/api/v1/profile
      // Token is automatically included via ApiService when requiresAuth: true
      final response = await _apiService.put(
        '/profile',
        body: body,
        requiresAuth: true, // Uses current user's token from AuthStorage
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = jsonDecode(response.body);
        return {
          'success': true,
          'data': data,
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
        'message': 'Network error. Please check your connection.',
      };
    }
  }

  /// Uploads file (image or video) to the files/upload endpoint
  ///
  /// Makes a multipart/form-data request to upload file.
  /// Token is automatically included.
  ///
  /// Returns: Map with 'success' boolean, 'message' string, and 'file_id' if successful
  Future<Map<String, dynamic>> uploadFile(File file) async {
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

      // Create multipart request to /files/upload
      final uri = Uri.parse('$baseUrl/files/upload');
      final request = http.MultipartRequest('POST', uri);

      // Add authorization header
      request.headers['Authorization'] = 'Bearer $token';
      request.headers['Accept'] = 'application/json';

      _debugUploaddebugPrint(uploadId, '📝 READING_FILE_BYTES');
      // Read file bytes
      final fileBytes = await file.readAsBytes();
      final fileName = file.path.split('/').last;
      _debugUploaddebugPrint(
        uploadId,
        '✅ FILE_BYTES_READ: ${fileBytes.length} bytes',
      );

      // Determine field name and content type based on file type
      final fileExtension = fileName.split('.').last.toLowerCase();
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

      // API expects 'file' as the field name
      final fieldName = 'file';

      // Determine content type
      String? contentType;
      if (isVideo) {
        // iOS requires special handling for MOV files
        if (Platform.isIOS && fileExtension == 'mov') {
          contentType = 'video/quicktime';
          _debugUploaddebugPrint(
            uploadId,
            '📹 iOS_MOV_DETECTED: using video/quicktime',
          );
        } else {
          contentType = 'video/$fileExtension';
          _debugUploaddebugPrint(
            uploadId,
            '📹 VIDEO_CONTENT_TYPE: video/$fileExtension',
          );
        }
      } else {
        switch (fileExtension) {
          case 'jpg':
          case 'jpeg':
            contentType = 'image/jpeg';
            break;
          case 'png':
            contentType = 'image/png';
            break;
          case 'gif':
            contentType = 'image/gif';
            break;
          case 'webp':
            contentType = 'image/webp';
            break;
          default:
            contentType = 'image/jpeg';
        }
        _debugUploaddebugPrint(
          uploadId,
          '🖼️ IMAGE_CONTENT_TYPE: $contentType',
        );
      }

      // Create multipart file
      final multipartFile = http.MultipartFile.fromBytes(
        fieldName,
        fileBytes,
        filename: fileName,
        contentType: http.MediaType.parse(contentType),
      );

      request.files.add(multipartFile);

      _debugUploaddebugPrint(
        uploadId,
        '📦 MULTIPART_FILE_CREATED: $fileName ($contentType)',
      );
      _debugUploaddebugPrint(uploadId, '🌐 SENDING_REQUEST_TO: $uri');

      // Send request
      _debugUploaddebugPrint(uploadId, '⏱️ REQUEST_SEND_START');
      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);

      _debugUploaddebugPrint(
        uploadId,
        '📨 RESPONSE_RECEIVED: statusCode=${response.statusCode}',
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        _debugUploaddebugPrint(
          uploadId,
          '✅ RESPONSE_SUCCESS: statusCode=${response.statusCode}',
        );
        final responseBody = response.body;
        final data = jsonDecode(responseBody);

        // Check if there is a nested original failure response from Laravel/Nestjs
        if (data is Map<String, dynamic> && data['data'] is Map<String, dynamic>) {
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
          if (data is Map<String, dynamic>) {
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
        // Log error response for debugging
        _debugUploaddebugPrint(
          uploadId,
          '❌ UPLOAD_FAILED: statusCode=${response.statusCode}',
        );

        final errorBody = response.body;
        String errorMessage = 'Failed to upload file';
        try {
          final errorData = jsonDecode(errorBody);
          errorMessage =
              errorData['message'] ??
              errorData['error'] ??
              errorData['errors']?.toString() ??
              'Failed to upload file';
        } catch (e) {
          errorMessage = 'Server error: ${response.statusCode}';
        }

        _debugUploaddebugPrint(uploadId, '📛 ERROR_MESSAGE: $errorMessage');

        return {'success': false, 'message': errorMessage};
      }
    } catch (e) {
      _debugUploaddebugPrint(uploadId, '💥 EXCEPTION_CAUGHT: $e');
      return {
        'success': false,
        'message': 'Error uploading file: ${e.toString()}',
      };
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
}
