import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/features/auth/domain/usecases/register_usecase.dart';
import 'package:unity/features/auth/domain/usecases/get_main_categories_use_case.dart';
import 'package:unity/features/auth/domain/usecases/get_sub_categories_use_case.dart';
import 'package:unity/features/auth/domain/usecases/validate_personal_info_use_case.dart';
import 'package:unity/features/auth/presentation/bloc/register_event.dart';
import 'package:unity/features/auth/presentation/bloc/register_state.dart';
import 'package:unity/services/profile_service.dart';

import 'package:unity/services/auth_storage.dart';
import 'package:unity/core/constants/app_environment.dart';

class RegisterBloc extends Bloc<RegisterEvent, RegisterState> {
  final RegisterUseCase registerUseCase;
  final GetMainCategoriesUseCase getMainCategoriesUseCase;
  final GetSubCategoriesUseCase getSubCategoriesUseCase;
  final ValidatePersonalInfoUseCase validatePersonalInfoUseCase;

  RegisterBloc({
    required this.registerUseCase,
    required this.getMainCategoriesUseCase,
    required this.getSubCategoriesUseCase,
    required this.validatePersonalInfoUseCase,
  }) : super(RegisterState.initial()) {
    on<UpdatePersonalInfo>(_onUpdatePersonalInfo);
    on<ValidateAndProceedPersonalInfo>(_onValidateAndProceedPersonalInfo);
    on<ClearIdentifierErrors>(_onClearIdentifierErrors);
    on<UpdateBusinessInfo>(_onUpdateBusinessInfo);
    on<InitializeReferralCode>(_onInitializeReferralCode);
    on<NextStep>(_onNextStep);
    on<PreviousStep>(_onPreviousStep);
    on<SubmitRegistration>(_onSubmitRegistration);
    on<FetchMainCategories>(_onFetchMainCategories);
    on<FetchSubCategories>(_onFetchSubCategories);
    on<ResetRegister>(_onResetRegister);
  }

  void _onResetRegister(ResetRegister event, Emitter<RegisterState> emit) {
    emit(RegisterState.initial());
  }

  void _onInitializeReferralCode(InitializeReferralCode event, Emitter<RegisterState> emit) {
    final updatedParams = state.params.copyWith(referralCode: event.referralCode);
    emit(state.copyWith(params: updatedParams));
  }

  void _onUpdatePersonalInfo(UpdatePersonalInfo event, Emitter<RegisterState> emit) {
    final updatedParams = state.params.copyWith(
      firstName: event.firstName,
      lastName: event.lastName,
      displayName: '${event.firstName} ${event.lastName}'.trim(),
      email: event.email,
      phone: event.phone,
      cityOfResidence: event.cityOfResidence,
      state: event.state,
      country: event.country,
    );
    emit(state.copyWith(
      params: updatedParams,
      status: RegisterStatus.initial,
      profileImageFile: event.profileImageFile,
    ));
  }

  Future<void> _onValidateAndProceedPersonalInfo(
    ValidateAndProceedPersonalInfo event,
    Emitter<RegisterState> emit,
  ) async {
    emit(state.copyWith(
      isCheckingPersonalInfo: true,
      clearEmailError: true,
      clearPhoneError: true,
      status: RegisterStatus.initial,
    ));

    final result = await validatePersonalInfoUseCase(
      email: event.email,
      phone: event.phone,
    );

    if (result.isSuccess) {
      final data = result.successData!;
      final bool emailAvailable = data['emailAvailable'] ?? true;
      final bool phoneAvailable = data['phoneAvailable'] ?? true;

      if (!emailAvailable || !phoneAvailable) {
        emit(state.copyWith(
          isCheckingPersonalInfo: false,
          emailError: !emailAvailable ? data['emailMessage'] : null,
          clearEmailError: emailAvailable,
          phoneError: !phoneAvailable ? data['phoneMessage'] : null,
          clearPhoneError: phoneAvailable,
          status: RegisterStatus.initial,
        ));
        return;
      }

      // Both email and phone are available! Update params and advance to Step 1 (Business Info)
      final updatedParams = state.params.copyWith(
        firstName: event.firstName,
        lastName: event.lastName,
        displayName: '${event.firstName} ${event.lastName}'.trim(),
        email: event.email,
        phone: event.phone,
        cityOfResidence: event.cityOfResidence,
        state: event.state,
        country: event.country,
      );

      emit(state.copyWith(
        params: updatedParams,
        profileImageFile: event.profileImageFile,
        isCheckingPersonalInfo: false,
        clearEmailError: true,
        clearPhoneError: true,
        currentStep: 1,
        status: RegisterStatus.initial,
      ));
    } else {
      emit(state.copyWith(
        isCheckingPersonalInfo: false,
        status: RegisterStatus.error,
        errorMessage: result.errorFailure?.message ??
            'Failed to verify details. Please try again.',
      ));
    }
  }

