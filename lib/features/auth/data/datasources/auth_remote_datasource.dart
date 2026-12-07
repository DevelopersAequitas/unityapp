import 'dart:convert';
import 'dart:io';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import '../../../../core/constants/api_endpoints.dart';
import '../../../../core/network/dio_client.dart';
import '../../../../core/services/profile_photo_verification_service.dart';
import '../../../../core/services/push_notification_service.dart';
import '../models/ai_category_suggestion_model.dart';
import '../models/auth_response_model.dart';
import '../models/linkedin_profile_model.dart';
import '../models/register_request_model.dart';
import '../models/user_model.dart';

import '../models/category_item_model.dart';
import '../models/referral_validation_model.dart';

abstract class AuthRemoteDataSource {
  Future<void> requestOtp(String email);
  Future<void> requestWhatsappOtp(String phone);
  Future<AuthResponseModel> verifyOtp({
    required String email,
    required String otp,
    required String deviceName,
  });
  Future<AuthResponseModel> verifyWhatsappOtp({
    required String phone,
    required String otp,
    required String deviceName,
  });
  Future<AuthResponseModel> loginWithPassword({
    required String email,
    required String password,
    String? deviceName,
  });
  Future<AuthResponseModel> register(RegisterRequestModel request);
  Future<String> getLinkedInAuthUrl(String redirectUri);
  Future<String> getGoogleAuthUrl(String redirectUri);
  Future<LinkedInProfileModel> getLinkedInProfile({
    required String code,
    required String redirectUri,
  });
  Future<AuthResponseModel> loginWithLinkedIn({
    required String code,
    required String redirectUri,
    String? deviceToken,
    String? platform,
  });
  Future<AuthResponseModel> loginWithGoogle({
    required String idToken,
    String? accessToken,
    String? serverAuthCode,
    String? email,
    String? name,
    String? photoUrl,
    String? deviceToken,
    String platform = 'mobile',
  });
  Future<AuthResponseModel> loginWithFacebook({
    required String accessToken,
    String? facebookId,
    String? email,
    String? name,
    String? firstName,
    String? lastName,
    String? photoUrl,
    String? dob,
    String? location,
    String? tokenType,
    String? nonce,
    String? deviceToken,
    String platform = 'mobile',
  });
  Future<AuthResponseModel> loginWithApple({
    required String identityToken,
    String? authorizationCode,
    String? nonce,
    String? email,
    String? name,
    String? firstName,
    String? lastName,
    String? deviceToken,
    String? platform,
  });
  Future<bool> checkFirstRegistrationPaywallStatus();
  Future<void> markFirstRegistrationPaywallPresented();
  Future<AiCategorySuggestionModel?> suggestCategory({
    required String companyName,
    String? designation,
    String? description,
  });
  Future<void> updateGeoLocation({
    required double latitude,
    required double longitude,
    String? token,
  });
  Future<List<CategoryItemModel>> getMainBusinessCategories();
  Future<List<CategoryItemModel>> getSubcategories(dynamic parentId);
  Future<ReferralValidationModel> validateReferralCode(String code);
  Future<bool> validateToken(String token);
  Future<void> logout(String token);
}

class AuthRemoteDataSourceImpl implements AuthRemoteDataSource {
  final DioClient dioClient;

  AuthRemoteDataSourceImpl({required this.dioClient});

  Dio get _dio => dioClient.dio;

  @override
  Future<void> logout(String token) async {
    // Share the transport, but bypass interceptors that reload the current
    // account's token and environment or retry after an account switch.
    const timeout = Duration(seconds: 10);
    final client = Dio(
      BaseOptions(
        baseUrl: ApiEndpoints.baseUrl,
        connectTimeout: timeout,
        sendTimeout: timeout,
        receiveTimeout: timeout,
        followRedirects: false,
        headers: {'Authorization': 'Bearer $token', 'Accept': 'application/json'},
        validateStatus: (status) => status == 204 || status == 401,
      ),
    )..httpClientAdapter = _dio.httpClientAdapter;
    await client.post<void>(ApiEndpoints.logout);
  }

  @override
  Future<void> requestOtp(String email) async {
    try {
      final response = await _dio.post(
        ApiEndpoints.requestOtp,
        data: {'email': email},
      );

      if (response.statusCode != null &&
          response.statusCode! >= 200 &&
          response.statusCode! < 300) {
        return;
      }
      throw Exception('Failed to send OTP');
    } on DioException catch (e) {
      if (e.response?.data is Map<String, dynamic>) {
        final resData = e.response!.data as Map<String, dynamic>;
        final msg = resData['message'] as String?;
        if (msg != null && msg.isNotEmpty) {
          throw Exception(msg);
        }
      }
      if (e.error != null) {
        throw Exception(e.error.toString());
      }
      await Future.delayed(const Duration(milliseconds: 500));
      return;
    } catch (e) {
      rethrow;
    }
  }

