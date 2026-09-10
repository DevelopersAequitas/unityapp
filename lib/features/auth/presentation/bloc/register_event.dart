import 'dart:io';
import 'package:equatable/equatable.dart';

abstract class RegisterEvent extends Equatable {
  const RegisterEvent();

  @override
  List<Object?> get props => [];
}

class UpdatePersonalInfo extends RegisterEvent {
  final String firstName;
  final String lastName;
  final String email;
  final String phone;
  final String cityOfResidence;
  final String state;
  final String country;
  final File? profileImageFile;

  const UpdatePersonalInfo({
    required this.firstName,
    required this.lastName,
    required this.email,
    required this.phone,
    required this.cityOfResidence,
    this.state = '',
    this.country = '',
    this.profileImageFile,
  });

  @override
  List<Object?> get props => [
        firstName,
        lastName,
        email,
        phone,
        cityOfResidence,
        state,
        country,
        profileImageFile,
      ];
}

class ValidateAndProceedPersonalInfo extends RegisterEvent {
  final String firstName;
  final String lastName;
  final String email;
  final String phone;
  final String cityOfResidence;
  final String state;
  final String country;
  final File? profileImageFile;

  const ValidateAndProceedPersonalInfo({
    required this.firstName,
    required this.lastName,
    required this.email,
    required this.phone,
    required this.cityOfResidence,
    this.state = '',
    this.country = '',
    this.profileImageFile,
  });

  @override
  List<Object?> get props => [
        firstName,
        lastName,
        email,
        phone,
        cityOfResidence,
        state,
        country,
        profileImageFile,
      ];
}

class ClearIdentifierErrors extends RegisterEvent {
  final bool clearEmail;
  final bool clearPhone;

  const ClearIdentifierErrors({
    this.clearEmail = true,
    this.clearPhone = true,
  });

  @override
  List<Object?> get props => [clearEmail, clearPhone];
}

class UpdateBusinessInfo extends RegisterEvent {
  final String businessName;
  final String mainBusinessCategoryId;
  final String businessCategoryId;
  final bool isOtherCategory;
  final String otherCategoryName;
  final String referralCode;

  const UpdateBusinessInfo({
    required this.businessName,
    required this.mainBusinessCategoryId,
    required this.businessCategoryId,
    this.isOtherCategory = false,
    this.otherCategoryName = '',
    required this.referralCode,
  });

  @override
  List<Object?> get props => [
        businessName,
        mainBusinessCategoryId,
        businessCategoryId,
        isOtherCategory,
        otherCategoryName,
        referralCode,
      ];
}

class SubmitRegistration extends RegisterEvent {
  const SubmitRegistration();
}

class NextStep extends RegisterEvent {
  const NextStep();
}

class PreviousStep extends RegisterEvent {
  const PreviousStep();
}

class FetchMainCategories extends RegisterEvent {
  const FetchMainCategories();
}

class FetchSubCategories extends RegisterEvent {
  final int mainCategoryId;
  const FetchSubCategories(this.mainCategoryId);

  @override
  List<Object?> get props => [mainCategoryId];
}

class InitializeReferralCode extends RegisterEvent {
  final String referralCode;
  const InitializeReferralCode(this.referralCode);

  @override
  List<Object?> get props => [referralCode];
}

class ResetRegister extends RegisterEvent {
  const ResetRegister();
}
