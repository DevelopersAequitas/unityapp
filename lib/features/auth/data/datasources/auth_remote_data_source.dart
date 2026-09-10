import 'dart:convert';
import 'package:unity/services/api_service.dart';
import 'package:unity/features/auth/domain/entities/register_params.dart';
import 'package:unity/features/auth/data/models/register_request_model.dart';
import 'package:unity/features/auth/data/models/category_model.dart';
import 'package:unity/services/auth_storage.dart';
import 'package:unity/utils/token_helper.dart';
import 'package:unity/core/constants/api_endpoints.dart';

abstract class AuthRemoteDataSource {
  Future<bool> register(RegisterParams params);
  Future<Map<String, dynamic>> validatePersonalInfo({
    required String email,
    required String phone,
  });
  Future<List<CategoryModel>> getMainCategories();
  Future<List<CategoryModel>> getSubCategories(int mainCategoryId);
}

class AuthRemoteDataSourceImpl implements AuthRemoteDataSource {
  final ApiService apiService;
  final AuthStorage authStorage = AuthStorage();

  AuthRemoteDataSourceImpl(this.apiService);

  @override
  Future<Map<String, dynamic>> validatePersonalInfo({
    required String email,
    required String phone,
  }) async {
    final trimmedEmail = email.trim();
    final trimmedPhone = phone.trim();

    bool emailAvailable = true;
    bool phoneAvailable = true;
    String? emailMessage;
    String? phoneMessage;

    // Send validation probe to registration endpoint.
    // Omitting first_name forces Laravel to validate uniqueness rules without creating an account.
    final response = await apiService.post(
      ApiEndpoints.register,
      body: {
        'email': trimmedEmail,
        'phone': trimmedPhone,
      },
      requiresAuth: false,
    );

    if (response.statusCode == 422) {
      try {
        final data = jsonDecode(response.body);
        if (data is Map<String, dynamic> && data['errors'] is Map) {
          final errors = data['errors'] as Map<String, dynamic>;

          if (errors.containsKey('email')) {
            final errList = errors['email'];
            final errStr =
                (errList is List ? errList.first : errList).toString();
            final lower = errStr.toLowerCase();
            if (lower.contains('taken') ||
                lower.contains('already') ||
                lower.contains('registered') ||
                lower.contains('exists')) {
              emailAvailable = false;
              emailMessage = errStr;
            }
          }

          if (errors.containsKey('phone')) {
            final errList = errors['phone'];
            final errStr =
                (errList is List ? errList.first : errList).toString();
            final lower = errStr.toLowerCase();
            if (lower.contains('taken') ||
                lower.contains('already') ||
                lower.contains('registered') ||
                lower.contains('exists')) {
              phoneAvailable = false;
              phoneMessage = errStr;
            }
          }
        }
      } catch (_) {}
    }

    return {
      'emailAvailable': emailAvailable,
      'phoneAvailable': phoneAvailable,
      'emailMessage': emailMessage ??
          (emailAvailable ? null : 'This email is already registered.'),
      'phoneMessage': phoneMessage ??
          (phoneAvailable ? null : 'This phone number is already registered.'),
    };
  }

  @override
  Future<bool> register(RegisterParams params) async {
    final response = await apiService.post(
      ApiEndpoints.register,
      body: RegisterRequestModel.toJson(params),
      requiresAuth: false,
    );

    if (response.statusCode == 200 || response.statusCode == 201) {
      final data = jsonDecode(response.body);
      
      // Extract token and save it
      String? token = TokenHelper.extractToken(data);
      if (token != null && token.isNotEmpty) {
        await authStorage.saveToken(token);
      }
      
      return true;
    } else {
      throw Exception(apiService.extractErrorMessage(response));
    }
  }

  @override
  Future<List<CategoryModel>> getMainCategories() async {
    final token = await authStorage.getToken();
    final response = await apiService.get(
      ApiEndpoints.businessCategoriesMain,
      requiresAuth: token != null && token.isNotEmpty,
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      
      List? items;
      if (data is Map && data['data'] != null) {
        final dataObject = data['data'];
        if (dataObject is Map) {
          items = dataObject['items'] ?? dataObject['categories'] ?? dataObject['main_categories'];
        } else if (dataObject is List) {
          items = dataObject;
        }
      } else if (data is List) {
        items = data;
      } else if (data is Map) {
        items = data['items'] ?? data['categories'] ?? data['main_categories'];
      }
      
      if (items == null) return [];
      
      return items.map((e) => CategoryModel.fromJson(e)).toList();
    } else {
      throw Exception(apiService.extractErrorMessage(response));
    }
  }

  @override
  Future<List<CategoryModel>> getSubCategories(int mainCategoryId) async {
    final token = await authStorage.getToken();
    final response = await apiService.get(
      ApiEndpoints.businessCategoriesChildren(mainCategoryId),
      requiresAuth: token != null && token.isNotEmpty,
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      
      List? items;
      if (data is Map && data['data'] != null) {
        final dataObject = data['data'];
        if (dataObject is Map) {
          items = dataObject['items'] ?? dataObject['categories'] ?? dataObject['children'] ?? dataObject['sub_categories'] ?? dataObject['level4_categories'];
        } else if (dataObject is List) {
          items = dataObject;
        }
      } else if (data is List) {
        items = data;
      } else if (data is Map) {
        items = data['items'] ?? data['categories'] ?? data['children'] ?? data['sub_categories'] ?? data['level4_categories'];
      }
      
      if (items == null) return [];
      
      return items.map((e) => CategoryModel.fromJson(e)).toList();
    } else {
      throw Exception(apiService.extractErrorMessage(response));
    }
  }
}