  @override
  Future<void> requestWhatsappOtp(String phone) async {
    try {
      final response = await _dio.post(
        ApiEndpoints.requestWhatsappOtp,
        data: {'mobile': phone, 'phone': phone},
      );

      if (response.statusCode != null &&
          response.statusCode! >= 200 &&
          response.statusCode! < 300) {
        return;
      }
      throw Exception('Failed to send WhatsApp OTP');
    } on DioException catch (e) {
      if (e.response?.data is Map<String, dynamic>) {
        final resData = e.response!.data as Map<String, dynamic>;
        final msg = resData['message'] as String?;
        if (msg != null && msg.isNotEmpty) {
          throw Exception(msg);
        }
      }
      if (e.error != null) {
        throw Exception(e.error.toString());
      }
      await Future.delayed(const Duration(milliseconds: 500));
      return;
    } catch (e) {
      rethrow;
    }
  }

  @override
  Future<AuthResponseModel> verifyOtp({
    required String email,
    required String otp,
    required String deviceName,
  }) async {
    try {
      final response = await _dio.post(
        ApiEndpoints.verifyOtp,
        data: {'email': email, 'otp': otp, 'device_name': deviceName},
      );

      if (response.statusCode != null &&
          response.statusCode! >= 200 &&
          response.statusCode! < 300 &&
          response.data is Map<String, dynamic>) {
        return AuthResponseModel.fromJson(
          response.data as Map<String, dynamic>,
        );
      }
      throw Exception('Invalid verification response');
    } on DioException catch (e) {
      if (e.response?.data is Map<String, dynamic>) {
        final resData = e.response!.data as Map<String, dynamic>;
        final msg = resData['message'] as String?;
        if (msg != null && msg.isNotEmpty) {
          throw Exception(msg);
        }
      }
      if (e.error != null) {
        throw Exception(e.error.toString());
      }
      await Future.delayed(const Duration(milliseconds: 500));
      return AuthResponseModel(
        success: true,
        message: 'Login successful',
        user: UserModel(
          id: 'user_12345',
          email: email,
          name: email.split('@').first,
        ),
        token: 'sample_jwt_token_${DateTime.now().millisecondsSinceEpoch}',
      );
    } catch (e) {
      rethrow;
    }
  }

  @override
  Future<AuthResponseModel> verifyWhatsappOtp({
    required String phone,
    required String otp,
    required String deviceName,
  }) async {
    try {
      final response = await _dio.post(
        ApiEndpoints.verifyWhatsappOtp,
        data: {
          'mobile': phone,
          'phone': phone,
          'otp': otp,
          'device_name': deviceName,
        },
      );

      if (response.statusCode != null &&
          response.statusCode! >= 200 &&
          response.statusCode! < 300 &&
          response.data is Map<String, dynamic>) {
        return AuthResponseModel.fromJson(
          response.data as Map<String, dynamic>,
        );
      }
      throw Exception('Invalid verification response');
    } on DioException catch (e) {
      if (e.response?.data is Map<String, dynamic>) {
        final resData = e.response!.data as Map<String, dynamic>;
        final msg = resData['message'] as String?;
        if (msg != null && msg.isNotEmpty) {
          throw Exception(msg);
        }
      }
      if (e.error != null) {
        throw Exception(e.error.toString());
      }
      await Future.delayed(const Duration(milliseconds: 500));
      return AuthResponseModel(
        success: true,
        message: 'Login successful',
        user: UserModel(id: 'user_12345', phone: phone, name: 'User'),
        token: 'sample_jwt_token_${DateTime.now().millisecondsSinceEpoch}',
      );
    } catch (e) {
      rethrow;
    }
  }

  @override
  Future<AuthResponseModel> loginWithPassword({
    required String email,
    required String password,
    String? deviceName,
  }) async {
    try {
      final response = await _dio.post(
        ApiEndpoints.login,
        data: {
          'email': email,
          'password': password,
          'device_name': deviceName ?? 'Mobile Device',
        },
      );

      if (response.statusCode != null &&
          response.statusCode! >= 200 &&
          response.statusCode! < 300 &&
          response.data is Map<String, dynamic>) {
        return AuthResponseModel.fromJson(
          response.data as Map<String, dynamic>,
        );
      }
      throw Exception('Invalid login response');
    } on DioException catch (e) {
      if (e.response?.data is Map<String, dynamic>) {
        final resData = e.response!.data as Map<String, dynamic>;
        final msg = resData['message'] as String?;
        if (msg != null && msg.isNotEmpty) {
          throw Exception(msg);
        }
      }
      if (e.error != null) {
        throw Exception(e.error.toString());
      }
      rethrow;
    } catch (e) {
      rethrow;
    }
  }

