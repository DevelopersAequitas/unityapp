import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/network/dio_client.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/utils/first_registration_paywall_manager.dart';
import '../../../../core/widgets/app_snack_bar.dart';
import '../../../../core/widgets/auth_ambient_background.dart';
import '../../../../core/widgets/responsive_container.dart';
import '../../../profile/presentation/bloc/profile_bloc.dart';
import '../../../profile/presentation/bloc/profile_event.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../data/datasources/auth_remote_datasource.dart';
import '../../domain/entities/category_item_entity.dart';
import '../widgets/company_onboarding/onboarding_category_step.dart';
import '../widgets/company_onboarding/onboarding_company_step.dart';
import '../widgets/company_onboarding/onboarding_header.dart';
import '../widgets/company_onboarding/onboarding_sector_step.dart';

class CompanyOnboardingScreen extends StatefulWidget {
  const CompanyOnboardingScreen({super.key});

  @override
  State<CompanyOnboardingScreen> createState() =>
      _CompanyOnboardingScreenState();
}

class _CompanyOnboardingScreenState extends State<CompanyOnboardingScreen> {
  final _companyController = TextEditingController();
  final _designationController = TextEditingController();
  final _remoteDataSource = AuthRemoteDataSourceImpl(dioClient: DioClient());

  int _currentStep = 1;
  bool _isLoading = false;
  bool _isSuggestingSector = false;
  List<CategoryItemEntity> _sectors = [];
  List<CategoryItemEntity> _categories = [];
  CategoryItemEntity? _selectedSector;
  CategoryItemEntity? _suggestedSector;
  CategoryItemEntity? _selectedCategory;

  @override
  void initState() {
    super.initState();
    _loadSectors();
  }

  @override
  void dispose() {
    _companyController.dispose();
    _designationController.dispose();
    super.dispose();
  }

