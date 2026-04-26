import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:unity/services/api_service.dart';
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
  static const String baseUrl = 'https://peersunity.com/api/v1';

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

      // 1. Fetch basic profile to get the user ID
      final profileResponse = await _apiService.get(
        '/profile',
        requiresAuth: true,
      );

      if (profileResponse.statusCode == 200 || profileResponse.statusCode == 201) {
        final profilePayload = jsonDecode(profileResponse.body);
        
        // Extract user ID from profile payload
        // The API structure varies, but ID is usually under 'data' or root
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

        // 2. Fetch enriched details from /members/{id} for rank and other info
        if (userId != null && userId.isNotEmpty && userId != '1') {
          try {
            final memberResponse = await _apiService.get(
              '/members/$userId',
              requiresAuth: true,
            );

            if (memberResponse.statusCode == 200 || memberResponse.statusCode == 201) {
              final memberPayload = jsonDecode(memberResponse.body);
              if (memberPayload is Map<String, dynamic> && memberPayload.containsKey('data')) {
                final memberData = memberPayload['data'] as Map<String, dynamic>;
                
                // Merge member data into profile data, prioritizing member data for rank
                // but keeping profile data for fields like bio if missing in memberData
                memberData.forEach((key, value) {
                  if (value != null) {
                    profileData[key] = value;
                  }
                });
              }
            }
          } catch (e) {
            // Silently fail enriched fetch and return basic profile
            print('Enriched profile fetch failed: $e');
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
    required List<String> skills,
    required List<String> interests,
    String? linkedin,
    String? facebook,
    String? instagram,
    String? website,
    String? profilePhotoId,
    String? coverPhotoId,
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
        'skills': skills,
        'interests': interests,
        'social_links': {
          if (linkedin != null && linkedin.isNotEmpty) 'linkedin': linkedin,
          if (facebook != null && facebook.isNotEmpty) 'facebook': facebook,
          if (instagram != null && instagram.isNotEmpty) 'instagram': instagram,
          if (website != null && website.isNotEmpty) 'website': website,
        },
        // Add profile photo ID if provided
        if (profilePhotoId != null && profilePhotoId.isNotEmpty) 
          'profile_photo_id': profilePhotoId,
        // Add cover photo ID if provided
        if (coverPhotoId != null && coverPhotoId.isNotEmpty) 
          'cover_photo_id': coverPhotoId,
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
    try {
      // Get token to verify user is authenticated
      final token = await _authStorage.getToken();
      if (token == null || token.isEmpty) {
        return {
          'success': false,
          'message': 'User not authenticated. Please login again.',
        };
      }

      // Create multipart request to /files/upload
      final uri = Uri.parse('$baseUrl/files/upload');
      final request = http.MultipartRequest('POST', uri);

      // Add authorization header
      request.headers['Authorization'] = 'Bearer $token';
      request.headers['Accept'] = 'application/json';
      // Don't set Content-Type for multipart - it will be set automatically with boundary

      // Read file bytes
      final fileBytes = await file.readAsBytes();
      final fileName = file.path.split('/').last;
      
      // Determine field name and content type based on file type
      final fileExtension = fileName.split('.').last.toLowerCase();
      final isVideo = ['mp4', 'mov', 'avi', 'mkv', 'webm'].contains(fileExtension);
      
      // API expects 'file' as the field name
      final fieldName = 'file';
      
      // Determine content type
      String? contentType;
      if (isVideo) {
        contentType = 'video/$fileExtension';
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
      }

      // Create multipart file
      final multipartFile = http.MultipartFile.fromBytes(
        fieldName,
        fileBytes,
        filename: fileName,
        contentType: http.MediaType.parse(contentType),
      );
      
      request.files.add(multipartFile);

      // Debug: Print request details
      print('Uploading file to: $uri');
      print('Field name: $fieldName');
      print('File name: $fileName');
      print('File size: ${fileBytes.length} bytes');
      print('Content-Type: $contentType');

      // Send request
      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);

      // Debug: Print response
      print('Response status: ${response.statusCode}');
      print('Response body: ${response.body}');

      if (response.statusCode == 200 || response.statusCode == 201) {
        final responseBody = response.body;
        final data = jsonDecode(responseBody);
        
        // Extract file ID from response - API returns 'id' directly in the response
        String? fileId;
        try {
          if (data is Map<String, dynamic>) {
            // The API returns 'id' directly at the root level
            fileId = data['id']?.toString();
            
            // Fallback to other possible structures if needed
            fileId ??= data['file_id']?.toString();
            if (fileId == null) {
              final fileData = data['file'] as Map<String, dynamic>?;
              fileId = fileData?['id']?.toString();
            }
            if (fileId == null) {
              final dataField = data['data'] as Map<String, dynamic>?;
              fileId = dataField?['id']?.toString();
              fileId ??= dataField?['file_id']?.toString();
            }
          }
        } catch (e) {
          print('Error extracting file ID: $e');
        }

        if (fileId == null) {
          return {
            'success': false,
            'message': 'Upload successful but could not extract file ID from response',
          };
        }

        // Debug: Print extracted ID
        print('Extracted file ID: $fileId');

        return {
          'success': true,
          'data': data,
          'file_id': fileId,
          'message': 'File uploaded successfully',
        };
      } else {
        // Log error response for debugging
        final errorBody = response.body;
        String errorMessage = 'Failed to upload file';
        try {
          final errorData = jsonDecode(errorBody);
          errorMessage = errorData['message'] ?? 
                        errorData['error'] ?? 
                        errorData['errors']?.toString() ?? 
                        'Failed to upload file';
        } catch (e) {
          errorMessage = 'Server error: ${response.statusCode}';
        }
        
        return {
          'success': false,
          'message': errorMessage,
        };
      }
    } catch (e) {
      return {
        'success': false,
        'message': 'Error uploading file: ${e.toString()}',
      };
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
}