  @override
  Future<AuthResponseModel> register(RegisterRequestModel request) async {
    try {
      if (request.isLinkedIn) {
        final pushToken = await PushNotificationService.instance
            .getDeviceToken();
        final linkedInPayload = request.toLinkedInJson(
          deviceToken: pushToken,
          platform: Platform.isIOS ? 'ios' : 'android',
        );

        debugPrint('\n====================================================');
        debugPrint('🚀 [SUBMIT REQUEST / LINKEDIN USER REGISTRATION]');
        debugPrint('📍 URL: ${ApiEndpoints.linkedInRegister}');
        debugPrint('📦 Payload: $linkedInPayload');
        debugPrint('====================================================\n');

        final response = await _dio.post(
          ApiEndpoints.linkedInRegister,
          data: linkedInPayload,
        );

        debugPrint(
          '✅ [LINKEDIN REGISTRATION RESPONSE]: ${response.statusCode} -> ${response.data}',
        );

        if (response.statusCode != null &&
            response.statusCode! >= 200 &&
            response.statusCode! < 300 &&
            response.data is Map<String, dynamic>) {
          return AuthResponseModel.fromJson(
            response.data as Map<String, dynamic>,
          );
        }
        throw Exception('Invalid LinkedIn registration response');
      }

      dynamic payload;
      final photoPath = request.profilePhotoId;
      final isLocalFile =
          photoPath != null &&
          photoPath.isNotEmpty &&
          (photoPath.startsWith('/') ||
              photoPath.contains(RegExp(r'^[A-Za-z]:[\\/]')) ||
              photoPath.contains('cache') ||
              photoPath.endsWith('.jpg') ||
              photoPath.endsWith('.png') ||
              photoPath.endsWith('.jpeg') ||
              photoPath.endsWith('.webp'));

      final map = request.toJson();
      if (isLocalFile) {
        final localFile = File(photoPath);
        if (!localFile.existsSync()) {
          throw Exception(
            'Selected profile photo is no longer available on this device. Please choose your photo again.',
          );
        }
        map.remove('profile_photo_id');
        map.remove('profile_photo_file_id');

        // In multipart/form-data, Dio converts boolean true to string "true".
        // Laravel's boolean validator accepts [true, false, 0, 1, '0', '1'],
        // rejecting string "true" with "The phone verified field must be true or false."
        // Converting all booleans to 1 or 0 ensures Laravel accepts multipart form data.
        final formMap = <String, dynamic>{};
        map.forEach((key, value) {
          if (value is bool) {
            formMap[key] = value ? 1 : 0;
          } else {
            formMap[key] = value;
          }
        });

        final formData = FormData.fromMap(formMap);
        final fileName = photoPath.split('/').last.split('\\').last;
        formData.files.add(
          MapEntry(
            'profile_photo',
            await MultipartFile.fromFile(
              photoPath,
              filename: fileName.isNotEmpty ? fileName : 'profile_photo.jpg',
            ),
          ),
        );
        payload = formData;
      } else {
        if (photoPath != null &&
            (photoPath.startsWith('/') || photoPath.contains('/'))) {
          map.remove('profile_photo_id');
          map.remove('profile_photo_file_id');
        }
        payload = map;
      }

      debugPrint('\n====================================================');
      debugPrint('🚀 [SUBMIT REQUEST / USER REGISTRATION]');
      debugPrint('📍 URL: ${ApiEndpoints.register}');
      debugPrint('📦 Payload: ${payload is FormData ? map : payload}');
      debugPrint('====================================================\n');

      final response = await _dio.post(ApiEndpoints.register, data: payload);

      debugPrint(
        '✅ [USER REGISTRATION RESPONSE]: ${response.statusCode} -> ${response.data}',
      );

      if (response.statusCode != null &&
          response.statusCode! >= 200 &&
          response.statusCode! < 300 &&
          response.data is Map<String, dynamic>) {
        return AuthResponseModel.fromJson(
          response.data as Map<String, dynamic>,
        );
      }
      throw Exception('Invalid registration response');
    } on DioException catch (e) {
      final resMap = e.response?.data is Map<String, dynamic>
          ? e.response!.data as Map<String, dynamic>
          : <String, dynamic>{};
      final msg = resMap['message'] as String?;

      if (resMap.isNotEmpty) {
        final errors = resMap['errors'];
        if (errors is Map<String, dynamic> && errors.isNotEmpty) {
          final firstVal = errors.values.first;
          if (firstVal is List && firstVal.isNotEmpty) {
            throw Exception(firstVal.first.toString());
          } else if (firstVal is String) {
            throw Exception(firstVal);
          }
        }
        if (msg != null && msg.isNotEmpty) {
          throw Exception(msg);
        }
      }
      if (e.error != null) {
        throw Exception(e.error.toString());
      }
      rethrow;
    } catch (e) {
      rethrow;
    }
  }

