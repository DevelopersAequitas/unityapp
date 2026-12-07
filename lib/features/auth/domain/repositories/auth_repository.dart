import '../entities/auth_token_entity.dart';
import '../entities/category_item_entity.dart';
import '../entities/referral_validation_entity.dart';
import '../entities/register_params.dart';
import '../entities/user_entity.dart';

abstract class AuthRepository {
  Future<void> requestOtp(String email);

  Future<void> requestWhatsappOtp(String phone);

  Future<({UserEntity user, AuthTokenEntity token})> verifyOtp({
    required String email,
    required String otp,
    required String deviceName,
  });

  Future<({UserEntity user, AuthTokenEntity token})> verifyWhatsappOtp({
    required String phone,
    required String otp,
    required String deviceName,
  });

  Future<({UserEntity user, AuthTokenEntity token})> loginWithPassword({
    required String email,
    required String password,
    String? deviceName,
  });

  Future<({UserEntity user, AuthTokenEntity token})> register(
    RegisterParams params,
  );

  Future<({UserEntity user, AuthTokenEntity token})> loginWithGoogle({
    required String idToken,
    String? accessToken,
    String? serverAuthCode,
    String? email,
    String? name,
    String? photoUrl,
  });

  Future<({UserEntity user, AuthTokenEntity token})> loginWithFacebook({
    required String accessToken,
    String? facebookId,
    String? email,
    String? name,
    String? photoUrl,
  });

  Future<List<CategoryItemEntity>> getMainCategories();

  Future<List<CategoryItemEntity>> getSubcategories(dynamic parentId);

  Future<ReferralValidationEntity> validateReferralCode(String code);

  Future<void> saveRegistrationDraft(RegisterParams params);

  Future<RegisterParams?> getRegistrationDraft();

  Future<void> clearRegistrationDraft();

  Future<({UserEntity? user, AuthTokenEntity? token})> getCachedAuth();

  Future<void> clearAuth();
  Future<void> logout();

  Future<bool> validateSession();
}
