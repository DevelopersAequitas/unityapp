import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:unity/services/api_service.dart';
import 'package:unity/services/database_service.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/widgets/shimmer_widget.dart';
import '../../data/models/brand_partner_model.dart';
import '../screens/brand_partner_details_screen.dart';

class BrandPartnersCarousel extends StatefulWidget {
  const BrandPartnersCarousel({super.key});

  @override
  State<BrandPartnersCarousel> createState() => _BrandPartnersCarouselState();
}

class _BrandPartnersCarouselState extends State<BrandPartnersCarousel>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  final ApiService _apiService = ApiService();
  final PageController _pageController = PageController();
  Timer? _autoScrollTimer;
  int _currentPage = 0;
  bool _isLoading = true;
  List<BrandPartnerModel> _partners = [];
  final Set<String> _loggedViews = {};

  @override
  void initState() {
    super.initState();
    _loadCachedBrandPartners();
    _loadBrandPartners();
  }

  Future<void> _loadCachedBrandPartners() async {
    try {
      final cachedBody = await DatabaseService.instance.get('cached_brand_partners');
      if (cachedBody != null && cachedBody is String) {
        final decoded = jsonDecode(cachedBody);
        if (decoded['success'] == true && decoded['data'] != null) {
          final data = decoded['data'];
          final List<BrandPartnerModel> temp = [];
          final Set<String> ids = {};
          final partnersList = data['data'];
          if (partnersList is List) {
            for (final item in partnersList) {
              if (item is Map<String, dynamic>) {
                final partner = BrandPartnerModel.fromJson(item);
                if (partner.id.isNotEmpty && !ids.contains(partner.id)) {
                  ids.add(partner.id);
                  temp.add(partner);
                }
              }
            }
          }
          if (temp.isNotEmpty && mounted && _partners.isEmpty) {
            setState(() {
              _partners = temp;
              _isLoading = false;
            });
          }
        }
      }
    } catch (_) {}
  }

  @override
  void dispose() {
    _autoScrollTimer?.cancel();
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _loadBrandPartners() async {
    try {
      debugPrint('[BrandPartners] Calling GET /brand-partners...');
      final response = await _apiService.get('/brand-partners', requiresAuth: true);
      debugPrint('[BrandPartners] Status code: ${response.statusCode}');
      if (!mounted) return;

      if (response.statusCode == 200 || response.statusCode == 201) {
        // Save to SQLite cache for instant loading on app start
        try {
          await DatabaseService.instance.set('cached_brand_partners', response.body);
        } catch (_) {}

        final decoded = jsonDecode(response.body);
        debugPrint('[BrandPartners] success: ${decoded['success']}, data null: ${decoded['data'] == null}');
        if (decoded['success'] == true && decoded['data'] != null) {
          final data = decoded['data'];
          debugPrint('[BrandPartners] data keys: ${data.keys.toList()}');

          final List<BrandPartnerModel> temp = [];
          final Set<String> ids = {};

          void addPartners(dynamic list) {
            if (list is List) {
              debugPrint('[BrandPartners] addPartners: list length = ${list.length}');
              for (final item in list) {
                if (item is Map<String, dynamic>) {
                  final partner = BrandPartnerModel.fromJson(item);
                  if (partner.id.isNotEmpty && !ids.contains(partner.id)) {
                    ids.add(partner.id);
                    temp.add(partner);
                  }
                }
              }
            } else {
              debugPrint('[BrandPartners] addPartners: list is NOT a List, type=${list.runtimeType}, value=$list');
            }
          }

          // API returns paginated response: data.data contains the list
          final partnersList = data['data'];
          debugPrint('[BrandPartners] partnersList type: ${partnersList.runtimeType}');
          addPartners(partnersList);
          debugPrint('[BrandPartners] temp.length after addPartners: ${temp.length}');

          setState(() {
            _partners = temp;
            _isLoading = false;
          });

          if (_partners.isNotEmpty) {
            final initialPage = (1000 ~/ _partners.length) * _partners.length;
            _currentPage = initialPage;
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (_pageController.hasClients) {
                _pageController.jumpToPage(initialPage);
              }
            });
            _startAutoScroll();
            _logViewEvent(_partners[0].id);
          } else {
            debugPrint('[BrandPartners] WARNING: _partners is empty after parsing!');
          }
        } else {
          debugPrint('[BrandPartners] success=false or data=null, body: ${response.body}');
          setState(() {
            _isLoading = false;
          });
        }
      } else {
        debugPrint('[BrandPartners] Non-200 status: ${response.statusCode}, body: ${response.body}');
        setState(() {
          _isLoading = false;
        });
      }
    } catch (e, st) {
      debugPrint('[BrandPartners] Exception: $e\n$st');
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  void _startAutoScroll() {
    if (_partners.length <= 1) return;
    _autoScrollTimer?.cancel();
    _autoScrollTimer = Timer.periodic(const Duration(seconds: 7), (timer) {
      if (_partners.isEmpty) return;
      if (_pageController.hasClients) {
        _pageController.animateToPage(
          _currentPage + 1,
          duration: const Duration(milliseconds: 600),
          curve: Curves.easeInOutCubic,
        );
      }
    });
  }

  Future<void> _logViewEvent(String id) async {
    if (_loggedViews.contains(id)) return;
    _loggedViews.add(id);
    try {
      await _apiService.post('/brand-partners/$id/view', requiresAuth: true);
    } catch (e) {
      debugPrint('Error logging brand partner view event: $e');
    }
  }

  Future<void> _logClickEvent(String id) async {
    try {
      await _apiService.post('/brand-partners/$id/click', requiresAuth: true);
    } catch (e) {
      debugPrint('Error logging brand partner click event: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    if (_isLoading) {
      return _buildShimmerLoading();
    }

    if (_partners.isEmpty) {
      return const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: Text(
            'Brand Partners',
            style: AppTypography.title.copyWith(
              color: AppColor.textHeading,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        SizedBox(
          height: 180,
          child: PageView.builder(
            controller: _pageController,
            onPageChanged: (index) {
              setState(() {
                _currentPage = index;
              });
              if (_partners.isNotEmpty) {
                final realIndex = index % _partners.length;
                _logViewEvent(_partners[realIndex].id);
              }
            },
            itemCount: 10000,
            itemBuilder: (context, index) {
              final realIndex = index % _partners.length;
              final partner = _partners[realIndex];
              return GestureDetector(
                onTap: () {
                  _logClickEvent(partner.id);
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => BrandPartnerDetailsScreen(partnerId: partner.id),
                    ),
                  ).then((_) {
                    _startAutoScroll(); // restart auto scroll when coming back
                  });
                },
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.1),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: Stack(
                      children: [
                        // Cover Image background
                        Positioned.fill(
                          child: partner.coverImageUrl.isNotEmpty
                              ? Image.network(
                                  partner.coverImageUrl,
                                  fit: BoxFit.cover,
                                  errorBuilder: (context, error, stackTrace) => Container(
                                    color: AppColor.primary.withValues(alpha: 0.8),
                                  ),
                                )
                              : Container(
                                  color: AppColor.primary.withValues(alpha: 0.8),
                                ),
                        ),
                        // Semi-transparent gradient overlay for readability
                        Positioned.fill(
                          child: Container(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  Colors.transparent,
                                  Colors.black.withValues(alpha: 0.85),
                                ],
                              ),
                            ),
                          ),
                        ),
                        // Brand Info
                        Positioned(
                          left: 16,
                          right: 16,
                          bottom: 16,
                          child: Row(
                            children: [
                              // Brand Logo
                              Container(
                                width: 50,
                                height: 50,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(color: Colors.white, width: 2),
                                  color: Colors.white,
                                ),
                                child: ClipOval(
                                  child: partner.logoUrl.isNotEmpty
                                      ? Image.network(
                                          partner.logoUrl,
                                          fit: BoxFit.cover,
                                          errorBuilder: (context, error, stackTrace) => Icon(
                                            Icons.business,
                                            color: AppColor.primary,
                                          ),
                                        )
                                      : Icon(Icons.business, color: AppColor.primary),
                                ),
                              ),
                              const SizedBox(width: 12),
                              // Text Details
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Row(
                                      children: [
                                        Flexible(
                                          child: Text(
                                            partner.name,
                                            style: AppTypography.bodyLarge.copyWith(
                                              color: Colors.white,
                                              fontWeight: FontWeight.bold,
                                            ),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                        if (partner.isVerified) ...[
                                          const SizedBox(width: 6),
                                          const Icon(
                                            Icons.verified,
                                            color: Colors.blue,
                                            size: 16,
                                          ),
                                        ],
                                      ],
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      partner.offerTitle ?? partner.shortDescription,
                                      style: AppTypography.bodySmall.copyWith(
                                        color: Colors.white.withValues(alpha: 0.9),
                                      ),
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        // Sponsored/Featured Badge
                        if (partner.isSponsored)
                          Positioned(
                            top: 12,
                            right: 12,
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: Colors.black.withValues(alpha: 0.6),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                'Sponsored',
                                style: AppTypography.captionSmall.copyWith(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        if (_partners.length > 1) ...[
          const SizedBox(height: 8),
          // Dots Indicator
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(
              _partners.length,
              (index) {
                final realCurrentPage = _currentPage % _partners.length;
                return Container(
                  width: 8,
                  height: 8,
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: realCurrentPage == index
                        ? AppColor.primary
                        : AppColor.primary.withValues(alpha: 0.3),
                  ),
                );
              },
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildShimmerLoading() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: ShimmerWidget(
            child: Container(
              width: 120,
              height: 20,
              decoration: BoxDecoration(
                color: Colors.grey.shade300,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
          ),
        ),
        Container(
          height: 180,
          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          decoration: BoxDecoration(
            color: Colors.grey.shade300,
            borderRadius: BorderRadius.circular(16),
          ),
          child: ShimmerWidget(
            child: Container(
              decoration: BoxDecoration(
                color: Colors.grey.shade300,
                borderRadius: BorderRadius.circular(16),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