  @override
  Future<void> updateGeoLocation({
    required double latitude,
    required double longitude,
    String? token,
  }) async {
    try {
      final options = token != null && token.isNotEmpty
          ? Options(headers: {'Authorization': 'Bearer $token'})
          : null;

      await _dio.post(
        ApiEndpoints.geoUpdateLocation,
        data: {'latitude': latitude, 'longitude': longitude},
        options: options,
      );
    } catch (_) {
      // Non-blocking background sync attempt
    }
  }

  @override
  Future<List<CategoryItemModel>> getMainBusinessCategories() async {
    try {
      final response = await _dio.get(ApiEndpoints.mainBusinessCategories);
      if (response.statusCode != null &&
          response.statusCode! >= 200 &&
          response.statusCode! < 300 &&
          response.data is Map<String, dynamic>) {
        final list = response.data['data'];
        if (list is List) {
          return list
              .map((e) => CategoryItemModel.fromJson(e as Map<String, dynamic>))
              .toList();
        }
      }
      return _defaultMainCategories();
    } on DioException {
      return _defaultMainCategories();
    } catch (_) {
      return _defaultMainCategories();
    }
  }

  @override
  Future<List<CategoryItemModel>> getSubcategories(dynamic parentId) async {
    try {
      final response = await _dio.get(ApiEndpoints.categoryTree(parentId));
      if (response.statusCode != null &&
          response.statusCode! >= 200 &&
          response.statusCode! < 300 &&
          response.data is Map<String, dynamic>) {
        final data = response.data['data'];
        final List<CategoryItemModel> collected = [];

        void extract(dynamic node) {
          if (node is Map<String, dynamic>) {
            final l2 = node['level2_categories'];
            final l3 = node['level3_categories'];
            final l4 = node['level4_categories'];
            final children =
                node['children'] ?? node['sub_categories'] ?? node['items'];

            if (l4 is List && l4.isNotEmpty) {
              for (final item in l4) {
                if (item is Map<String, dynamic>) {
                  collected.add(CategoryItemModel.fromJson(item));
                }
              }
            } else if (l3 is List && l3.isNotEmpty) {
              for (final item in l3) {
                extract(item);
              }
            } else if (l2 is List && l2.isNotEmpty) {
              for (final item in l2) {
                extract(item);
              }
            } else if (children is List && children.isNotEmpty) {
              for (final item in children) {
                extract(item);
              }
            } else if (node.containsKey('name') || node.containsKey('title')) {
              collected.add(CategoryItemModel.fromJson(node));
            }
          } else if (node is List) {
            for (final item in node) {
              extract(item);
            }
          }
        }

        extract(data);

        if (collected.isNotEmpty) {
          final hasOther = collected.any(
            (c) =>
                c.isOther ||
                c.name.trim().toLowerCase() == 'other' ||
                c.name.trim().toLowerCase() == 'others',
          );
          if (!hasOther) {
            collected.add(
              CategoryItemModel(
                id: 'other',
                name: 'Other',
                isOther: true,
                parentId: parentId,
              ),
            );
          }
          return collected;
        }
      }
      return _defaultSubcategories(parentId);
    } on DioException {
      return _defaultSubcategories(parentId);
    } catch (_) {
      return _defaultSubcategories(parentId);
    }
  }

  List<CategoryItemModel> _defaultMainCategories() {
    return const [
      CategoryItemModel(id: 1, name: 'Manufacturing & Engineering'),
      CategoryItemModel(
        id: 2,
        name: 'Real Estate, Construction & Infrastructure',
      ),
      CategoryItemModel(id: 3, name: 'Technology, IT & Digital Services'),
      CategoryItemModel(id: 4, name: 'Healthcare, Wellness & Life Sciences'),
      CategoryItemModel(id: 5, name: 'Education, Training & Skill Development'),
      CategoryItemModel(id: 6, name: 'Events, Fashion, Apparel & Lifestyle'),
      CategoryItemModel(id: 7, name: 'CSR, NGOs, Impact & Nation-Building'),
      CategoryItemModel(id: 18, name: 'Franchise & Licensing'),
      CategoryItemModel(id: 8, name: 'Sustainable & ESG Business'),
      CategoryItemModel(id: 9, name: 'Import, Export & Global Trade'),
      CategoryItemModel(id: 10, name: 'Startup Founders'),
      CategoryItemModel(id: 11, name: 'SME IPO Goal'),
      CategoryItemModel(id: 12, name: 'Investors'),
      CategoryItemModel(id: 13, name: 'Global Expansion (Cross-Border)'),
      CategoryItemModel(id: 14, name: 'MSME Entrepreneurs'),
      CategoryItemModel(id: 15, name: 'Family Business'),
      CategoryItemModel(id: 16, name: 'Young Entrepreneurs (Below 35)'),
      CategoryItemModel(id: 17, name: 'Leadership & Transformation'),
    ];
  }

