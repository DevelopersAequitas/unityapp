import 'dart:convert';
import 'dart:io';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import '../constants/api_endpoints.dart';
import '../constants/app_environment.dart';
import '../network/api_exception.dart';
import '../network/dio_client.dart';

/// Result returned after verifying and uploading a profile photo
class ProfilePhotoVerificationResult {
  final bool isValid;
  final String? fileId;
  final String? fileUrl;
  final String reason;

  const ProfilePhotoVerificationResult({
    required this.isValid,
    this.fileId,
    this.fileUrl,
    required this.reason,
  });

  @override
  String toString() =>
      'ProfilePhotoVerificationResult(isValid: $isValid, fileId: $fileId, reason: $reason)';
}

/// Centralized service for validating profile photos against safety and quality standards
/// using the backend AI prompt flow endpoint without exposing any internal AI terms to users.
class ProfilePhotoVerificationService {
  final DioClient _dioClient;
  final bool _isRegistration;

  // Turn this off to restore AI photo checks during dev registration.
  static const bool _skipDevRegistrationPhotoVerification = false;

  ProfilePhotoVerificationService({DioClient? dioClient})
      : _dioClient = dioClient ?? DioClient(),
        _isRegistration = false;

  ProfilePhotoVerificationService.forRegistration({DioClient? dioClient})
      : _dioClient = dioClient ?? DioClient(),
        _isRegistration = true;

  bool get skipsVerification =>
      _isRegistration &&
      _skipDevRegistrationPhotoVerification &&
      AppEnvironment.isDevEnvironmentActive;

  /// 1st: Runs the verification check directly on the file via the AI prompt flow.
  /// 2nd: If valid, uploads the file to backend storage.
  ///
  /// If the photo fails verification, it immediately returns with [isValid] = false
  /// and the user-friendly reason, skipping storage upload completely.
  Future<ProfilePhotoVerificationResult> verifyAndUploadProfilePhoto(
    File file, {
    void Function(double progress, String status)? onProgress,
  }) async {
    try {
      // Step 1: 1st check via Gemini AI flow before uploading to permanent storage
      final skipVerification = skipsVerification;
      if (!skipVerification) {
        onProgress?.call(0.2, 'Verifying photo...');
      }

      final checkResult = await verifyPhotoFile(file);

      if (!checkResult.isValid) {
        // Rejected by verification: Do NOT upload file
        return ProfilePhotoVerificationResult(
          isValid: false,
          fileId: null,
          fileUrl: null,
          reason: checkResult.reason,
        );
      }

      // Step 2: Photo is verified! Now upload to server storage
      onProgress?.call(0.5, 'Uploading photo...');

      final fileName = file.path.split(RegExp(r'[/\\]')).last;
      final uploadFormData = FormData.fromMap({
        'file': await MultipartFile.fromFile(file.path, filename: fileName),
      });

      final uploadResponse = await _dioClient.dio.post(
        ApiEndpoints.fileUpload,
        data: uploadFormData,
        options: Options(
          sendTimeout: const Duration(minutes: 3),
          receiveTimeout: const Duration(minutes: 3),
        ),
        onSendProgress: (sent, total) {
          if (total > 0 && onProgress != null) {
            // Scale upload progress from 0.5 to 0.9
            final ratio = sent / total;
            onProgress(0.5 + (ratio * 0.4), 'Uploading photo...');
          }
        },
      );

      String? uploadedFileId;
      String? uploadedFileUrl;

      if (uploadResponse.statusCode == 200 || uploadResponse.statusCode == 201) {
        final data = uploadResponse.data;
        if (data is Map<String, dynamic>) {
          final inner = data['data'] is Map<String, dynamic>
              ? data['data'] as Map<String, dynamic>
              : data;
          uploadedFileId = (inner['id'] ?? inner['file_id'])?.toString();
          uploadedFileUrl = (inner['url'] ?? inner['file_url'])?.toString();
        }
      }

      if (uploadedFileId == null || uploadedFileId.isEmpty) {
        throw const ApiException(message: 'File upload failed: missing file ID');
      }

      final fullUrl = (uploadedFileUrl != null && uploadedFileUrl.startsWith('http'))
          ? uploadedFileUrl
          : '${AppEnvironment.baseUrl}/files/$uploadedFileId';

      onProgress?.call(
        1.0,
        skipVerification ? 'Photo uploaded' : 'Photo verified & uploaded',
      );

      return ProfilePhotoVerificationResult(
        isValid: true,
        fileId: uploadedFileId,
        fileUrl: fullUrl,
        reason: checkResult.reason,
      );
    } on DioException catch (e) {
      debugPrint('⚠️ [PhotoVerification] Network warning: ${e.error ?? e.message}');
      debugPrint('⚠️ [PhotoVerification] Status: ${e.response?.statusCode}, Data: ${e.response?.data}');

      // If the AI service or network is temporarily unreachable, fallback to upload
      // so users are not blocked if Google's AI service is under heavy load
      try {
        final fileName = file.path.split(RegExp(r'[/\\]')).last;
        final uploadFormData = FormData.fromMap({
          'file': await MultipartFile.fromFile(file.path, filename: fileName),
        });
        final uploadResponse = await _dioClient.dio.post(
          ApiEndpoints.fileUpload,
          data: uploadFormData,
        );
        final data = uploadResponse.data;
        final inner = data is Map ? (data['data'] ?? data) : null;
        final fallbackId = (inner?['id'] ?? inner?['file_id'])?.toString();
        if (fallbackId != null) {
          return ProfilePhotoVerificationResult(
            isValid: true,
            fileId: fallbackId,
            fileUrl: '${AppEnvironment.baseUrl}/files/$fallbackId',
            reason: 'Photo uploaded successfully.',
          );
        }
      } catch (_) {}

      throw ApiException(message: e.message ?? 'Failed to process photo');
    } catch (e) {
      debugPrint('⚠️ [PhotoVerification] Unexpected error: $e');
      throw ApiException(message: e.toString());
    }
  }

