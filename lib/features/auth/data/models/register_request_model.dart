import 'package:unity/features/auth/domain/entities/register_params.dart';

class RegisterRequestModel {
  static Map<String, dynamic> toJson(RegisterParams params) {
    return {
      'first_name': params.firstName,
      'last_name': params.lastName,
      'display_name': params.displayName,
      'email': params.email,
      'phone': params.phone,
      'business_name': params.businessName,
      'city_id': params.cityId,
      'city_of_residence': params.cityOfResidence,
      'main_business_category_id': params.mainBusinessCategoryId,
      'business_category_id': params.businessCategoryId,
      'referred_by_user_id': params.referredByUserId,
      'referral_code': params.referralCode,
    };
  }
}