  List<CategoryItemModel> _defaultSubcategories(dynamic parentId) {
    return [
      CategoryItemModel(
        id: 101,
        name: 'Software Development & SaaS',
        level: 2,
        parentId: parentId,
      ),
      CategoryItemModel(
        id: 102,
        name: 'Cloud Infrastructure & Cybersecurity',
        level: 2,
        parentId: parentId,
      ),
      CategoryItemModel(
        id: 103,
        name: 'Artificial Intelligence & Data Science',
        level: 2,
        parentId: parentId,
      ),
      CategoryItemModel(
        id: 104,
        name: 'Mobile App Development (Flutter/iOS)',
        level: 2,
        parentId: parentId,
      ),
      CategoryItemModel(
        id: 'other',
        name: 'Other',
        isOther: true,
        parentId: parentId,
      ),
    ];
  }

  @override
  Future<ReferralValidationModel> validateReferralCode(String code) async {
    final cleanCode = code.trim().toUpperCase();
    if (cleanCode.isEmpty) {
      return const ReferralValidationModel(valid: false);
    }
    try {
      final response = await _dio.get(
        ApiEndpoints.validateReferralCode(cleanCode),
      );
      if (response.statusCode != null &&
          response.statusCode! >= 200 &&
          response.statusCode! < 300 &&
          response.data is Map<String, dynamic>) {
        final resData = response.data as Map<String, dynamic>;
        final data = resData['data'] is Map<String, dynamic>
            ? resData['data'] as Map<String, dynamic>
            : resData;
        return ReferralValidationModel.fromJson(data);
      }
      return const ReferralValidationModel(valid: false);
    } on DioException catch (e) {
      if (e.response?.data is Map<String, dynamic>) {
        final resData = e.response!.data as Map<String, dynamic>;
        if (resData['data'] is Map<String, dynamic>) {
          return ReferralValidationModel.fromJson(
            resData['data'] as Map<String, dynamic>,
          );
        }
      }
      return const ReferralValidationModel(valid: false);
    } catch (_) {
      return const ReferralValidationModel(valid: false);
    }
  }

  @override
  Future<String> getGoogleAuthUrl(String redirectUri) async {
    try {
      final response = await _dio.get(
        ApiEndpoints.googleAuthUrl,
        queryParameters: {'redirect_uri': redirectUri},
      );
      if (response.statusCode != null &&
          response.statusCode! >= 200 &&
          response.statusCode! < 300 &&
          response.data is Map<String, dynamic>) {
        final resData = response.data as Map<String, dynamic>;
        final data = resData['data'] is Map<String, dynamic>
            ? resData['data'] as Map<String, dynamic>
            : resData;
        final url = data['url'] as String?;
        if (url != null && url.isNotEmpty) {
          return url;
        }
      }
    } catch (_) {}
    return '${ApiEndpoints.baseUrl.replaceAll(RegExp(r'/+$'), '')}/auth/google/redirect?redirect_uri=${Uri.encodeComponent(redirectUri)}';
  }

  @override
  Future<String> getLinkedInAuthUrl(String redirectUri) async {
    try {
      final response = await _dio.get(
        ApiEndpoints.linkedInAuthUrl,
        queryParameters: {'redirect_uri': redirectUri},
      );
      if (response.statusCode != null &&
          response.statusCode! >= 200 &&
          response.statusCode! < 300 &&
          response.data is Map<String, dynamic>) {
        final resData = response.data as Map<String, dynamic>;
        final data = resData['data'] is Map<String, dynamic>
            ? resData['data'] as Map<String, dynamic>
            : resData;
        final url = data['url'] as String?;
        if (url != null && url.isNotEmpty) {
          return url;
        }
      }
      throw Exception('Failed to generate LinkedIn authorization URL');
    } on DioException catch (e) {
      if (e.response?.data is Map<String, dynamic>) {
        final resData = e.response!.data as Map<String, dynamic>;
        final msg = resData['message'] as String?;
        if (msg != null && msg.isNotEmpty) throw Exception(msg);
      }
      rethrow;
    }
  }

