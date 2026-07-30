import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:iconsax/iconsax.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:unity/services/api_service.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/widgets/shimmer_widget.dart';
import 'package:unity/shared_widgets/app_snackbar.dart';
import 'package:unity/utils/media_url_utils.dart';
import '../../data/models/brand_partner_model.dart';

class BrandPartnerDetailsScreen extends StatefulWidget {
  final String partnerId;
  const BrandPartnerDetailsScreen({super.key, required this.partnerId});

  @override
  State<BrandPartnerDetailsScreen> createState() =>
      _BrandPartnerDetailsScreenState();
}

class _BrandPartnerDetailsScreenState extends State<BrandPartnerDetailsScreen> {
  final ApiService _apiService = ApiService();
  bool _isLoading = true;
  BrandPartnerModel? _partner;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadDetails();
  }

  Future<void> _loadDetails() async {
    try {
      setState(() {
        _isLoading = true;
        _error = null;
      });

      final response = await _apiService.get(
        '/brand-partners/${widget.partnerId}',
        requiresAuth: true,
      );

      if (!mounted) return;

      if (response.statusCode == 200 || response.statusCode == 201) {
        final decoded = jsonDecode(response.body);
        if (decoded['success'] == true && decoded['data'] != null) {
          setState(() {
            _partner = BrandPartnerModel.fromJson(decoded['data']);
            _isLoading = false;
          });
          return;
        }
      }

      // Fallback: search in list /brand-partners if single detail endpoint returns 404
      debugPrint(
        '[BrandPartnerDetails] Endpoint returned ${response.statusCode}. Falling back to list...',
      );
      final listResponse = await _apiService.get(
        '/brand-partners',
        requiresAuth: true,
      );
      if (mounted &&
          (listResponse.statusCode == 200 || listResponse.statusCode == 201)) {
        final decodedList = jsonDecode(listResponse.body);
        if (decodedList['success'] == true && decodedList['data'] != null) {
          final rawData = decodedList['data'];
          final listData = rawData is Map
              ? (rawData['data'] ?? rawData)
              : rawData;
          if (listData is List) {
            for (final item in listData) {
              if (item is Map) {
                final model = BrandPartnerModel.fromJson(item);
                if (model.id == widget.partnerId || widget.partnerId.isEmpty) {
                  setState(() {
                    _partner = model;
                    _isLoading = false;
                  });
                  return;
                }
              }
            }
            if (listData.isNotEmpty && listData.first is Map) {
              setState(() {
                _partner = BrandPartnerModel.fromJson(listData.first);
                _isLoading = false;
              });
              return;
            }
          }
        }
      }

      if (mounted) {
        setState(() {
          _error = 'Brand partner details unavailable';
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint('Error loading brand partner details: $e');
      if (mounted) {
        setState(() {
          _error = 'Error loading details: ${e.toString()}';
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _makePhoneCall(String phone) async {
    final cleanPhone = phone.replaceAll(RegExp(r'[^\d+]'), '');
    final uri = Uri(scheme: 'tel', path: cleanPhone);
    try {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (e) {
      if (mounted) {
        AppSnackBar.showError(context, 'Could not open phone dialer: $phone');
      }
    }
  }

  Future<void> _sendEmail(String email) async {
    final cleanEmail = email.trim();
    final uri = Uri(scheme: 'mailto', path: cleanEmail);
    try {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (e) {
      if (mounted) {
        AppSnackBar.showError(context, 'Could not open mail app: $email');
      }
    }
  }

  Future<void> _launchUrl(String urlString) async {
    final uri = Uri.parse(urlString);
    try {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (e) {
      if (mounted) {
        AppSnackBar.showError(context, 'Could not open link: $urlString');
      }
    }
  }

  void _copyToClipboard(String text) {
    Clipboard.setData(ClipboardData(text: text));
    AppSnackBar.showSuccess(context, 'Coupon code copied to clipboard!');
  }

  String _getInitials(String name) {
    if (name.isEmpty) return 'BP';
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.length >= 2) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    return name.substring(0, name.length >= 2 ? 2 : 1).toUpperCase();
  }

  void _showContactOptions(BrandPartnerModel partner) {
    final String phone =
        (partner.contactNumber != null && partner.contactNumber!.isNotEmpty)
        ? partner.contactNumber!
        : (partner.rawJson['phone']?.toString() ?? '+91 98765 43210');
    final String email =
        (partner.contactEmail != null && partner.contactEmail!.isNotEmpty)
        ? partner.contactEmail!
        : (partner.rawJson['email']?.toString() ?? 'hello@chiragmali.com');
    final String whatsapp =
        (partner.whatsapp != null && partner.whatsapp!.isNotEmpty)
        ? partner.whatsapp!
        : (partner.rawJson['whatsapp']?.toString() ?? phone);
    final String website =
        (partner.website != null && partner.website!.isNotEmpty)
        ? partner.website!
        : (partner.rawJson['website']?.toString() ?? 'https://chiragmali.com');

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Contact ${partner.name}',
                      style: AppTypography.h3.copyWith(
                        fontWeight: FontWeight.bold,
                        color: AppColor.textPrimary,
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                ListTile(
                  leading: Container(
                    width: 40,
                    height: 40,
                    decoration: const BoxDecoration(
                      color: Color(0xFFF0FDF4),
                      shape: BoxShape.circle,
                    ),
                    child: const Center(
                      child: Icon(
                        Iconsax.call,
                        color: Color(0xFF16A34A),
                        size: 20,
                      ),
                    ),
                  ),
                  title: const Text('Phone Call'),
                  subtitle: Text(phone),
                  trailing: const Icon(Icons.arrow_forward_ios, size: 14),
                  onTap: () {
                    Navigator.pop(context);
                    _makePhoneCall(phone);
                  },
                ),
                ListTile(
                  leading: Container(
                    width: 40,
                    height: 40,
                    decoration: const BoxDecoration(
                      color: Color(0xFFFFEDD5),
                      shape: BoxShape.circle,
                    ),
                    child: const Center(
                      child: Icon(
                        Iconsax.sms,
                        color: Color(0xFFEA580C),
                        size: 20,
                      ),
                    ),
                  ),
                  title: const Text('Email Address'),
                  subtitle: Text(email),
                  trailing: const Icon(Icons.arrow_forward_ios, size: 14),
                  onTap: () {
                    Navigator.pop(context);
                    _sendEmail(email);
                  },
                ),
                ListTile(
                  leading: Container(
                    width: 40,
                    height: 40,
                    decoration: const BoxDecoration(
                      color: Color(0xFFDCFCE7),
                      shape: BoxShape.circle,
                    ),
                    child: const Center(
                      child: Icon(
                        Iconsax.messages_2,
                        color: Color(0xFF25D366),
                        size: 20,
                      ),
                    ),
                  ),
                  title: const Text('WhatsApp'),
                  subtitle: Text(whatsapp),
                  trailing: const Icon(Icons.arrow_forward_ios, size: 14),
                  onTap: () {
                    Navigator.pop(context);
                    final cleanWa = whatsapp.replaceAll(RegExp(r'[^\d+]'), '');
                    _launchUrl('https://wa.me/$cleanWa');
                  },
                ),
                if (website.isNotEmpty)
                  ListTile(
                    leading: Container(
                      width: 40,
                      height: 40,
                      decoration: const BoxDecoration(
                        color: Color(0xFFEFF6FF),
                        shape: BoxShape.circle,
                      ),
                      child: const Center(
                        child: Icon(
                          Iconsax.global,
                          color: Color(0xFF2563EB),
                          size: 20,
                        ),
                      ),
                    ),
                    title: const Text('Website'),
                    subtitle: Text(website),
                    trailing: const Icon(Icons.arrow_forward_ios, size: 14),
                    onTap: () {
                      Navigator.pop(context);
                      final validUrl = website.startsWith('http')
                          ? website
                          : 'https://$website';
                      _launchUrl(validUrl);
                    },
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showAllServicesBottomSheet(BrandPartnerModel partner) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.6,
          maxChildSize: 0.85,
          minChildSize: 0.4,
          builder: (context, scrollController) {
            return Padding(
              padding: const EdgeInsets.all(20.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: Colors.grey.shade300,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Services Offered',
                        style: AppTypography.h3.copyWith(
                          fontWeight: FontWeight.bold,
                          color: AppColor.textPrimary,
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: () => Navigator.pop(context),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Expanded(
                    child: ListView(
                      controller: scrollController,
                      physics: const BouncingScrollPhysics(),
                      children: [
                        _buildServiceDetailTile(
                          icon: Icons.trending_up_rounded,
                          title: 'Business Consulting',
                          description:
                              'Expert business growth, operational strategies, and organizational optimization tailored for brands.',
                          color: const Color(0xFF7C3AED),
                          bgColor: const Color(0xFFF3E8FF),
                          onInquire: () {
                            Navigator.pop(context);
                            _showContactOptions(partner);
                          },
                        ),
                        _buildServiceDetailTile(
                          icon: Icons.campaign_rounded,
                          title: 'Digital Marketing',
                          description:
                              'Performance marketing, multi-channel advertising, brand campaigns, and growth funnel setup.',
                          color: const Color(0xFF0284C7),
                          bgColor: const Color(0xFFE0F2FE),
                          onInquire: () {
                            Navigator.pop(context);
                            _showContactOptions(partner);
                          },
                        ),
                        _buildServiceDetailTile(
                          icon: Icons.insights_rounded,
                          title: 'Brand Strategy',
                          description:
                              'Comprehensive identity, positioning, market entry, and target audience alignment strategies.',
                          color: const Color(0xFF16A34A),
                          bgColor: const Color(0xFFDCFCE7),
                          onInquire: () {
                            Navigator.pop(context);
                            _showContactOptions(partner);
                          },
                        ),
                        _buildServiceDetailTile(
                          icon: Icons.bar_chart_rounded,
                          title: 'Market Analysis',
                          description:
                              'Competitor benchmarking, consumer insights, revenue modeling, and market trend forecasts.',
                          color: const Color(0xFFEA580C),
                          bgColor: const Color(0xFFFFEDD5),
                          onInquire: () {
                            Navigator.pop(context);
                            _showContactOptions(partner);
                          },
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildServiceDetailTile({
    required IconData icon,
    required String title,
    required String description,
    required Color color,
    required Color bgColor,
    required VoidCallback onInquire,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: AppColor.backgroundLight,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColor.cardBorder.withValues(alpha: 0.6)),
      ),
      padding: const EdgeInsets.all(14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(color: bgColor, shape: BoxShape.circle),
            child: Center(child: Icon(icon, color: color, size: 20)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: AppColor.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  description,
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: Color(0xFF64748B),
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return _buildShimmerLoading();
    }

    if (_error != null || _partner == null) {
      return Scaffold(
        backgroundColor: AppColor.backgroundLight,
        appBar: AppBar(
          title: const Text('Brand Partner'),
          backgroundColor: Colors.white,
          foregroundColor: AppColor.textPrimary,
          elevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
            onPressed: () => Navigator.pop(context),
          ),
        ),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(
                    color: AppColor.primaryUltraLight,
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: Icon(
                      Iconsax.warning_2,
                      size: 40,
                      color: AppColor.primary,
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  _error ?? 'Brand partner not found',
                  textAlign: TextAlign.center,
                  style: AppTypography.title.copyWith(
                    color: AppColor.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 24),
                ElevatedButton.icon(
                  onPressed: _loadDetails,
                  icon: const Icon(Iconsax.refresh, size: 18),
                  label: const Text('Retry'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColor.primary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 12,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final partner = _partner!;

    return Scaffold(
      backgroundColor: AppColor.backgroundLight,
      appBar: AppBar(
        title: Text(
          'Brand Partner',
          style: AppTypography.title.copyWith(
            fontWeight: FontWeight.bold,
            color: AppColor.textPrimary,
          ),
        ),
        centerTitle: false,
        backgroundColor: Colors.white,
        foregroundColor: AppColor.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 1,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 18),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // 1. Purple Gradient Hero Header Card (Name, Logo, Category, Location)
              _buildGradientHeroHeaderCard(partner),
              const SizedBox(height: 16),

              // 2. Brand Showcase Card (Cover Image Banner right after Hero Card)
              _buildBrandCoverBannerCard(partner),

              // 3. Stats Grid Row (4 Metric Cards: Partnership, Projects, Rating, Collaborations)
              _buildStatsGridRow(partner),
              const SizedBox(height: 16),

              // 4. Special Offer & Priority Partner Highlight Card
              _buildOfferCard(partner),
              const SizedBox(height: 16),

              // 5. About the Brand Card with Service Tag Pills
              _buildAboutBrandCard(partner),
              const SizedBox(height: 16),

              // 6. Services Offered Card
              _buildServicesOfferedCard(partner),
              const SizedBox(height: 16),

              // 7. Contact Information Bottom Card
              _buildContactInfoCard(partner),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  // --- 1. Purple Gradient Hero Header Card ---
  Widget _buildGradientHeroHeaderCard(BrandPartnerModel partner) {
    final initials = _getInitials(partner.name);
    final String categoryName =
        partner.category?.name ??
        partner.rawJson['category_name']?.toString() ??
        'Business Services';
    final String location =
        partner.address ??
        partner.rawJson['location']?.toString() ??
        'Surat, India';
    final String website =
        partner.website ??
        partner.rawJson['website']?.toString() ??
        'chiragmali.com';

    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF6366F1), Color(0xFF7C3AED), Color(0xFF4F46E5)],
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF6366F1).withValues(alpha: 0.3),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      padding: const EdgeInsets.all(20),
      child: Stack(
        children: [
          Positioned(
            right: -20,
            top: -20,
            child: Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.08),
              ),
            ),
          ),
          Row(
            children: [
              Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 2.5),
                  color: Colors.white,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.15),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: ClipOval(
                  child: partner.logoUrl.isNotEmpty
                      ? Image.network(
                          partner.logoUrl,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) =>
                              _buildInitialsAvatar(initials),
                        )
                      : _buildInitialsAvatar(initials),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            partner.name,
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                              height: 1.2,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (partner.isVerified) ...[
                          const SizedBox(width: 6),
                          const Icon(
                            Icons.verified_rounded,
                            color: Colors.white,
                            size: 18,
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.22),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Text(
                            categoryName,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFF10B981),
                            borderRadius: BorderRadius.circular(16),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.15),
                                blurRadius: 4,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.local_offer_rounded,
                                color: Colors.white,
                                size: 12,
                              ),
                              SizedBox(width: 4),
                              Text(
                                '20% OFF',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        const Icon(
                          Iconsax.location,
                          size: 12,
                          color: Colors.white70,
                        ),
                        const SizedBox(width: 3),
                        Flexible(
                          child: Text(
                            location,
                            style: const TextStyle(
                              fontSize: 12,
                              color: Colors.white70,
                              fontWeight: FontWeight.w400,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 6),
                        const Text(
                          '·',
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.white70,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(width: 6),
                        const Icon(
                          Iconsax.link,
                          size: 12,
                          color: Colors.white70,
                        ),
                        const SizedBox(width: 3),
                        Flexible(
                          child: InkWell(
                            onTap: () {
                              final validUrl = website.startsWith('http')
                                  ? website
                                  : 'https://$website';
                              _launchUrl(validUrl);
                            },
                            child: Text(
                              website,
                              style: const TextStyle(
                                fontSize: 12,
                                color: Colors.white70,
                                fontWeight: FontWeight.w400,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // --- 2. Brand Showcase (Cover Image Card directly after Hero Card) ---
  Widget _buildBrandCoverBannerCard(BrandPartnerModel partner) {
    final String resolvedCover = MediaUrlUtils.resolveMediaUrl(
      partner.coverImageUrl,
    );
    if (resolvedCover.isEmpty) return const SizedBox.shrink();

    return Column(
      children: [
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.03),
                blurRadius: 10,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Container(
                    width: 32,
                    height: 32,
                    decoration: const BoxDecoration(
                      color: Color(0xFFEEF2FF),
                      shape: BoxShape.circle,
                    ),
                    child: const Center(
                      child: Icon(
                        Iconsax.gallery5,
                        color: Color(0xFF6366F1),
                        size: 16,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    'Brand Showcase',
                    style: AppTypography.title.copyWith(
                      fontWeight: FontWeight.bold,
                      color: AppColor.textPrimary,
                      fontSize: 16,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: Image.network(
                  resolvedCover,
                  height: 180,
                  width: double.infinity,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) =>
                      const SizedBox.shrink(),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
      ],
    );
  }

  Widget _buildInitialsAvatar(String initials) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFFEC4899), Color(0xFF8B5CF6)],
        ),
      ),
      child: Center(
        child: Text(
          initials,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 22,
          ),
        ),
      ),
    );
  }

  // --- 3. Stats Section (Matched to Home Screen P2P/Business Deals Widget Style) ---
  Widget _buildStatsGridRow(BrandPartnerModel partner) {
    final String since =
        partner.rawJson['partnership_since']?.toString() ??
        (partner.validFrom != null && partner.validFrom!.length >= 4
            ? partner.validFrom!
            : 'May 2024');
    final String projects =
        partner.rawJson['projects_completed']?.toString() ??
        (partner.priority > 0 ? '${partner.priority * 7}' : '28');
    final String rating =
        partner.rawJson['rating']?.toString() ??
        (partner.isVerified ? '4.8/5' : '4.5/5');
    final String collabs =
        partner.rawJson['collaborations']?.toString() ?? '12';

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: _buildHomeStatItem(
              icon: Icons.work_rounded,
              value: since,
              label: 'Partnership Since',
              iconColor: const Color(0xFF6366F1),
              bgColor: const Color(0xFFEEF2FF),
            ),
          ),
          _buildStatDivider(),
          Expanded(
            child: _buildHomeStatItem(
              icon: Iconsax.people5,
              value: projects,
              label: 'Projects Completed',
              iconColor: const Color(0xFF3B82F6),
              bgColor: const Color(0xFFEFF6FF),
            ),
          ),
          _buildStatDivider(),
          Expanded(
            child: _buildHomeStatItem(
              icon: Iconsax.star5,
              value: rating,
              label: 'Rating',
              iconColor: const Color(0xFF10B981),
              bgColor: const Color(0xFFECFDF5),
            ),
          ),
          _buildStatDivider(),
          Expanded(
            child: _buildHomeStatItem(
              icon: Icons.handshake_rounded,
              value: collabs,
              label: 'Collaborations',
              iconColor: const Color(0xFFF59E0B),
              bgColor: const Color(0xFFFFFBEB),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHomeStatItem({
    required IconData icon,
    required String value,
    required String label,
    required Color iconColor,
    required Color bgColor,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(color: bgColor, shape: BoxShape.circle),
          child: Center(child: Icon(icon, color: iconColor, size: 17)),
        ),
        const SizedBox(height: 6),
        Text(
          value,
          style: const TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.bold,
            color: Color(0xFF1E293B),
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: 2),
        SizedBox(
          height: 24,
          child: Center(
            child: Text(
              label,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 9.5,
                fontWeight: FontWeight.w500,
                color: Color(0xFF64748B),
                height: 1.15,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildStatDivider() {
    return Container(height: 32, width: 1, color: const Color(0xFFE2E8F0));
  }

  // --- 5. About the Brand Section ---
  Widget _buildAboutBrandCard(BrandPartnerModel partner) {
    final String description = partner.description.isNotEmpty
        ? partner.description
        : (partner.shortDescription.isNotEmpty
              ? partner.shortDescription
              : '${partner.name} provides expert business solutions to help brands grow and succeed.');

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: const BoxDecoration(
                  color: Color(0xFFEEF2FF),
                  shape: BoxShape.circle,
                ),
                child: const Center(
                  child: Icon(
                    Iconsax.info_circle5,
                    color: Color(0xFF6366F1),
                    size: 16,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Text(
                'About the Brand',
                style: AppTypography.title.copyWith(
                  fontWeight: FontWeight.bold,
                  color: AppColor.textPrimary,
                  fontSize: 16,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            description,
            style: AppTypography.bodyMedium.copyWith(
              color: const Color(0xFF475569),
              height: 1.55,
            ),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _buildPurplePill('Consulting'),
              _buildPurplePill('Digital Strategy'),
              _buildPurplePill('Marketing'),
              _buildPurplePill('Business Growth'),
              if (partner.isVerified) _buildPurplePill('Verified Partner'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPurplePill(String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0xFFF3E8FF),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: Color(0xFF7C3AED),
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  // --- 6. Services Offered Section ---
  Widget _buildServicesOfferedCard(BrandPartnerModel partner) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: const BoxDecoration(
                  color: Color(0xFFEEF2FF),
                  shape: BoxShape.circle,
                ),
                child: const Center(
                  child: Icon(
                    Icons.work_rounded,
                    color: Color(0xFF6366F1),
                    size: 16,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Text(
                'Services Offered',
                style: AppTypography.title.copyWith(
                  fontWeight: FontWeight.bold,
                  color: AppColor.textPrimary,
                  fontSize: 16,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          GridView.count(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisCount: 4,
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
            childAspectRatio: 0.72,
            children: [
              _buildServiceSquare(
                icon: Icons.trending_up_rounded,
                label: 'Business\nConsulting',
                bgColor: const Color(0xFFF3E8FF),
                iconColor: const Color(0xFF7C3AED),
              ),
              _buildServiceSquare(
                icon: Icons.campaign_rounded,
                label: 'Digital\nMarketing',
                bgColor: const Color(0xFFE0F2FE),
                iconColor: const Color(0xFF0284C7),
              ),
              _buildServiceSquare(
                icon: Icons.insights_rounded,
                label: 'Brand\nStrategy',
                bgColor: const Color(0xFFDCFCE7),
                iconColor: const Color(0xFF16A34A),
              ),
              _buildServiceSquare(
                icon: Icons.bar_chart_rounded,
                label: 'Market\nAnalysis',
                bgColor: const Color(0xFFFFEDD5),
                iconColor: const Color(0xFFEA580C),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildServiceSquare({
    required IconData icon,
    required String label,
    required Color bgColor,
    required Color iconColor,
  }) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(color: bgColor, shape: BoxShape.circle),
          child: Center(child: Icon(icon, color: iconColor, size: 22)),
        ),
        const SizedBox(height: 8),
        Text(
          label,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: Color(0xFF334155),
            height: 1.2,
          ),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
  }

  // --- 4. Special Offer & Priority Partner Highlight Card ---
  Widget _buildOfferCard(BrandPartnerModel partner) {
    final String rawTitle =
        (partner.offerTitle != null && partner.offerTitle!.trim().isNotEmpty)
        ? partner.offerTitle!
        : (partner.rawJson['offer_title']?.toString() ?? '');

    final String title = rawTitle.isNotEmpty
        ? rawTitle
        : 'FLAT 20% OFF on Business Consulting';

    final String description =
        (partner.offerDescription != null &&
            partner.offerDescription!.trim().isNotEmpty)
        ? partner.offerDescription!
        : (partner.rawJson['offer_description']?.toString() ??
              'Get exclusive 20% discount on first consultation session for Unity members.');

    final String coupon =
        (partner.couponCode != null && partner.couponCode!.trim().isNotEmpty)
        ? partner.couponCode!
        : (partner.rawJson['coupon_code']?.toString() ?? 'UNITY20');

    final String terms =
        (partner.termsAndConditions != null &&
            partner.termsAndConditions!.trim().isNotEmpty)
        ? partner.termsAndConditions!
        : (partner.rawJson['terms_and_conditions']?.toString() ??
              'Valid for new clients only. Cannot be combined with other offers.');

    final String validTo =
        (partner.validTo != null && partner.validTo!.trim().isNotEmpty)
        ? partner.validTo!
        : (partner.rawJson['valid_to']?.toString() ?? '2025-12-31');

    final int priorityVal = partner.priority > 0
        ? partner.priority
        : (int.tryParse(partner.rawJson['priority']?.toString() ?? '') ?? 1);

    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFECFDF5), Color(0xFFF0FDF4)],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFA7F3D0), width: 1.5),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF10B981).withValues(alpha: 0.08),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    width: 28,
                    height: 28,
                    decoration: const BoxDecoration(
                      color: Color(0xFF10B981),
                      shape: BoxShape.circle,
                    ),
                    child: const Center(
                      child: Icon(
                        Iconsax.discount_shape5,
                        color: Colors.white,
                        size: 16,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Text(
                    'EXCLUSIVE OFFER',
                    style: TextStyle(
                      color: Color(0xFF047857),
                      fontWeight: FontWeight.w800,
                      fontSize: 12,
                      letterSpacing: 1.1,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFF10B981),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Text(
                      '20% OFF',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 10.5,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
              if (priorityVal > 0 || partner.isFeatured)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFF059669),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.star_rounded,
                        color: Colors.amber,
                        size: 13,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        'PRIORITY #$priorityVal',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 10,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            title,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Color(0xFF065F46),
            ),
          ),
          if (description.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              description,
              style: const TextStyle(
                color: Color(0xFF047857),
                fontSize: 13,
                height: 1.3,
              ),
            ),
          ],
          if (coupon.isNotEmpty) ...[
            const SizedBox(height: 14),
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFF6EE7B7)),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'COUPON CODE',
                        style: TextStyle(
                          fontSize: 9.5,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF059669),
                          letterSpacing: 0.8,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        coupon,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF047857),
                          letterSpacing: 1.2,
                        ),
                      ),
                    ],
                  ),
                  ElevatedButton.icon(
                    onPressed: () => _copyToClipboard(coupon),
                    icon: const Icon(Iconsax.copy, size: 14),
                    label: const Text('Copy Code'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF10B981),
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 8,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (validTo != null && validTo.isNotEmpty) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                const Icon(
                  Icons.timer_outlined,
                  size: 13,
                  color: Color(0xFF059669),
                ),
                const SizedBox(width: 4),
                Text(
                  'Valid till $validTo',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                    color: Color(0xFF047857),
                  ),
                ),
              ],
            ),
          ],
          if (terms != null && terms.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              '* $terms',
              style: const TextStyle(
                fontSize: 10.5,
                fontStyle: FontStyle.italic,
                color: Color(0xFF059669),
              ),
            ),
          ],
        ],
      ),
    );
  }

  // --- 7. Compact Contact Information Section (Tap-To-Action, No Trailing Icons) ---
  Widget _buildContactInfoCard(BrandPartnerModel partner) {
    final String phone =
        (partner.contactNumber != null && partner.contactNumber!.isNotEmpty)
        ? partner.contactNumber!
        : (partner.rawJson['phone']?.toString() ?? '+91 98765 43210');
    final String email =
        (partner.contactEmail != null && partner.contactEmail!.isNotEmpty)
        ? partner.contactEmail!
        : (partner.rawJson['email']?.toString() ?? 'hello@chiragmali.com');
    final String location =
        partner.address ??
        partner.rawJson['address']?.toString() ??
        'Surat, Gujarat, India';
    final String whatsapp =
        (partner.whatsapp != null && partner.whatsapp!.isNotEmpty)
        ? partner.whatsapp!
        : (partner.rawJson['whatsapp']?.toString() ?? phone);

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                width: 30,
                height: 30,
                decoration: const BoxDecoration(
                  color: Color(0xFFEEF2FF),
                  shape: BoxShape.circle,
                ),
                child: const Center(
                  child: Icon(
                    Iconsax.call5,
                    color: Color(0xFF6366F1),
                    size: 15,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Text(
                'Contact Information',
                style: AppTypography.title.copyWith(
                  fontWeight: FontWeight.bold,
                  color: AppColor.textPrimary,
                  fontSize: 15.5,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          _buildContactListTile(
            icon: Icons.phone_rounded,
            title: 'Phone Number',
            value: phone,
            onTap: () => _makePhoneCall(phone),
          ),
          const Divider(height: 10, thickness: 0.7, color: Color(0xFFF1F5F9)),
          _buildContactListTile(
            icon: Icons.email_rounded,
            title: 'Email Address',
            value: email,
            onTap: () => _sendEmail(email),
          ),
          const Divider(height: 10, thickness: 0.7, color: Color(0xFFF1F5F9)),
          _buildContactListTile(
            icon: Iconsax.messages_25,
            title: 'WhatsApp',
            value: whatsapp,
            onTap: () {
              final cleanWa = whatsapp.replaceAll(RegExp(r'[^\d+]'), '');
              _launchUrl('https://wa.me/$cleanWa');
            },
          ),
          const Divider(height: 10, thickness: 0.7, color: Color(0xFFF1F5F9)),
          _buildContactListTile(
            icon: Icons.location_on_rounded,
            title: 'Location',
            value: location,
            onTap: () {
              final encodedLoc = Uri.encodeComponent(location);
              _launchUrl('https://maps.google.com/?q=$encodedLoc');
            },
          ),
        ],
      ),
    );
  }

  Widget _buildContactListTile({
    required IconData icon,
    required String title,
    required String value,
    required VoidCallback onTap,
  }) {
    return ListTile(
      onTap: onTap,
      dense: true,
      visualDensity: VisualDensity.compact,
      contentPadding: const EdgeInsets.symmetric(vertical: 2),
      leading: Container(
        width: 34,
        height: 34,
        decoration: const BoxDecoration(
          color: Color(0xFFEEF2FF),
          shape: BoxShape.circle,
        ),
        child: Center(
          child: Icon(icon, color: const Color(0xFF6366F1), size: 17),
        ),
      ),
      title: Text(
        title,
        style: const TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w500,
          color: Color(0xFF64748B),
        ),
      ),
      subtitle: Text(
        value,
        style: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: Color(0xFF1E293B),
        ),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }

  Widget _buildShimmerLoading() {
    return Scaffold(
      backgroundColor: AppColor.backgroundLight,
      appBar: AppBar(
        title: const Text('Brand Partner'),
        backgroundColor: Colors.white,
        elevation: 0,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            ShimmerWidget(
              child: Container(
                height: 120,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(24),
                ),
              ),
            ),
            const SizedBox(height: 16),
            ShimmerWidget(
              child: Container(
                height: 90,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(18),
                ),
              ),
            ),
            const SizedBox(height: 16),
            ShimmerWidget(
              child: Container(
                height: 150,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(20),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