  Future<void> _loadSectors() async {
    setState(() => _isLoading = true);
    try {
      final list = await _remoteDataSource.getMainBusinessCategories();
      if (mounted) {
        setState(() {
          _sectors = list.map((m) => m.toEntity()).toList();
          _isLoading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _loadSubcategories(dynamic parentId) async {
    setState(() => _isLoading = true);
    try {
      final list = await _remoteDataSource.getSubcategories(parentId);
      if (mounted) {
        setState(() {
          _categories = list.map((m) => m.toEntity()).toList();
          _isLoading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _onNextCompany() {
    final company = _companyController.text.trim();
    if (company.isEmpty) {
      AppSnackBar.showError(context, 'Please enter your company or business name.');
      return;
    }
    setState(() => _currentStep = 2);
    _suggestSectorWithPgGenie(
      company: company,
      designation: _designationController.text.trim(),
    );
  }

  Future<void> _suggestSectorWithPgGenie({
    required String company,
    required String designation,
  }) async {
    if (_isSuggestingSector) return;
    setState(() => _isSuggestingSector = true);

    try {
      String userName = '';
      String userEmail = '';
      try {
        final profile = context.read<ProfileBloc>().state.profile;
        userName = profile?.displayName ?? '';
        userEmail = profile?.email ?? '';
        if (userName.isEmpty || userEmail.isEmpty) {
          final authUser = context.read<AuthBloc>().state.user;
          if (userName.isEmpty) userName = authUser?.name ?? '';
          if (userEmail.isEmpty) userEmail = authUser?.email ?? '';
        }
      } catch (_) {}

      final descParts = <String>[
        if (userName.isNotEmpty) 'Name: $userName',
        if (userEmail.isNotEmpty) 'Email: $userEmail',
        if (designation.isNotEmpty) 'Designation: $designation',
      ];

      final suggestion = await _remoteDataSource.suggestCategory(
        companyName: company,
        designation: designation.isNotEmpty ? designation : null,
        description: descParts.isNotEmpty ? descParts.join('. ') : null,
      );

      if (!mounted || suggestion == null) return;
      if (_sectors.isEmpty) {
        await _loadSectors();
      }
      if (!mounted || _sectors.isEmpty) return;

      CategoryItemEntity? matched;
      final targetId = suggestion.mainCategoryId;
      final targetName = suggestion.mainCategoryName.trim().toLowerCase();

      if (targetId != null) {
        for (final s in _sectors) {
          if (s.id.toString() == targetId.toString()) {
            matched = s;
            break;
          }
        }
      }
      if (matched == null && targetName.isNotEmpty) {
        for (final s in _sectors) {
          final sName = s.name.trim().toLowerCase();
          if (sName == targetName ||
              sName.contains(targetName) ||
              targetName.contains(sName)) {
            matched = s;
            break;
          }
        }
      }

      if (matched != null && mounted) {
        setState(() {
          _suggestedSector = matched;
          _selectedSector ??= matched;
        });
      }
    } catch (_) {
    } finally {
      if (mounted) setState(() => _isSuggestingSector = false);
    }
  }

  void _onSectorSelected(CategoryItemEntity sector) {
    setState(() {
      _selectedSector = sector;
      _selectedCategory = null;
    });
  }

  void _onNextSector() {
    if (_selectedSector == null) {
      AppSnackBar.showError(context, 'Please choose a sector.');
      return;
    }
    _loadSubcategories(_selectedSector!.id);
    setState(() => _currentStep = 3);
  }

  Future<void> _completeOnboarding({bool skippedCategory = false}) async {
    setState(() => _isLoading = true);
    try {
      final payload = {
        'company_name': _companyController.text.trim(),
        'designation': _designationController.text.trim(),
        if (_selectedSector != null)
          'main_business_category_id': _selectedSector!.id,
        if (!skippedCategory && _selectedCategory != null)
          'business_category_id': _selectedCategory!.id,
      };

      try {
        await _remoteDataSource.dioClient.dio.post(
          '/user/profile',
          data: payload,
        );
      } catch (_) {
        // Fallback or offline safe commit
      }

      // Refresh profile state in ProfileBloc
      if (mounted) {
        context.read<ProfileBloc>().add(const ProfileFetchRequested());
      }

      // Mark that this registration completed, entitling one-time paywall on main screen
      FirstRegistrationPaywallManager.markNewRegistrationCompleted();

      if (!mounted) return;
      Navigator.of(context).pushNamedAndRemoveUntil(
        AppRoutes.home,
        (route) => false,
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      AppSnackBar.showError(context, 'Failed to complete profile. Proceeding...');
      FirstRegistrationPaywallManager.markNewRegistrationCompleted();
      Navigator.of(context).pushNamedAndRemoveUntil(
        AppRoutes.home,
        (route) => false,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: AuthAmbientBackground(
        child: SafeArea(
          child: ResponsiveContainer(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                children: [
                  const SizedBox(height: 16),
                  OnboardingHeader(
                    currentStep: _currentStep,
                    totalSteps: 3,
                    onBack: _currentStep > 1
                        ? () => setState(() => _currentStep--)
                        : null,
                  ),
                  Expanded(
                    child: switch (_currentStep) {
                      1 => OnboardingCompanyStep(
                          companyController: _companyController,
                          designationController: _designationController,
                          onNext: _onNextCompany,
                        ),
                      2 => OnboardingSectorStep(
                          sectors: _sectors,
                          selectedSectorId: _selectedSector?.id,
                          suggestedSectorId: _suggestedSector?.id,
                          onSectorSelected: _onSectorSelected,
                          onNext: _onNextSector,
                          isLoading: _isLoading,
                          isSuggesting: _isSuggestingSector,
                        ),
                      _ => OnboardingCategoryStep(
                          categories: _categories,
                          selectedCategoryId: _selectedCategory?.id,
                          onCategorySelected: (c) =>
                              setState(() => _selectedCategory = c),
                          onFinish: () => _completeOnboarding(skippedCategory: false),
                          onSkip: () => _completeOnboarding(skippedCategory: true),
                          isLoading: _isLoading,
                        ),
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
