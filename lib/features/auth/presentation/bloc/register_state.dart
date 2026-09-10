import 'dart:io';
import 'package:equatable/equatable.dart';
import 'package:unity/features/auth/domain/entities/register_params.dart';
import 'package:unity/features/auth/data/models/category_model.dart';

enum RegisterStatus { initial, loading, success, error }

class RegisterState extends Equatable {
  final int currentStep;
  final RegisterParams params;
  final RegisterStatus status;
  final String? errorMessage;
  final List<CategoryModel> mainCategories;
  final List<CategoryModel> subCategories;
  final File? profileImageFile;
  final bool isCheckingPersonalInfo;
  final String? emailError;
  final String? phoneError;

  const RegisterState({
    this.currentStep = 0,
    required this.params,
    this.status = RegisterStatus.initial,
    this.errorMessage,
    this.mainCategories = const [],
    this.subCategories = const [],
    this.profileImageFile,
    this.isCheckingPersonalInfo = false,
    this.emailError,
    this.phoneError,
  });

  factory RegisterState.initial() {
    return RegisterState(
      params: RegisterParams.empty(),
    );
  }

  RegisterState copyWith({
    int? currentStep,
    RegisterParams? params,
    RegisterStatus? status,
    String? errorMessage,
    List<CategoryModel>? mainCategories,
    List<CategoryModel>? subCategories,
    File? profileImageFile,
    bool? isCheckingPersonalInfo,
    String? emailError,
    bool clearEmailError = false,
    String? phoneError,
    bool clearPhoneError = false,
  }) {
    return RegisterState(
      currentStep: currentStep ?? this.currentStep,
      params: params ?? this.params,
      status: status ?? this.status,
      errorMessage: errorMessage,
      mainCategories: mainCategories ?? this.mainCategories,
      subCategories: subCategories ?? this.subCategories,
      profileImageFile: profileImageFile ?? this.profileImageFile,
      isCheckingPersonalInfo:
          isCheckingPersonalInfo ?? this.isCheckingPersonalInfo,
      emailError: clearEmailError ? null : (emailError ?? this.emailError),
      phoneError: clearPhoneError ? null : (phoneError ?? this.phoneError),
    );
  }

  @override
  List<Object?> get props => [
        currentStep,
        params,
        status,
        errorMessage,
        mainCategories,
        subCategories,
        profileImageFile,
        isCheckingPersonalInfo,
        emailError,
        phoneError,
      ];
}
