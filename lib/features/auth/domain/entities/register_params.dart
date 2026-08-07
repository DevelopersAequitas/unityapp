class RegisterParams {
  final String firstName;
  final String lastName;
  final String displayName;
  final String email;
  final String phone;
  final String businessName;
  final String cityId;
  final String cityOfResidence;
  final String state;
  final String country;
  final String mainBusinessCategoryId;
  final String businessCategoryId;
  final bool isOtherCategory;
  final String otherCategoryName;
  final String customCategoryName;
  final String referredByUserId;
  final String referralCode;

  RegisterParams({
    required this.firstName,
    required this.lastName,
    required this.displayName,
    required this.email,
    required this.phone,
    required this.businessName,
    this.cityId = "",
    required this.cityOfResidence,
    this.state = "",
    this.country = "",
    required this.mainBusinessCategoryId,
    required this.businessCategoryId,
    this.isOtherCategory = false,
    this.otherCategoryName = "",
    this.customCategoryName = "",
    this.referredByUserId = "",
    this.referralCode = "",
  });

  factory RegisterParams.empty() {
    return RegisterParams(
      firstName: '',
      lastName: '',
      displayName: '',
      email: '',
      phone: '',
      businessName: '',
      cityOfResidence: '',
      state: '',
      country: '',
      mainBusinessCategoryId: '',
      businessCategoryId: '',
    );
  }

  RegisterParams copyWith({
    String? firstName,
    String? lastName,
    String? displayName,
    String? email,
    String? phone,
    String? businessName,
    String? cityId,
    String? cityOfResidence,
    String? state,
    String? country,
    String? mainBusinessCategoryId,
    String? businessCategoryId,
    bool? isOtherCategory,
    String? otherCategoryName,
    String? customCategoryName,
    String? referredByUserId,
    String? referralCode,
  }) {
    return RegisterParams(
      firstName: firstName ?? this.firstName,
      lastName: lastName ?? this.lastName,
      displayName: displayName ?? this.displayName,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      businessName: businessName ?? this.businessName,
      cityId: cityId ?? this.cityId,
      cityOfResidence: cityOfResidence ?? this.cityOfResidence,
      state: state ?? this.state,
      country: country ?? this.country,
      mainBusinessCategoryId:
          mainBusinessCategoryId ?? this.mainBusinessCategoryId,
      businessCategoryId: businessCategoryId ?? this.businessCategoryId,
      isOtherCategory: isOtherCategory ?? this.isOtherCategory,
      otherCategoryName: otherCategoryName ?? this.otherCategoryName,
      customCategoryName: customCategoryName ?? this.customCategoryName,
      referredByUserId: referredByUserId ?? this.referredByUserId,
      referralCode: referralCode ?? this.referralCode,
    );
  }
}
