import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:unity/services/api_service.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/widgets/shimmer_widget.dart';
import 'package:unity/shared_widgets/app_snackbar.dart';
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
      debugPrint('[BrandPartnerDetails] Endpoint returned ${response.statusCode}. Falling back to list...');
      final listResponse = await _apiService.get('/brand-partners', requiresAuth: true);
      if (mounted && (listResponse.statusCode == 200 || listResponse.statusCode == 201)) {
        final decodedList = jsonDecode(listResponse.body);
        if (decodedList['success'] == true && decodedList['data'] != null) {
          final rawData = decodedList['data'];
          final listData = rawData is Map ? (rawData['data'] ?? rawData) : rawData;
          if (listData is List) {
            for (final item in listData) {
              if (item is Map<String, dynamic>) {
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
            // If list is not empty and ID didn't match, show first partner
            if (listData.isNotEmpty && listData.first is Map<String, dynamic>) {
              setState(() {
                _partner = BrandPartnerModel.fromJson(listData.first as Map<String, dynamic>);
                _isLoading = false;
              });
              return;
            }
          }
        }
      }

      if (mounted) {
        setState(() {
          _error = 'Brand offer details unavailable';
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

  Future<void> _launchUrl(String urlString) async {
    final uri = Uri.parse(urlString);
    try {
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      } else {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      }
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

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return _buildShimmerLoading();
    }

    if (_error != null || _partner == null) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Brand Partner Details'),
          backgroundColor: Colors.white,
          foregroundColor: AppColor.textHeading,
          elevation: 0,
        ),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.error_outline, size: 64, color: AppColor.error),
                const SizedBox(height: 16),
                Text(
                  _error ?? 'Brand partner not found',
                  textAlign: TextAlign.center,
                  style: AppTypography.bodyMedium.copyWith(
                    color: AppColor.textSecondary,
                  ),
                ),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: _loadDetails,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColor.primary,
                    foregroundColor: Colors.white,
                  ),
                  child: const Text('Retry'),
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
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Header Image with Back button and profile card overlay
            Stack(
              clipBehavior: Clip.none,
              children: [
                // Cover Image
                Container(
                  height: 220,
                  width: double.infinity,
                  color: AppColor.primary,
                  child: partner.coverImageUrl.isNotEmpty
                      ? Image.network(
                          partner.coverImageUrl,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) =>
                              Container(color: AppColor.primary),
                        )
                      : null,
                ),
                // Gradient Overlay
                Positioned.fill(
                  child: Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.black.withValues(alpha: 0.3),
                          Colors.transparent,
                          Colors.black.withValues(alpha: 0.5),
                        ],
                      ),
                    ),
                  ),
                ),
                // Back Button
                Positioned(
                  top: MediaQuery.of(context).padding.top + 8,
                  left: 16,
                  child: CircleAvatar(
                    backgroundColor: Colors.black.withValues(alpha: 0.4),
                    child: IconButton(
                      icon: const Icon(Icons.arrow_back, color: Colors.white),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ),
                ),
                // Profile Card
                Positioned(
                  left: 16,
                  right: 16,
                  bottom: -170,
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.06),
                          blurRadius: 12,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          children: [
                            // Logo
                            Container(
                              width: 60,
                              height: 60,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: Colors.white,
                                  width: 3,
                                ),
                                color: Colors.white,
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.1),
                                    blurRadius: 6,
                                  ),
                                ],
                              ),
                              child: ClipOval(
                                child: partner.logoUrl.isNotEmpty
                                    ? Image.network(
                                        partner.logoUrl,
                                        fit: BoxFit.cover,
                                        errorBuilder:
                                            (context, error, stackTrace) =>
                                                Icon(
                                                  Icons.business,
                                                  color: AppColor.primary,
                                                ),
                                      )
                                    : Icon(
                                        Icons.business,
                                        color: AppColor.primary,
                                      ),
                              ),
                            ),
                            const SizedBox(width: 16),
                            // Name & Verification & Category
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Flexible(
                                        child: Text(
                                          partner.name,
                                          style: AppTypography.h3.copyWith(
                                            fontWeight: FontWeight.bold,
                                            color: AppColor.textHeading,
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
                                          size: 20,
                                        ),
                                      ],
                                    ],
                                  ),
                                  if (partner.category != null) ...[
                                    const SizedBox(height: 6),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 4,
                                      ),
                                      decoration: BoxDecoration(
                                        color: AppColor.primaryUltraLight,
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: Text(
                                        partner.category!.name,
                                        style: AppTypography.caption.copyWith(
                                          color: AppColor.primary,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 20),
                        // Quick Action Buttons
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          children: [
                            if (partner.website != null &&
                                partner.website!.isNotEmpty)
                              _buildActionCircle(
                                icon: Icons.language,
                                label: 'Website',
                                color: Colors.blue,
                                onTap: () => _launchUrl(partner.website!),
                              ),
                            if (partner.contactNumber != null &&
                                partner.contactNumber!.isNotEmpty)
                              _buildActionCircle(
                                icon: Icons.phone,
                                label: 'Call',
                                color: Colors.green,
                                onTap: () =>
                                    _launchUrl('tel:${partner.contactNumber}'),
                              ),
                            if (partner.contactEmail != null &&
                                partner.contactEmail!.isNotEmpty)
                              _buildActionCircle(
                                icon: Icons.email,
                                label: 'Email',
                                color: Colors.orange,
                                onTap: () => _launchUrl(
                                  'mailto:${partner.contactEmail}',
                                ),
                              ),
                            if (partner.whatsapp != null &&
                                partner.whatsapp!.isNotEmpty)
                              _buildActionCircle(
                                icon: Icons.chat,
                                label: 'WhatsApp',
                                color: const Color(0xFF25D366),
                                onTap: () => _launchUrl(
                                  'https://wa.me/${partner.whatsapp}',
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(
              height: 186,
            ), // Spacer for the overlapping profile card
            // Offer block (if present)
            if (partner.offerTitle != null && partner.offerTitle!.isNotEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                child: Container(
                  decoration: BoxDecoration(
                    color: AppColor.successLight.withValues(alpha: 0.4),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: AppColor.success.withValues(alpha: 0.3),
                      width: 1.5,
                    ),
                  ),
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.local_offer,
                            color: AppColor.success,
                            size: 24,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'Special Offer',
                            style: AppTypography.title.copyWith(
                              color: AppColor.success,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(
                        partner.offerTitle!,
                        style: AppTypography.bodyLarge.copyWith(
                          fontWeight: FontWeight.bold,
                          color: AppColor.textHeading,
                        ),
                      ),
                      if (partner.offerDescription != null &&
                          partner.offerDescription!.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Text(
                          partner.offerDescription!,
                          style: AppTypography.bodyMedium.copyWith(
                            color: AppColor.textBody,
                          ),
                        ),
                      ],
                      if (partner.couponCode != null &&
                          partner.couponCode!.isNotEmpty) ...[
                        const SizedBox(height: 16),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 12,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: AppColor.success.withValues(alpha: 0.5),
                              width: 1.5,
                            ),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'COUPON CODE',
                                    style: AppTypography.captionSmall.copyWith(
                                      color: AppColor.textSecondary,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    partner.couponCode!,
                                    style: AppTypography.title.copyWith(
                                      color: AppColor.success,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 1.2,
                                    ),
                                  ),
                                ],
                              ),
                              ElevatedButton.icon(
                                onPressed: () =>
                                    _copyToClipboard(partner.couponCode!),
                                icon: const Icon(Icons.copy, size: 16),
                                label: const Text('Copy'),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColor.success,
                                  foregroundColor: Colors.white,
                                  elevation: 0,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),

            // About Section
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.03),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'About the Brand',
                      style: AppTypography.title.copyWith(
                        fontWeight: FontWeight.bold,
                        color: AppColor.textHeading,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      partner.description.isNotEmpty
                          ? partner.description
                          : partner.shortDescription,
                      style: AppTypography.bodyMedium.copyWith(
                        color: AppColor.textBody,
                        height: 1.5,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Address Section (if present)
            if (partner.address != null && partner.address!.trim().isNotEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.03),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Office Address',
                        style: AppTypography.title.copyWith(
                          fontWeight: FontWeight.bold,
                          color: AppColor.textHeading,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            Icons.location_on,
                            color: AppColor.primary,
                            size: 20,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              partner.address!.trim(),
                              style: AppTypography.bodyMedium.copyWith(
                                color: AppColor.textBody,
                                height: 1.4,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildActionCircle({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: color, size: 24),
          ),
          const SizedBox(height: 6),
          Text(
            label,
            style: AppTypography.bodySmall.copyWith(
              color: AppColor.textSecondary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildShimmerLoading() {
    return Scaffold(
      backgroundColor: AppColor.backgroundLight,
      body: Column(
        children: [
          // Header Cover image shimmer
          ShimmerWidget(
            child: Container(height: 240, color: Colors.grey.shade300),
          ),
          // Content block shimmer
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  ShimmerWidget(
                    child: Container(
                      height: 120,
                      decoration: BoxDecoration(
                        color: Colors.grey.shade300,
                        borderRadius: BorderRadius.circular(20),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  ShimmerWidget(
                    child: Container(
                      height: 150,
                      decoration: BoxDecoration(
                        color: Colors.grey.shade300,
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
