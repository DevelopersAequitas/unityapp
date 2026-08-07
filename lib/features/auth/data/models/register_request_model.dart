import 'package:unity/features/auth/domain/entities/register_params.dart';

class RegisterRequestModel {
  static Map<String, dynamic> toJson(RegisterParams params) {
    String phone = params.phone.trim();
    String countryCode = '+91';
    if (phone.startsWith('+')) {
      for (final code in ['+91', '+1', '+44', '+971', '+61', '+65', '+966']) {
        if (phone.startsWith(code)) {
          countryCode = code;
          break;
        }
      }
    }

    return {
      'first_name': params.firstName,
      'last_name': params.lastName,
      'display_name': params.displayName,
      'email': params.email,
      'phone': phone,
      'country_code': countryCode,
      'business_name': params.businessName,
      'company_name': params.businessName,
      'city_id': params.cityId,
      'city': params.cityOfResidence,
      'city_of_residence': params.cityOfResidence,
      if (params.state.isNotEmpty) 'state': params.state,
      if (params.country.isNotEmpty) 'country': params.country,
      'main_business_category_id': params.mainBusinessCategoryId,
      'business_category_id': params.isOtherCategory ? 'other' : params.businessCategoryId,
      if (params.isOtherCategory) 'is_other_category': true,
      if (params.isOtherCategory && params.otherCategoryName.isNotEmpty)
        'other_category_name': params.otherCategoryName,
      if (params.isOtherCategory && params.otherCategoryName.isNotEmpty)
        'custom_category_name': params.otherCategoryName,
      'referred_by_user_id': params.referredByUserId,
      'referral_code': params.referralCode,
    };
  }
}