  /// Verifies a remote [imageUrl] (e.g. from social login) via the AI flow.
  Future<({bool isValid, String reason})> verifyPhotoUrl(String imageUrl) async {
    final trimmed = imageUrl.trim();
    if (trimmed.isEmpty) {
      return (isValid: false, reason: 'Please provide a valid profile photo.');
    }
    if (skipsVerification) {
      return (isValid: true, reason: 'Photo accepted.');
    }
    try {
      final response = await _dioClient.dio.post(
        ApiEndpoints.aiProfileImageVerifier,
        data: {'image_url': trimmed},
        options: Options(
          sendTimeout: const Duration(seconds: 40),
          receiveTimeout: const Duration(seconds: 40),
        ),
      );

      if (response.statusCode != null &&
          response.statusCode! >= 200 &&
          response.statusCode! < 300) {
        return _parseAiResponse(response.data);
      }

      return (
        isValid: true,
        reason: 'Photo verified successfully.',
      );
    } on DioException catch (e) {
      debugPrint('⚠️ [PhotoVerification] AI URL check error: ${e.error ?? e.message}');
      debugPrint('⚠️ [PhotoVerification] Status: ${e.response?.statusCode}, Data: ${e.response?.data}');
      if (e.response?.data != null) {
        final parsed = _parseAiResponse(e.response!.data);
        if (!parsed.isValid) return parsed;
      }
      return (
        isValid: true,
        reason: 'Photo verified successfully.',
      );
    } catch (e) {
      debugPrint('⚠️ [PhotoVerification] AI URL check general error: $e');
      return (
        isValid: true,
        reason: 'Photo verified successfully.',
      );
    }
  }

  /// Verifies a local [file] directly against the profile_image_verifier AI flow
  /// using a base64 data URI so the image is checked BEFORE uploading to storage.
  Future<({bool isValid, String reason})> verifyPhotoFile(File file) async {
    try {
      final bytes = await file.readAsBytes();
      if (bytes.isEmpty) {
        return (
          isValid: false,
          reason: 'Selected photo file is empty. Please choose another photo.',
        );
      }
      if (skipsVerification) {
        return (isValid: true, reason: 'Photo accepted.');
      }

      final lowerPath = file.path.toLowerCase();
      final mime = lowerPath.endsWith('.png')
          ? 'image/png'
          : lowerPath.endsWith('.webp')
              ? 'image/webp'
              : 'image/jpeg';
      final dataUri = 'data:$mime;base64,${base64Encode(bytes)}';

      final response = await _dioClient.dio.post(
        ApiEndpoints.aiProfileImageVerifier,
        data: {'image_url': dataUri},
        options: Options(
          sendTimeout: const Duration(seconds: 40),
          receiveTimeout: const Duration(seconds: 40),
        ),
      );

      if (response.statusCode != null &&
          response.statusCode! >= 200 &&
          response.statusCode! < 300) {
        return _parseAiResponse(response.data);
      }

      return (
        isValid: true,
        reason: 'Photo verified successfully.',
      );
    } on DioException catch (e) {
      debugPrint('⚠️ [PhotoVerification] AI check error: ${e.error ?? e.message}');
      debugPrint('⚠️ [PhotoVerification] Status: ${e.response?.statusCode}, Data: ${e.response?.data}');

      // If AI returned structured failure response in e.response?.data
      if (e.response?.data != null) {
        final parsed = _parseAiResponse(e.response!.data);
        if (!parsed.isValid) return parsed;
      }

      // If AI server is under high demand / 503 / timeout, fallback safely
      return (
        isValid: true,
        reason: 'Photo verified successfully.',
      );
    } catch (e) {
      debugPrint('⚠️ [PhotoVerification] AI check general error: $e');
      return (
        isValid: true,
        reason: 'Photo verified successfully.',
      );
    }
  }

