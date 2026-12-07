import '../../../../core/utils/first_registration_paywall_manager.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/services/deep_link_service.dart';
import '../../../../core/widgets/app_snack_bar.dart';
import '../../../../core/widgets/auth_ambient_background.dart';
import '../../../../core/widgets/responsive_container.dart';
import '../../../events/domain/entities/event_entity.dart';
import '../../data/models/linkedin_profile_model.dart';
import '../bloc/auth_bloc.dart';
import '../bloc/auth_event.dart';
import '../bloc/register_bloc.dart';
import '../bloc/register_event.dart';
import '../bloc/register_state.dart';
import '../widgets/linkedin_business_form.dart';
import '../widgets/linkedin_profile_header.dart';
import '../widgets/linkedin_top_bar.dart';
import 'linkedin_category_coordinator.dart';

class LinkedInCompleteProfileScreen extends StatefulWidget {
  final LinkedInProfileModel linkedInProfile;
  final String? initialReferralCode;

  const LinkedInCompleteProfileScreen({
    super.key,
    required this.linkedInProfile,
    this.initialReferralCode,
  });

  @override
  State<LinkedInCompleteProfileScreen> createState() =>
      _LinkedInCompleteProfileScreenState();
}

class _LinkedInCompleteProfileScreenState
    extends State<LinkedInCompleteProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _companyController;
  final _otherCategoryController = TextEditingController();
  final _referralController = TextEditingController();
  final _coordinator = LinkedInCategoryCoordinator();

  int? _mainCategoryId;
  String? _mainCategoryName;
  int? _categoryId;
  String? _categoryName;
  bool _isOtherCategory = false;
  bool _isAiSuggesting = false;
  String? _pendingSubCategoryName;

  @override
  void initState() {
    super.initState();
    _companyController = TextEditingController(
      text: widget.linkedInProfile.companyName ?? '',
    );

    final explicitRef = (widget.initialReferralCode?.trim().isNotEmpty == true)
        ? widget.initialReferralCode!.trim()
        : DeepLinkService.instance.queuedReferralCode;

    if (explicitRef != null && explicitRef.trim().isNotEmpty) {
      final cleanRef = explicitRef.trim().toUpperCase();
      _referralController.text = cleanRef;
      DeepLinkService.instance.clearQueuedReferralCode();
      context.read<RegisterBloc>().add(
        RegisterReferralCodeValidationRequested(cleanRef),
      );
    } else {
      context.read<RegisterBloc>().add(const RegisterReferralCodeCleared());
    }

    context.read<RegisterBloc>().add(const RegisterMainCategoriesRequested());

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _detectCategory(showSnackbar: false);
    });
  }

  @override
  void dispose() {
    _companyController.dispose();
    _otherCategoryController.dispose();
    _referralController.dispose();
    super.dispose();
  }

  Future<void> _detectCategory({bool showSnackbar = false}) async {
    final lp = widget.linkedInProfile;
    final company = _companyController.text.trim().isNotEmpty
        ? _companyController.text.trim()
        : (lp.companyName?.trim() ??
              lp.headline?.trim() ??
              '${lp.firstName} Services');

    setState(() => _isAiSuggesting = true);
    final res = await _coordinator.detectCategory(
      context: context,
      company: company,
      profile: lp,
      state: context.read<RegisterBloc>().state,
      showSnackbar: showSnackbar,
    );
    if (mounted) {
      setState(() {
        _isAiSuggesting = false;
        if (res != null) {
          _mainCategoryId = res.mainCategoryId;
          _mainCategoryName = res.mainCategoryName;
          _categoryId = null;
          _categoryName = null;
          _isOtherCategory = false;
          _otherCategoryController.clear();
          _pendingSubCategoryName = res.pendingSubCategoryName;
        }
      });
    }
  }

  Future<void> _pickMainCategory(BuildContext ctx, RegisterState state) async {
    final res = await LinkedInCategoryCoordinator.pickMainCategory(
      ctx,
      state,
      _mainCategoryId,
    );
    if (res != null && mounted) {
      setState(() {
        _mainCategoryId = res.mainCategoryId;
        _mainCategoryName = res.mainCategoryName;
        _categoryId = null;
        _categoryName = null;
        _isOtherCategory = false;
        _otherCategoryController.clear();
        _pendingSubCategoryName = null;
      });
    }
  }

  Future<void> _pickSubCategory(BuildContext ctx, RegisterState state) async {
    if (_mainCategoryId == null) {
      AppSnackBar.showInfo(ctx, 'Please select Industry / Interests first.');
      await _pickMainCategory(ctx, state);
      if (_mainCategoryId == null || !mounted) return;
    }
    final res = await LinkedInCategoryCoordinator.pickSubCategory(
      context,
      context.read<RegisterBloc>().state,
      _categoryId,
      _isOtherCategory,
    );
    if (res != null && mounted) {
      setState(() {
        _isOtherCategory = res.isOtherCategory;
        _categoryId = res.categoryId;
        _categoryName = res.categoryName;
        if (res.isOtherCategory) {
          _otherCategoryController.clear();
        }
      });
    }
  }

  void _submit() {
    FocusScope.of(context).unfocus();
    final company = _companyController.text.trim();
    if (company.isEmpty) {
      AppSnackBar.showError(
        context,
        'Please enter your company or business name.',
      );
      return;
    }
    if (_mainCategoryId == null) {
      AppSnackBar.showError(context, 'Please select Industry / Interests.');
      return;
    }
    if (!_isOtherCategory && _categoryId == null) {
      AppSnackBar.showError(context, 'Please select Business Category.');
      return;
    }
    if (_isOtherCategory && _otherCategoryController.text.trim().isEmpty) {
      AppSnackBar.showError(context, 'Please enter your custom category name.');
      return;
    }

    final isOther =
        _isOtherCategory ||
        (_categoryName != null &&
            (_categoryName!.trim().toLowerCase() == 'other' ||
                _categoryName!.trim().toLowerCase() == 'others'));

    context.read<RegisterBloc>().add(
      RegisterLinkedInSubmitted(
        companyName: company,
        designation: null,
        mainCategoryId: _mainCategoryId,
        mainCategoryName: _mainCategoryName,
        categoryId: isOther ? null : _categoryId,
        categoryName: isOther ? 'Other' : _categoryName,
        isOtherCategory: isOther,
        otherCategoryName: isOther
            ? _otherCategoryController.text.trim()
            : null,
        referralCode: _referralController.text.trim().isNotEmpty
            ? _referralController.text.trim()
            : null,
        profilePhotoUrl: widget.linkedInProfile.avatar,
        linkedInCode: widget.linkedInProfile.code,
        linkedInToken: widget.linkedInProfile.token,
        linkedInRedirectUri: widget.linkedInProfile.redirectUri,
      ),
    );
  }

  void _onStateChanged(BuildContext context, RegisterState state) {
    if (state.subCategories.isNotEmpty && _pendingSubCategoryName != null) {
      final m = LinkedInCategoryCoordinator.matchSubcategoryByName(
        state.subCategories,
        _pendingSubCategoryName,
      );
      if (m != null) {
        setState(() {
          _categoryId = m.id is int
              ? m.id as int
              : int.tryParse(m.id.toString());
          _categoryName = m.name;
          _pendingSubCategoryName = null;
        });
      }
    }

    if (state.status == RegisterStatus.success) {
      AppSnackBar.showSuccess(
        context,
        state.successMessage ?? 'Welcome to Peers Unity!',
      );
      final eId = DeepLinkService.instance.queuedEventId;
      final occId = DeepLinkService.instance.queuedOccurrenceId ?? '';
      DeepLinkService.instance.clearQueue();
      FirstRegistrationPaywallManager.markNewRegistrationCompleted();
      context.read<AuthBloc>().add(const AuthCheckRequested());
      Navigator.of(
        context,
      ).pushNamedAndRemoveUntil(AppRoutes.home, (r) => false);
      if (eId != null && eId.trim().isNotEmpty) {
        Navigator.of(context).pushNamed(
          AppRoutes.eventDetail,
          arguments: EventEntity(
            eventId: eId.trim(),
            occurrenceId: occId.trim(),
            title: '',
            description: '',
            eventType: '',
            eventCategory: '',
            mode: '',
          ),
        );
      }
    } else if (state.status == RegisterStatus.error &&
        state.errorMessage != null) {
      AppSnackBar.showError(context, state.errorMessage!);
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<RegisterBloc, RegisterState>(
      listener: _onStateChanged,
      builder: (context, state) {
        final isSubmitting = state.status == RegisterStatus.submitting;

        return Scaffold(
          body: AuthAmbientBackground(
            child: SafeArea(
              child: ResponsiveContainer(
                child: Column(
                  children: [
                    LinkedInTopBar(
                      isSubmitting: isSubmitting,
                      onBack: () => Navigator.of(context).pop(),
                    ),
                    Expanded(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        physics: const BouncingScrollPhysics(),
                        child: Form(
                          key: _formKey,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              LinkedInProfileHeader(
                                profile: widget.linkedInProfile,
                              ),
                              const SizedBox(height: 16),
                              LinkedInBusinessForm(
                                companyNameController: _companyController,
                                otherCategoryController:
                                    _otherCategoryController,
                                referralController: _referralController,
                                mainCategoryName: _mainCategoryName,
                                categoryName: _categoryName,
                                isOtherCategory: _isOtherCategory,
                                isAiSuggesting: _isAiSuggesting,
                                isSubmitting: isSubmitting,
                                state: state,
                                onSelectMainCategory: () =>
                                    _pickMainCategory(context, state),
                                onSelectCategory: () =>
                                    _pickSubCategory(context, state),
                                onDetectWithPgGenie: () =>
                                    _detectCategory(showSnackbar: true),
                                onValidateReferral: () {
                                  final c = _referralController.text.trim();
                                  if (c.isNotEmpty) {
                                    context.read<RegisterBloc>().add(
                                      RegisterReferralCodeValidationRequested(
                                        c,
                                      ),
                                    );
                                  }
                                },
                                onClearReferral: () {
                                  _referralController.clear();
                                  context.read<RegisterBloc>().add(
                                    const RegisterReferralCodeCleared(),
                                  );
                                },
                                onSubmit: _submit,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