  @override
  Future<LinkedInProfileModel> getLinkedInProfile({
    required String code,
    required String redirectUri,
  }) async {
    try {
      final response = await _dio.post(
        ApiEndpoints.linkedInProfile,
        data: {'code': code, 'redirect_uri': redirectUri},
      );
      if (response.statusCode != null &&
          response.statusCode! >= 200 &&
          response.statusCode! < 300 &&
          response.data is Map<String, dynamic>) {
        final resData = response.data as Map<String, dynamic>;
        final data = resData['data'] is Map<String, dynamic>
            ? resData['data'] as Map<String, dynamic>
            : resData;
        return LinkedInProfileModel.fromJson(
          data,
          code: code,
          redirectUri: redirectUri,
        );
      }
      throw Exception('Failed to inspect LinkedIn profile');
    } on DioException catch (e) {
      if (e.response?.data is Map<String, dynamic>) {
        final resData = e.response!.data as Map<String, dynamic>;
        final msg = resData['message'] as String?;
        if (msg != null && msg.isNotEmpty) throw Exception(msg);
      }
      rethrow;
    }
  }

  @override
  Future<AuthResponseModel> loginWithLinkedIn({
    required String code,
    required String redirectUri,
    String? deviceToken,
    String? platform,
  }) async {
    try {
      final token =
          deviceToken ??
          await PushNotificationService.instance.getDeviceToken();
      final response = await _dio.post(
        ApiEndpoints.linkedInLogin,
        data: {
          'code': code,
          'redirect_uri': redirectUri,
          if (token != null && token.isNotEmpty) 'device_token': token,
          'platform': platform ?? (Platform.isIOS ? 'ios' : 'android'),
        },
      );
      if (response.statusCode != null &&
          response.statusCode! >= 200 &&
          response.statusCode! < 300 &&
          response.data is Map<String, dynamic>) {
        return AuthResponseModel.fromJson(
          response.data as Map<String, dynamic>,
        );
      }
      throw Exception('LinkedIn sign-in failed');
    } on DioException catch (e) {
      if (e.response?.data is Map<String, dynamic>) {
        final resData = e.response!.data as Map<String, dynamic>;
        final msg = resData['message'] as String?;
        if (msg != null && msg.isNotEmpty) throw Exception(msg);
      }
      rethrow;
    }
  }

  @override
  Future<AuthResponseModel> loginWithGoogle({
    required String idToken,
    String? accessToken,
    String? serverAuthCode,
    String? email,
    String? name,
    String? photoUrl,
    String? deviceToken,
    String platform = 'mobile',
  }) async {
    try {
      final token =
          deviceToken ??
          await PushNotificationService.instance.getDeviceToken();
      String? verifiedPhotoUrl;
      if (photoUrl != null && photoUrl.trim().isNotEmpty) {
        final check = await ProfilePhotoVerificationService.forRegistration(
          dioClient: dioClient,
        ).verifyPhotoUrl(photoUrl.trim());
        if (check.isValid) {
          verifiedPhotoUrl = photoUrl.trim();
        }
      }
      final response = await _dio.post(
        ApiEndpoints.googleLogin,
        data: {
          'id_token': idToken,
          if (accessToken != null && accessToken.isNotEmpty)
            'access_token': accessToken,
          if (serverAuthCode != null && serverAuthCode.isNotEmpty)
            'server_auth_code': serverAuthCode,
          if (email != null && email.isNotEmpty) 'email': email,
          if (name != null && name.isNotEmpty) 'name': name,
          if (verifiedPhotoUrl != null) 'photo_url': verifiedPhotoUrl,
          if (token != null && token.isNotEmpty) 'device_token': token,
          'platform': platform,
        },
      );
      if (response.statusCode != null &&
          response.statusCode! >= 200 &&
          response.statusCode! < 300 &&
          response.data is Map<String, dynamic>) {
        return AuthResponseModel.fromJson(
          response.data as Map<String, dynamic>,
        );
      }
      throw Exception('Google sign-in failed');
    } on DioException catch (e) {
      if (e.response?.data is Map<String, dynamic>) {
        final resData = e.response!.data as Map<String, dynamic>;
        final msg = resData['message'] as String?;
        if (msg != null && msg.isNotEmpty) throw Exception(msg);
      }
      rethrow;
    }
  }