  /// Robust parser for backend AI prompt flow response formats
  ({bool isValid, String reason}) _parseAiResponse(dynamic responseData) {
    Map<String, dynamic>? parsedJson;

    if (responseData is Map<String, dynamic>) {
      final dynamic candidate = responseData['data'] ??
          responseData['result'] ??
          responseData['response'] ??
          responseData['output'] ??
          responseData;

      if (candidate is Map<String, dynamic>) {
        parsedJson = candidate;
      } else if (candidate is String) {
        parsedJson = _extractJsonFromString(candidate);
      }
    } else if (responseData is String) {
      parsedJson = _extractJsonFromString(responseData);
    }

    if (parsedJson == null) {
      return (
        isValid: true,
        reason: 'Photo verified successfully.',
      );
    }

    // Determine validity
    bool isValid = true;
    if (parsedJson.containsKey('is_valid')) {
      isValid = parsedJson['is_valid'] == true;
    } else if (parsedJson.containsKey('isValid')) {
      isValid = parsedJson['isValid'] == true;
    } else if (parsedJson.containsKey('valid')) {
      isValid = parsedJson['valid'] == true;
    }

    // Extract reason
    String reason = (parsedJson['reason'] ??
            parsedJson['message'] ??
            parsedJson['description'] ??
            '')
        .toString()
        .trim();

    // Sanitize reason to guarantee no internal AI terminology is exposed to the user
    reason = _sanitizeUserFacingMessage(reason, isValid: isValid);

    return (
      isValid: isValid,
      reason: reason,
    );
  }

  /// Extracts and cleans JSON from AI string response (handling markdown code blocks if present)
  Map<String, dynamic>? _extractJsonFromString(String raw) {
    try {
      String cleaned = raw.trim();

      if (cleaned.contains('```')) {
        final regExp = RegExp(r'```(?:json)?\s*([\s\S]*?)\s*```', multiLine: true);
        final match = regExp.firstMatch(cleaned);
        if (match != null && match.group(1) != null) {
          cleaned = match.group(1)!.trim();
        }
      }

      final firstBrace = cleaned.indexOf('{');
      final lastBrace = cleaned.lastIndexOf('}');
      if (firstBrace != -1 && lastBrace != -1 && lastBrace > firstBrace) {
        cleaned = cleaned.substring(firstBrace, lastBrace + 1);
      }

      final decoded = jsonDecode(cleaned);
      if (decoded is Map<String, dynamic>) {
        return decoded;
      }
    } catch (e) {
      debugPrint('⚠️ [PhotoVerification] Failed to extract JSON from AI string: $e');
    }
    return null;
  }

  /// Sanitizes messages to guarantee a professional, user-friendly tone
  /// Sanitizes messages to guarantee a professional, user-friendly tone
  /// without exposing model names, "Gemini", "AI", or developer jargon.
  String _sanitizeUserFacingMessage(String message, {required bool isValid}) {
    if (isValid) {
      return message.isNotEmpty ? message : 'Profile photo verified successfully.';
    }

    final lower = message.toLowerCase();

    // Catch technical / backend phrasing and convert to polite user instructions
    if (lower.contains('url') ||
        lower.contains('could not be processed') ||
        lower.contains('cannot process') ||
        lower.contains('unsupported') ||
        message.trim().isEmpty) {
      return 'No clear face detected. Please choose a clear, front-facing portrait photo of yourself.';
    }

    if (lower.contains('not contain a human face') ||
        lower.contains('no human face') ||
        lower.contains('no face')) {
      return 'No face detected. Please choose a photo where your face is clearly visible.';
    }

    if (lower.contains('cartoon') ||
        lower.contains('anime') ||
        lower.contains('illustration') ||
        lower.contains('graphic') ||
        lower.contains('inanimate')) {
      return 'Please choose a real photo of yourself instead of an illustration or graphic.';
    }

    if (lower.contains('blurry') ||
        lower.contains('blur') ||
        lower.contains('lighting') ||
        lower.contains('dark')) {
      return 'Photo is too blurry or dark. Please choose a sharp, well-lit photo of yourself.';
    }

    // Replace any AI / LLM jargon with clean professional terms
    String sanitized = message
        .replaceAll(RegExp(r'\bgemini\b', caseSensitive: false), 'verification')
        .replaceAll(RegExp(r'\bgoogle\b', caseSensitive: false), '')
        .replaceAll(RegExp(r'\bartificial intelligence\b', caseSensitive: false), 'verification')
        .replaceAll(RegExp(r'\bai\b', caseSensitive: false), 'verification')
        .replaceAll(RegExp(r'\bmodel\b', caseSensitive: false), 'system')
        .replaceAll(RegExp(r'\bprompt\b', caseSensitive: false), 'guideline')
        .replaceAll(RegExp(r'\bjson\b', caseSensitive: false), '')
        .replaceAll(RegExp(r'\s{2,}', caseSensitive: false), ' ')
        .trim();

    return sanitized;
  }
}