  void _onClearIdentifierErrors(
    ClearIdentifierErrors event,
    Emitter<RegisterState> emit,
  ) {
    emit(state.copyWith(
      clearEmailError: event.clearEmail,
      clearPhoneError: event.clearPhone,
    ));
  }

  void _onUpdateBusinessInfo(UpdateBusinessInfo event, Emitter<RegisterState> emit) {
    final updatedParams = state.params.copyWith(
      businessName: event.businessName,
      mainBusinessCategoryId: event.mainBusinessCategoryId,
      businessCategoryId: event.businessCategoryId,
      isOtherCategory: event.isOtherCategory,
      otherCategoryName: event.otherCategoryName,
      customCategoryName: event.otherCategoryName,
      referralCode: event.referralCode,
    );
    emit(state.copyWith(params: updatedParams, status: RegisterStatus.initial));
  }

  void _onNextStep(NextStep event, Emitter<RegisterState> emit) {
    if (state.currentStep < 1) {
      emit(state.copyWith(currentStep: state.currentStep + 1));
    }
  }

  void _onPreviousStep(PreviousStep event, Emitter<RegisterState> emit) {
    if (state.currentStep > 0) {
      emit(state.copyWith(currentStep: state.currentStep - 1));
    }
  }

  Future<void> _onSubmitRegistration(SubmitRegistration event, Emitter<RegisterState> emit) async {
    emit(state.copyWith(status: RegisterStatus.loading));

    final result = await registerUseCase(state.params);

    if (result.isSuccess) {
      if (state.profileImageFile != null) {
        try {
          final profileService = ProfileService();
          final uploadResult = await profileService.uploadFile(state.profileImageFile!);
          if (uploadResult['success'] == true) {
            final fileId = uploadResult['file_id'] as String?;
            if (fileId != null && fileId.isNotEmpty) {
              await profileService.updateProfile(
                data: {
                  'first_name': state.params.firstName,
                  'last_name': state.params.lastName,
                  'company_name': state.params.businessName,
                  if (state.params.cityOfResidence.isNotEmpty)
                    'city': state.params.cityOfResidence,
                  if (state.params.state.isNotEmpty)
                    'state': state.params.state,
                  if (state.params.country.isNotEmpty)
                    'country': state.params.country,
                  if (state.params.phone.isNotEmpty)
                    'phone': state.params.phone,
                  if (state.params.mainBusinessCategoryId.isNotEmpty)
                    'main_business_category_id':
                        state.params.mainBusinessCategoryId,
                  if (state.params.businessCategoryId.isNotEmpty)
                    'business_category_id': state.params.businessCategoryId,
                  'profile_photo_id': fileId,
                },
              );
            }
          }
        } catch (_) {
          // Log or handle error, but don't crash or prevent registration success
        }
      }
      if (AppEnvironment.product == Product.greenpreneur ||
          AppEnvironment.product == Product.fampreneur) {
        await AuthStorage().setPendingApproval(true);
      }
      emit(state.copyWith(status: RegisterStatus.success));
    } else {
      emit(state.copyWith(
        status: RegisterStatus.error,
        errorMessage: result.errorFailure?.message ?? 'Registration failed',
      ));
    }
  }

  Future<void> _onFetchMainCategories(FetchMainCategories event, Emitter<RegisterState> emit) async {
    final result = await getMainCategoriesUseCase();
    if (result.isSuccess) {
      emit(state.copyWith(mainCategories: result.successData));
    }
  }

  Future<void> _onFetchSubCategories(FetchSubCategories event, Emitter<RegisterState> emit) async {
    // Clear sub-categories while fetching new ones
    emit(state.copyWith(subCategories: []));
    
    final result = await getSubCategoriesUseCase(event.mainCategoryId);
    if (result.isSuccess) {
      emit(state.copyWith(subCategories: result.successData));
    }
  }
}
