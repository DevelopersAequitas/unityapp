import 'package:flutter/material.dart';
import '../../../auth/presentation/widgets/country_code_sheet.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/cache/hive_cache_store.dart';
import '../../../../core/datasources/location_remote_datasource.dart';
import '../../../../core/network/dio_client.dart';
import '../../../../core/theme/app_color.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/paywall_gate_helper.dart';
import '../../../../core/widgets/app_common_bar.dart';
import '../../../../core/widgets/app_gradient_background.dart';
import '../../../../core/widgets/app_snack_bar.dart';
import '../../../../core/widgets/city_picker_sheet.dart';
import '../../../../core/widgets/contact_picker_sheet.dart';
import '../../../../core/widgets/responsive_container.dart';
import '../../../auth/data/datasources/auth_remote_datasource.dart';
import '../../../auth/domain/entities/category_item_entity.dart';
import '../../../auth/presentation/widgets/category_picker_sheet.dart';
import '../../domain/entities/peer_recommendation_entity.dart';
import '../bloc/recommend_peer/recommend_peer_bloc.dart';
import '../bloc/recommend_peer/recommend_peer_event.dart';
import '../bloc/recommend_peer/recommend_peer_state.dart';
import '../widgets/recommend_peer_bottom_nav.dart';
import '../widgets/recommend_peer_form_fields.dart';
import '../widgets/recommend_peer_history_list.dart';

class RecommendPeerScreen extends StatefulWidget {
  final String? initialCategory;
  final int? initialCategoryId;
  final String? initialCircleId;
  final String? initialCircleName;
  final String? initialSectorName;
  final String? initialSubcategoryName;
  final bool isTab;

  const RecommendPeerScreen({
    super.key,
    this.initialCategory,
    this.initialCategoryId,
    this.initialCircleId,
    this.initialCircleName,
    this.initialSectorName,
    this.initialSubcategoryName,
    this.isTab = false,
  });

  @override
  State<RecommendPeerScreen> createState() => _RecommendPeerScreenState();
}