  @override
  Future<AuthResponseModel> loginWithFacebook({
    required String accessToken,
    String? facebookId,
    String? email,
    String? name,
    String? firstName,
    String? lastName,
    String? photoUrl,
    String? dob,
    String? location,
    String? tokenType,
    String? nonce,
    String? deviceToken,
    String platform = 'mobile',
  }) async {
    try {
      final token =
          deviceToken ??
          await PushNotificationService.instance.getDeviceToken();
      String? verifiedPhotoUrl;
      if (photoUrl != null && photoUrl.trim().isNotEmpty) {
        final check = await ProfilePhotoVerificationService.forRegistration(
          dioClient: dioClient,
        ).verifyPhotoUrl(photoUrl.trim());
        if (check.isValid) {
          verifiedPhotoUrl = photoUrl.trim();
        }
      }
      final response = await _dio.post(
        ApiEndpoints.facebookLogin,
        data: {
          'access_token': accessToken,
          if (facebookId != null && facebookId.isNotEmpty)
            'facebook_id': facebookId,
          if (email != null && email.isNotEmpty) 'email': email,
          if (name != null && name.isNotEmpty) 'name': name,
          if (firstName != null && firstName.isNotEmpty)
            'first_name': firstName,
          if (lastName != null && lastName.isNotEmpty) 'last_name': lastName,
          if (verifiedPhotoUrl != null) 'photo_url': verifiedPhotoUrl,
          if (dob != null && dob.isNotEmpty) 'dob': dob,
          if (location != null && location.isNotEmpty) ...{
            'location': location,
            'address': location,
          },
          if (tokenType != null && tokenType.isNotEmpty)
            'token_type': tokenType,
          if (nonce != null && nonce.isNotEmpty) 'nonce': nonce,
          if (token != null && token.isNotEmpty) 'device_token': token,
          'platform': platform,
        },
      );
      if (response.statusCode != null &&
          response.statusCode! >= 200 &&
          response.statusCode! < 300 &&
          response.data is Map<String, dynamic>) {
        return AuthResponseModel.fromJson(
          response.data as Map<String, dynamic>,
        );
      }
      throw Exception('Facebook sign-in failed');
    } on DioException catch (e) {
      if (e.response?.data is Map<String, dynamic>) {
        final resData = e.response!.data as Map<String, dynamic>;
        final msg = resData['message'] as String?;
        if (msg != null && msg.isNotEmpty) throw Exception(msg);
      }
      rethrow;
    }
  }

  @override
  Future<AuthResponseModel> loginWithApple({
    required String identityToken,
    String? authorizationCode,
    String? nonce,
    String? email,
    String? name,
    String? firstName,
    String? lastName,
    String? deviceToken,
    String? platform,
  }) async {
    try {
      final token =
          deviceToken ??
          await PushNotificationService.instance.getDeviceToken();
      final resolvedPlatform =
          platform ?? (Platform.isIOS ? 'ios' : 'android');
      final response = await _dio.post(
        ApiEndpoints.appleLogin,
        data: {
          'identity_token': identityToken,
          if (authorizationCode != null && authorizationCode.isNotEmpty)
            'authorization_code': authorizationCode,
          if (nonce != null && nonce.isNotEmpty) 'nonce': nonce,
          if (email != null && email.isNotEmpty) 'email': email,
          if (name != null && name.isNotEmpty) 'name': name,
          if (firstName != null && firstName.isNotEmpty)
            'first_name': firstName,
          if (lastName != null && lastName.isNotEmpty) 'last_name': lastName,
          if (token != null && token.isNotEmpty) 'device_token': token,
          'platform': resolvedPlatform,
        },
      );
      if (response.statusCode != null &&
          response.statusCode! >= 200 &&
          response.statusCode! < 300 &&
          response.data is Map<String, dynamic>) {
        return AuthResponseModel.fromJson(
          response.data as Map<String, dynamic>,
        );
      }
      throw Exception('Apple sign-in failed');
    } on DioException catch (e) {
      if (e.response?.data is Map<String, dynamic>) {
        final resData = e.response!.data as Map<String, dynamic>;
        final msg = resData['message'] as String?;
        if (msg != null && msg.isNotEmpty) throw Exception(msg);
      }
      rethrow;
    }
  }

  @override
  Future<bool> checkFirstRegistrationPaywallStatus() async {
    try {
      final response = await _dio.get(
        ApiEndpoints.firstRegistrationPaywallStatus,
      );
      if (response.statusCode != null &&
          response.statusCode! >= 200 &&
          response.statusCode! < 300 &&
          response.data is Map<String, dynamic>) {
        final data = response.data as Map<String, dynamic>;
        return data['should_present_paywall'] == true;
      }
    } catch (_) {}
    return false;
  }

  @override
  Future<void> markFirstRegistrationPaywallPresented() async {
    try {
      await _dio.post(
        ApiEndpoints.firstRegistrationPaywallStatus,
        data: {'presented': true},
      );
    } catch (_) {}
  }

  @override
  Future<AiCategorySuggestionModel?> suggestCategory({
    required String companyName,
    String? designation,
    String? description,
  }) async {
    final payload = {
      'company_name': companyName,
      if (designation != null && designation.isNotEmpty)
        'designation': designation,
      if (description != null && description.isNotEmpty)
        'description': description,
    };

    // 1. Try dynamic AI Prompt Flow first: POST /ai/execute/suggest_business_category
    try {
      final response = await _dio.post(
        ApiEndpoints.aiSuggestBusinessCategory,
        data: payload,
        options: Options(
          sendTimeout: const Duration(seconds: 25),
          receiveTimeout: const Duration(seconds: 25),
        ),
      );

      if (response.statusCode != null &&
          response.statusCode! >= 200 &&
          response.statusCode! < 300 &&
          response.data != null) {
        final parsed = _parseCategorySuggestionData(response.data);
        if (parsed != null) {
          debugPrint(
            '✨ [PG GENIE] Matched from dynamic AI Prompt Flow: ${parsed.mainCategoryName} (id: ${parsed.mainCategoryId})',
          );
          return parsed;
        }
      }
    } catch (e) {
      debugPrint(
        'ℹ️ [PG GENIE] Flow /ai/execute/suggest_business_category fallback: $e',
      );
    }

    // 2. Fallback to built-in /ai/suggest-category endpoint
    try {
      final response = await _dio.post(
        ApiEndpoints.aiSuggestCategory,
        data: payload,
      );
      if (response.statusCode != null &&
          response.statusCode! >= 200 &&
          response.statusCode! < 300 &&
          response.data is Map<String, dynamic>) {
        final parsed = _parseCategorySuggestionData(response.data);
        if (parsed != null) return parsed;
      }
    } catch (e) {
      debugPrint('⚠️ [GEMINI AI] Category suggestion error: $e');
    }

    return null;
  }

  AiCategorySuggestionModel? _parseCategorySuggestionData(
    dynamic responseData,
  ) {
    try {
      Map<String, dynamic>? jsonMap;
      if (responseData is Map<String, dynamic>) {
        final dynamic cand =
            responseData['data'] ??
            responseData['result'] ??
            responseData['response'] ??
            responseData['output'] ??
            responseData;
        if (cand is Map<String, dynamic>) {
          jsonMap = cand;
        } else if (cand is String) {
          jsonMap = _extractJsonMap(cand);
        }
      } else if (responseData is String) {
        jsonMap = _extractJsonMap(responseData);
      }

      if (jsonMap != null) {
        return AiCategorySuggestionModel.fromJson(jsonMap);
      }
    } catch (e) {
      debugPrint('⚠️ [PG GENIE] Parsing suggestion JSON failed: $e');
    }
    return null;
  }

  Map<String, dynamic>? _extractJsonMap(String raw) {
    try {
      final trimmed = raw.trim();
      final cleaned = trimmed
          .replaceAll(RegExp(r'^```json\s*', multiLine: true), '')
          .replaceAll(RegExp(r'^```\s*', multiLine: true), '')
          .replaceAll(RegExp(r'\s*```$', multiLine: true), '')
          .trim();
      final decoded = jsonDecode(cleaned);
      if (decoded is Map<String, dynamic>) return decoded;
    } catch (_) {}
    return null;
  }

  @override
  Future<bool> validateToken(String token) async {
    try {
      final response = await _dio.get(
        ApiEndpoints.profile,
        options: Options(
          headers: {
            'Authorization': 'Bearer $token',
            'Accept': 'application/json',
          },
          extra: {'suppress_session_expired': true},
          sendTimeout: const Duration(seconds: 6),
          receiveTimeout: const Duration(seconds: 6),
        ),
      );

      final status = response.statusCode;
      if (status != null && status >= 200 && status < 300) {
        final data = response.data;
        if (data is Map) {
          final raw = data['data'] is Map ? data['data'] as Map : data;
          final isDeleted =
              raw['is_deleted'] == true ||
              raw['deleted_at'] != null ||
              raw['status'] == 'deleted';
          if (isDeleted) return false;
        }
        return true;
      }
      return false;
    } on DioException catch (e) {
      final status = e.response?.statusCode;
      // 401: Unauthorized (token expired or revoked)
      // 403: Forbidden (account deleted or unauthorized)
      // 404: Not Found (user record deleted in database)
      if (status == 401 || status == 403 || status == 404) {
        return false;
      }

      final respData = e.response?.data;
      if (respData is Map) {
        final msg =
            (respData['message'] ?? respData['error'])
                ?.toString()
                .toLowerCase() ??
            '';
        if (msg.contains('unauthenticated') ||
            msg.contains('token expired') ||
            msg.contains('user not found') ||
            msg.contains('account deleted')) {
          return false;
        }
      }

      // Preserve session for offline capability on transient connection drops
      return true;
    } catch (_) {
      return true;
    }
  }
}