class _RecommendPeerScreenState extends State<RecommendPeerScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  int _currentIndex = 0;

  final _nameController = TextEditingController();
  final _mobileController = TextEditingController();
  String _dialCode = '+91';
  final _emailController = TextEditingController();
  final _cityController = TextEditingController();
  final _businessController = TextEditingController();
  final _whyController = TextEditingController();
  final _noteController = TextEditingController();
  final _otherCategoryController = TextEditingController();

  late final AuthRemoteDataSource _authDataSource;
  late final LocationRemoteDataSource _locationDataSource;

  List<CategoryItemEntity> _mainCategories = [];
  List<CategoryItemEntity> _subCategories = [];
  int? _mainCategoryId;
  String? _mainCategoryName;
  dynamic _subCategoryId;
  String? _subCategoryName;
  bool _isOtherCategory = false;
  bool _isLoadingSubs = false;
  String _howWellKnown = 'business_associate';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(() {
      if (_tabController.indexIsChanging && mounted) {
        setState(() => _currentIndex = _tabController.index);
      }
    });

    _authDataSource = AuthRemoteDataSourceImpl(
      dioClient: DioClient(cacheStore: HiveCacheStore()),
    );
    _locationDataSource = LocationRemoteDataSourceImpl(dioClient: DioClient());

    _mainCategoryId = widget.initialCategoryId;
    _mainCategoryName = widget.initialSectorName;
    _subCategoryName = widget.initialSubcategoryName ?? widget.initialCategory;

    // Fall back main category name only if sector name is not provided
    if (_mainCategoryName == null || _mainCategoryName!.isEmpty) {
      _mainCategoryName = widget.initialCategory;
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _loadCategories();
      context.read<RecommendPeerBloc>().add(
        const FetchPeerRecommendationsHistoryEvent(),
      );
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    _nameController.dispose();
    _mobileController.dispose();
    _emailController.dispose();
    _cityController.dispose();
    _businessController.dispose();
    _whyController.dispose();
    _noteController.dispose();
    _otherCategoryController.dispose();
    super.dispose();
  }

  Future<void> _loadCategories() async {
    try {
      final items = await _authDataSource.getMainBusinessCategories();
      if (!mounted) return;
      final mainCategories = items.map((e) => e.toEntity()).toList();
      setState(() => _mainCategories = mainCategories);

      if (_mainCategoryId != null ||
          (_mainCategoryName != null && _mainCategoryName!.isNotEmpty) ||
          (widget.initialCategory != null && widget.initialCategory!.isNotEmpty)) {
        // 1. Exact match by ID or exact name
        CategoryItemEntity? matched = mainCategories
            .cast<CategoryItemEntity?>()
            .firstWhere(
              (c) =>
                  (c != null && _mainCategoryId != null && c.id == _mainCategoryId) ||
                  (c != null &&
                      _mainCategoryName != null &&
                      c.name.trim().toLowerCase() ==
                          _mainCategoryName!.trim().toLowerCase()),
              orElse: () => null,
            );

        // 2. Partial / substring match
        if (matched == null &&
            _mainCategoryName != null &&
            _mainCategoryName!.isNotEmpty) {
          final target = _mainCategoryName!.trim().toLowerCase();
          matched = mainCategories.cast<CategoryItemEntity?>().firstWhere(
            (c) =>
                c != null &&
                (c.name.trim().toLowerCase().contains(target) ||
                    target.contains(c.name.trim().toLowerCase())),
            orElse: () => null,
          );
        }

        // 3. Smart keyword mapping against main categories
        if (matched == null) {
          final combinedSearch = '${_mainCategoryName ?? ''} ${widget.initialCategory ?? ''} ${widget.initialSectorName ?? ''}'
              .toLowerCase();

          final keywordMap = {
            [
              'manufactur', 'product', 'process', 'iron', 'steel', 'metal',
              'fabricat', 'machin', 'industr', 'chem', 'auto', 'textil', 'mining',
              'hardware', 'equipment', 'heavy', 'casting', 'foundry'
            ]: 'Manufacturing',
            [
              'it', 'software', 'tech', 'comput', 'digit', 'data', 'ai',
              'cloud', 'cyber', 'web', 'app', 'developer', 'telecom'
            ]: 'Information Technology',
            [
              'health', 'medic', 'pharma', 'hospit', 'clinic', 'doctor',
              'dent', 'care', 'ayurved', 'biotech', 'wellness'
            ]: 'Healthcare',
            [
              'financ', 'bank', 'invest', 'insur', 'fintech', 'wealth',
              'loan', 'account', 'ca', 'tax', 'audit', 'mutual'
            ]: 'Financial',
            [
              'real estate', 'construct', 'build', 'architect', 'interior',
              'property', 'civil', 'infra', 'cement', 'tiles'
            ]: 'Real Estate',
            [
              'retail', 'e-commerce', 'ecommerce', 'shop', 'store',
              'fashion', 'fmcg', 'cloth', 'garment', 'jewel'
            ]: 'Retail',
            [
              'consult', 'legal', 'advocate', 'lawyer', 'hr', 'market',
              'adver', 'agency', 'media', 'pr', 'events', 'design'
            ]: 'Consulting',
            [
              'agri', 'farm', 'forest', 'fish', 'dairy', 'crop', 'food',
              'organic', 'fertilizer', 'poultry'
            ]: 'Agriculture',
          };

          for (final entry in keywordMap.entries) {
            if (entry.key.any((kw) => combinedSearch.contains(kw))) {
              final categoryKw = entry.value.toLowerCase();
              matched = mainCategories.cast<CategoryItemEntity?>().firstWhere(
                (c) => c != null && c.name.toLowerCase().contains(categoryKw),
                orElse: () => null,
              );
              if (matched != null) break;
            }
          }
        }

        if (matched != null) {
          final id = matched.id is int
              ? matched.id as int
              : int.tryParse(matched.id.toString());
          setState(() {
            _mainCategoryId = id;
            _mainCategoryName = matched!.name;
          });
          if (id != null) {
            _loadSubcategories(id);
          }
        } else {
          // If no main category matches, keep main category null so user can select it
          // while keeping subcategory intact
          setState(() {
            _mainCategoryId = null;
            _mainCategoryName = null;
          });
        }
      }
    } catch (_) {}
  }

  Future<void> _loadSubcategories(int mainCatId) async {
    setState(() => _isLoadingSubs = true);
    try {
      final subs = await _authDataSource.getSubcategories(mainCatId);
      if (mounted && mainCatId == _mainCategoryId) {
        final subEntities = subs.map((e) => e.toEntity()).toList();
        dynamic matchedSubId = _subCategoryId;
        String? matchedSubName = _subCategoryName;

        if (_subCategoryName != null && _subCategoryName!.isNotEmpty) {
          final target = _subCategoryName!.trim().toLowerCase();
          // 1. Exact match
          CategoryItemEntity? matched = subEntities
              .cast<CategoryItemEntity?>()
              .firstWhere(
                (s) => s != null && s.name.trim().toLowerCase() == target,
                orElse: () => null,
              );
          // 2. Partial match
          matched ??= subEntities.cast<CategoryItemEntity?>().firstWhere(
            (s) =>
                s != null &&
                (s.name.trim().toLowerCase().contains(target) ||
                    target.contains(s.name.trim().toLowerCase())),
            orElse: () => null,
          );
          // 3. Fallback match with initialCategory if different
          if (matched == null &&
              widget.initialCategory != null &&
              widget.initialCategory!.isNotEmpty) {
            final leafTarget = widget.initialCategory!.trim().toLowerCase();
            matched = subEntities.cast<CategoryItemEntity?>().firstWhere(
              (s) =>
                  s != null &&
                  (s.name.trim().toLowerCase().contains(leafTarget) ||
                      leafTarget.contains(s.name.trim().toLowerCase())),
              orElse: () => null,
            );
          }

          if (matched != null) {
            matchedSubId = matched.id;
            matchedSubName = matched.name;
          }
        }

        setState(() {
          _subCategories = subEntities;
          _subCategoryId = matchedSubId;
          _subCategoryName = matchedSubName;
          _isLoadingSubs = false;
        });
      }
    } catch (_) {
      if (mounted && mainCatId == _mainCategoryId) setState(() => _isLoadingSubs = false);
    }
  }

  Future<void> _pickMainCategory() async {
    final picked = await CategoryPickerSheet.show(
      context,
      title: 'Select Industry / Interests',
      categories: _mainCategories,
      selectedId: _mainCategoryId,
    );
    if (picked != null && mounted) {
      final id = picked.id is int
          ? picked.id as int
          : int.tryParse(picked.id.toString());
      setState(() {
        _mainCategoryId = id;
        _mainCategoryName = picked.name;
        _subCategoryId = null;
        _subCategoryName = null;
        _isOtherCategory = false;
        _otherCategoryController.clear();
        _subCategories = [];
      });
      if (id != null) {
        _loadSubcategories(id);
      }
    }
  }

  Future<void> _pickSubCategory() async {
    if (_mainCategoryId == null &&
        (_mainCategoryName == null || _mainCategoryName!.isEmpty)) {
      AppSnackBar.showError(
        context,
        'Please select Industry / Interests first',
      );
      await _pickMainCategory();
      if (_mainCategoryId == null || !mounted) return;
    }
    if (_isLoadingSubs) return;
    if (!mounted) return;

    final picked = await CategoryPickerSheet.show(
      context,
      title: 'Select Business Category',
      categories: _subCategories,
      selectedId: _isOtherCategory ? 'other' : _subCategoryId,
    );

    if (picked != null && mounted) {
      final isOtherChoice =
          picked.isOther ||
          picked.id == 'other' ||
          picked.id == -1 ||
          picked.name.trim().toLowerCase() == 'other' ||
          picked.name.trim().toLowerCase() == 'others';

      setState(() {
        if (isOtherChoice) {
          _subCategoryId = 'other';
          _subCategoryName = 'Other';
          _isOtherCategory = true;
          _otherCategoryController.clear();
        } else {
          _subCategoryId = picked.id;
          _subCategoryName = picked.name;
          _isOtherCategory = false;
          _otherCategoryController.clear();
        }
      });
    }
  }

  Future<void> _pickCity() async {
    final picked = await CityPickerSheet.show(
      context,
      dataSource: _locationDataSource,
    );
    if (picked != null && mounted) {
      final cityPart = picked.name.isNotEmpty ? picked.name : picked.label;
      final statePart = picked.state.isNotEmpty
          ? picked.state
          : picked.stateCode;
      final countryPart = picked.country.isNotEmpty
          ? picked.country
          : picked.countryCode;
      final fullCity = picked.formattedLocation.isNotEmpty
          ? picked.formattedLocation
          : [
              cityPart,
              statePart,
              countryPart,
            ].where((s) => s.trim().isNotEmpty).join(', ');
      setState(() => _cityController.text = fullCity);
    }
  }

  Future<void> _chooseCountry() async {
    final country = await CountryCodeSheet.show(context, _dialCode, _locationDataSource);
    if (!mounted || country == null) return;
    final code = country.dialCode.replaceAll(RegExp(r'\D'), '');
    if (code.isEmpty || code.startsWith('0') || code.length > 4) {
      AppSnackBar.showError(context, 'Please select a valid country code.');
      return;
    }
    setState(() => _dialCode = '+$code');
  }

  Future<void> _pickFromContacts() async {
    final contact = await ContactPickerSheet.pickContact(context);
    if (contact != null && mounted) {
      final raw = (contact.originalPhone ?? contact.phone).trim();
      var digits = raw.replaceAll(RegExp(r'\D'), '');
      var prefix = _dialCode;
      if (raw.startsWith('+') || digits.startsWith('00')) {
        if (digits.startsWith('00')) digits = digits.substring(2);
        final countries = await _locationDataSource.getCountries(perPage: 300);
        if (!mounted) return;
        final codes = {...countries, ...CountryCodeSheet.fallbackCountries}
            .map((c) => c.dialCode.replaceAll(RegExp(r'\D'), ''))
            .where((code) => code.isNotEmpty && !code.startsWith('0') &&
                code.length <= 4 && digits.startsWith(code))
            .toList()..sort((a, b) => b.length.compareTo(a.length));
        if (codes.isEmpty) {
          AppSnackBar.showError(context, 'Choose a country and enter the number manually.');
          return;
        }
        prefix = '+${codes.first}';
        digits = digits.substring(codes.first.length);
      } else if (prefix == '+91' && digits.length == 12 && digits.startsWith('91')) {
        digits = digits.substring(2);
      } else if (prefix == '+91' && digits.length == 11 && digits.startsWith('0')) {
        digits = digits.substring(1);
      }
      setState(() {
        if (contact.name.isNotEmpty) {
          _nameController.text = contact.name;
        }
        _dialCode = prefix;
        _mobileController.text = digits;
        if (contact.email?.isNotEmpty == true) {
          _emailController.text = contact.email!;
        }
        if (contact.company?.isNotEmpty == true) {
          _businessController.text = contact.company!;
        }
        if (contact.address?.isNotEmpty == true) {
          _cityController.text = contact.address!;
        }
      });
    }
  }

  void _clearForm() {
    _nameController.clear();
    _mobileController.clear();
    _dialCode = '+91';
    _emailController.clear();
    _cityController.clear();
    _businessController.clear();
    _whyController.clear();
    _noteController.clear();
    _otherCategoryController.clear();
    setState(() {
      _mainCategoryId = null;
      _mainCategoryName = null;
      _subCategoryId = null;
      _subCategoryName = null;
      _isOtherCategory = false;
      _howWellKnown = 'business_associate';
    });
  }

  void _submit(BuildContext context) {
    if (!PaywallGateHelper.checkPro(
      context,
      message: 'Upgrade to Pro to recommend peers.',
    )) {
      return;
    }

    final name = _nameController.text.trim();
    final mobile = _mobileController.text.trim();

    if (name.isEmpty) {
      AppSnackBar.showError(context, 'Please enter the peer full name.');
      return;
    }
    if (mobile.isEmpty) {
      AppSnackBar.showError(context, 'Please enter the peer mobile number.');
      return;
    }

    final digitsOnly = mobile.replaceAll(RegExp(r'\D'), '');
    final code = _dialCode.replaceAll(RegExp(r'\D'), '');
    final international = '$code$digitsOnly';
    if (international.length < 6 || international.length > 15) {
      AppSnackBar.showError(
        context,
        'Enter 6 to 15 digits including the country code.',
      );
      return;
    }

    if (_isOtherCategory && _otherCategoryController.text.trim().isEmpty) {
      AppSnackBar.showError(
        context,
        'Please specify the category name for "Other".',
      );
      return;
    }

    final subCategoryEffective = _isOtherCategory
        ? (_otherCategoryController.text.trim().isNotEmpty
              ? _otherCategoryController.text.trim()
              : 'Other')
        : _subCategoryName;

    final entity = PeerRecommendationEntity(
      peerName: name,
      peerMobile: '+$international',
      peerEmail: _emailController.text.trim(),
      peerCityCountry: _cityController.text.trim(),
      peerBusiness: _businessController.text.trim(),
      mainCategoryId: _mainCategoryId,
      mainCategoryName: _mainCategoryName,
      subCategoryId: _subCategoryId,
      subCategoryName: subCategoryEffective,
      peerCategory: subCategoryEffective ?? _mainCategoryName ?? widget.initialCategory,
      howWellKnown: _howWellKnown,
      isAware: true,
      whyValuable: _whyController.text.trim(),
      note: _noteController.text.trim(),
      circleId: widget.initialCircleId,
      circleName: widget.initialCircleName,
    );

    context.read<RecommendPeerBloc>().add(
      SubmitPeerRecommendationEvent(entity),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: widget.isTab
          ? null
          : AppCommonBar(
              title: 'Recommend a Peer',
              showBack: Navigator.canPop(context),
              onBackTap: Navigator.canPop(context)
                  ? () => Navigator.pop(context)
                  : null,
            ),
      bottomNavigationBar: widget.isTab
          ? null
          : RecommendPeerBottomNav(
              activeIndex: _currentIndex,
              onIndexChanged: (idx) {
                setState(() => _currentIndex = idx);
                _tabController.animateTo(idx);
              },
            ),
      body: AppGradientBackground(
        child: ResponsiveContainer(
          child: BlocConsumer<RecommendPeerBloc, RecommendPeerState>(
            listener: (context, state) {
              if (state.status == RecommendPeerStatus.success &&
                  state.successMessage != null) {
                AppSnackBar.showSuccess(context, state.successMessage!);
                _clearForm();
                setState(() => _currentIndex = 1);
                _tabController.animateTo(1);
              } else if (state.errorMessage != null &&
                  state.errorMessage!.isNotEmpty &&
                  state.status == RecommendPeerStatus.failure) {
                ScaffoldMessenger.of(context).hideCurrentSnackBar();
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    backgroundColor: AppColor.error,
                    behavior: SnackBarBehavior.floating,
                    duration: const Duration(seconds: 6),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    margin: const EdgeInsets.all(16),
                    content: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.error_outline_rounded,
                          color: Colors.white,
                          size: 20,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            state.errorMessage!,
                            maxLines: 6,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.bodySmall.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }
            },
            builder: (context, state) {
              final isSubmitting =
                  state.status == RecommendPeerStatus.submitting;

              return Column(
                children: [
                  if (widget.isTab)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 6),
                      child: Container(
                        height: 38,
                        decoration: BoxDecoration(
                          color: AppColor.lightSurface,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: AppColor.lightBorder),
                        ),
                        child: TabBar(
                          controller: _tabController,
                          indicatorSize: TabBarIndicatorSize.tab,
                          indicator: BoxDecoration(
                            gradient: AppColor.brandGradient,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          labelColor: Colors.white,
                          unselectedLabelColor: AppColor.lightTextSecondary,
                          labelStyle: AppTypography.labelMedium.copyWith(
                            fontWeight: FontWeight.w500,
                            fontSize: 12,
                          ),
                          unselectedLabelStyle: AppTypography.labelMedium
                              .copyWith(
                                fontWeight: FontWeight.w400,
                                fontSize: 12,
                              ),
                          tabs: const [
                            Tab(text: 'Recommend a Peer'),
                            Tab(text: 'History'),
                          ],
                        ),
                      ),
                    ),
                  Expanded(
                    child: TabBarView(
                      controller: _tabController,
                      physics: const NeverScrollableScrollPhysics(),
                      children: [
                        ListView(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 14,
                          ),
                          children: [
                            // const CertificationInfoBanner(
                            //   title: 'Recommend High-Caliber Peers',
                            //   description:
                            //       'Introduce trusted entrepreneurs, business leaders, and executives into the global network.',
                            //   icon: Icons.person_add_alt_1_rounded,
                            // ),
                            // const SizedBox(height: 16),
                            RecommendPeerFormFields(
                              nameController: _nameController,
                              mobileController: _mobileController,
                              dialCode: _dialCode,
                              onChooseCountry: _chooseCountry,
                              hasIndustry: _mainCategoryId != null,
                              emailController: _emailController,
                              cityController: _cityController,
                              businessController: _businessController,
                              whyController: _whyController,
                              noteController: _noteController,
                              otherCategoryController: _otherCategoryController,
                              mainCategoryName: _mainCategoryName,
                              subCategoryName: _subCategoryName,
                              isOtherCategory: _isOtherCategory,
                              isLoadingSubs: _isLoadingSubs,
                              howWellKnown: _howWellKnown,
                              onHowWellKnownChanged: (val) => val != null
                                  ? setState(() => _howWellKnown = val)
                                  : null,
                              onPickContact: _pickFromContacts,
                              onPickCity: _pickCity,
                              onSelectMainCategory: _pickMainCategory,
                              onSelectSubCategory: _pickSubCategory,
                              initialCircleName: widget.initialCircleName,
                              initialCategory: widget.initialCategory,
                            ),
                            if (state.errorMessage != null &&
                                state.errorMessage!.isNotEmpty &&
                                state.status == RecommendPeerStatus.failure) ...[
                              const SizedBox(height: 16),
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(14),
                                decoration: BoxDecoration(
                                  color: AppColor.error.withValues(alpha: 0.08),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: AppColor.error.withValues(alpha: 0.35),
                                  ),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        const Icon(
                                          Icons.error_outline_rounded,
                                          color: AppColor.error,
                                          size: 20,
                                        ),
                                        const SizedBox(width: 8),
                                        Text(
                                          'Recommendation Failed',
                                          style: AppTypography.labelLarge.copyWith(
                                            color: AppColor.error,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 8),
                                    SelectableText(
                                      state.errorMessage!,
                                      style: AppTypography.bodySmall.copyWith(
                                        color: AppColor.lightTextPrimary,
                                        height: 1.4,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                            const SizedBox(height: 24),
                            SizedBox(
                              width: double.infinity,
                              height: 48,
                              child: ElevatedButton(
                                onPressed: isSubmitting
                                    ? null
                                    : () => _submit(context),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColor.primaryBlue,
                                  foregroundColor: Colors.white,
                                  elevation: 0,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                                child: isSubmitting
                                    ? const SizedBox(
                                        width: 22,
                                        height: 22,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2.5,
                                          color: Colors.white,
                                        ),
                                      )
                                    : Text(
                                        'Submit Recommendation',
                                        style: AppTypography.labelLarge
                                            .copyWith(
                                              color: Colors.white,
                                              fontWeight: FontWeight.w500,
                                            ),
                                      ),
                              ),
                            ),
                            const SizedBox(height: 28),
                          ],
                        ),
                        RecommendPeerHistoryList(
                          history: state.history,
                          isLoading:
                              state.historyStatus ==
                              RecommendPeerHistoryStatus.loading,
                          onRefresh: () async {
                            context.read<RecommendPeerBloc>().add(
                              const RefreshPeerRecommendationsHistoryEvent(),
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
