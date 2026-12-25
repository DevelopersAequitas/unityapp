import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../core/services/activity_limits_service.dart';
import '../../../../core/theme/app_color.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/app_common_bar.dart';
import '../../../../core/widgets/app_gradient_background.dart';
import '../../../../core/widgets/app_snack_bar.dart';
import '../../../../core/di/app_dependencies.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../auth/domain/entities/user_entity.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/entities/brand_partner_entity.dart';
import '../../domain/usecases/get_brand_partner_detail_usecase.dart';
import '../../domain/usecases/record_brand_partner_click_usecase.dart';
import '../../domain/usecases/record_brand_partner_view_usecase.dart';
import '../bloc/home_bloc.dart';
import '../bloc/home_event.dart';
import '../../../brand_partner/domain/entities/advertiser_dashboard_entity.dart';
import '../../../brand_partner/domain/entities/brand_partner_inquiry_entity.dart';
import '../../../brand_partner/presentation/screens/advertiser_dashboard_screen.dart';

/// Full-screen details page for a brand partner.
/// Receives a [BrandPartnerEntity] via Navigator push argument.
class BrandPartnerDetailsScreen extends StatefulWidget {
  final BrandPartnerEntity partner;

  const BrandPartnerDetailsScreen({super.key, required this.partner});

  @override
  State<BrandPartnerDetailsScreen> createState() =>
      _BrandPartnerDetailsScreenState();
}

class _BrandPartnerDetailsScreenState extends State<BrandPartnerDetailsScreen> {
  late BrandPartnerEntity _partner;
  bool _isAboutExpanded = false;

  bool _isOwner = false;
  AdvertiserPartnerItem? _ownerMetrics;
  AdvertiserDashboardEntity? _ownerDashboard;

  BrandPartnerEntity get partner => _partner;

  @override
  void initState() {
    super.initState();
    _partner = widget.partner;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _recordView();
      _fetchFullDetailsIfNeeded();
      _checkOwnershipAndLoadMetrics();
    });
  }

  Future<void> _checkOwnershipAndLoadMetrics() async {
    final currentPartnerId = _partner.id.trim();
    final currentPartnerName = _partner.name.trim().toLowerCase();
    if (currentPartnerId.isEmpty && currentPartnerName.isEmpty) return;

    try {
      final dashboard = await AppDependencies.instance
          .getAdvertiserDashboardUseCase();
      if (!mounted) return;

      AdvertiserPartnerItem? matched;
      for (final p in dashboard.partners) {
        final pId = p.brandPartnerId?.trim() ?? '';
        final pName = p.brandName?.trim().toLowerCase() ?? '';
        if ((pId.isNotEmpty && pId == currentPartnerId) ||
            (pName.isNotEmpty && pName == currentPartnerName)) {
          matched = p;
          break;
        }
      }

      if (matched != null) {
        if (mounted) {
          setState(() {
            _isOwner = true;
            _ownerMetrics = matched;
            _ownerDashboard = dashboard;
          });
        }
        return;
      }

      // Check top-level campaign in dashboard
      final dashBrandName = dashboard.brandName?.trim().toLowerCase() ?? '';
      final dashCompanyName = dashboard.companyName?.trim().toLowerCase() ?? '';
      if ((dashBrandName.isNotEmpty && dashBrandName == currentPartnerName) ||
          (dashCompanyName.isNotEmpty &&
              dashCompanyName == currentPartnerName)) {
        if (mounted) {
          setState(() {
            _isOwner = true;
            _ownerDashboard = dashboard;
            _ownerMetrics = AdvertiserPartnerItem(
              brandPartnerId: currentPartnerId,
              brandName: dashboard.brandName ?? _partner.name,
              totalViews: dashboard.impressions,
              totalClicks: dashboard.clicks,
              uniqueViews: dashboard.uniqueReach,
              ctrPercent: dashboard.ctrPercentage,
              callbackRequests: dashboard.callbackRequests,
              inquiries: dashboard.safeInquiries,
              validFrom: dashboard.validFrom,
              validTo: dashboard.validTo,
            );
          });
        }
        return;
      }
    } catch (_) {
      // Not an advertiser or not logged in, ignore silently
    }

    if (!_isOwner) {
      try {
        final apps = await AppDependencies.instance
            .getMyBrandPartnerApplicationsUseCase();
        for (final a in apps) {
          final aName =
              (a.brandName ?? a.companyName)?.trim().toLowerCase() ?? '';
          if (aName.isNotEmpty && aName == currentPartnerName) {
            if (mounted) {
              setState(() {
                _isOwner = true;
              });
            }
            break;
          }
        }
      } catch (_) {}
    }
  }

  void _navigateToAdvertiserDashboard(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const AdvertiserDashboardScreen()),
    );
  }

  bool _hasViewRecorded = false;

  void _recordView() {
    if (_hasViewRecorded) return;
    _hasViewRecorded = true;
    final id = _partner.id.trim();
    if (id.isEmpty) return;
    try {
      context.read<RecordBrandPartnerViewUseCase>()(id);
    } catch (_) {
      try {
        context.read<HomeBloc>().add(HomeBrandPartnerViewRecorded(id));
      } catch (_) {}
    }
  }

  void _recordClick() {
    final id = _partner.id.trim();
    if (id.isEmpty) return;
    try {
      context.read<RecordBrandPartnerClickUseCase>()(id);
    } catch (_) {
      try {
        context.read<HomeBloc>().add(HomeBrandPartnerClickRecorded(id));
      } catch (_) {}
    }
  }

  Future<void> _fetchFullDetailsIfNeeded() async {
    final id = _partner.id.trim();
    if (id.isEmpty) return;
    if (_partner.description == null || _partner.description!.isEmpty) {
      try {
        final detailed = await context.read<GetBrandPartnerDetailUseCase>()(id);
        if (detailed != null && mounted) {
          setState(() {
            _partner = detailed;
          });
        }
      } catch (_) {}
    }
  }

  // ── Helpers ───────────────────────────────────────────────────────────────────

  Future<void> _launchUrl(String url) async {
    _recordClick();
    final uri = Uri.parse(url.startsWith('http') ? url : 'https://$url');
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  Future<void> _makePhoneCall(String phone) async {
    _recordClick();
    final clean = phone.replaceAll(RegExp(r'[^\d+]'), '');
    await launchUrl(
      Uri(scheme: 'tel', path: clean),
      mode: LaunchMode.externalApplication,
    );
  }

  Future<void> _openWhatsApp(String number) async {
    _recordClick();
    final clean = number.replaceAll(RegExp(r'[^\d+]'), '');
    final uri = Uri.parse('https://wa.me/$clean');
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  Future<void> _sendEmail(String email) async {
    _recordClick();
    await launchUrl(
      Uri(scheme: 'mailto', path: email.trim()),
      mode: LaunchMode.externalApplication,
    );
  }

  void _copyToClipboard(BuildContext context, String text) {
    _recordClick();
    Clipboard.setData(ClipboardData(text: text));
    AppSnackBar.showSuccess(context, 'Copied to clipboard!');
  }

  String _getInitials(String name) {
    if (name.isEmpty) return 'BP';
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.length >= 2) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    return name.substring(0, name.length >= 2 ? 2 : 1).toUpperCase();
  }

  String _formatDate(String? iso) {
    if (iso == null || iso.isEmpty) return '';
    try {
      final dt = DateTime.parse(iso).toLocal();
      const months = [
        'Jan',
        'Feb',
        'Mar',
        'Apr',
        'May',
        'Jun',
        'Jul',
        'Aug',
        'Sep',
        'Oct',
        'Nov',
        'Dec',
      ];
      return '${dt.day} ${months[dt.month - 1]} ${dt.year}';
    } catch (_) {
      return iso;
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return AppGradientBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppCommonBar(
          title: 'Brand Partner',
          showBack: true,
          onBackTap: () => Navigator.pop(context),
          showSearch: false,
          showChat: false,
          showNotifications: false,
          showProfile: false,
        ),
        body: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildHeroCard(context, isDark),
              _buildCoverCard(context, isDark),
              _buildOfferCard(context, isDark),
              _buildAboutCard(context, isDark),
              _buildContactAndLocationCard(context, isDark),
              _buildTermsCard(context, isDark),
              if (_isOwner && _ownerMetrics != null) ...[
                const SizedBox(height: 14),
                _buildOwnerAnalyticsCard(context, isDark),
              ],
              const SizedBox(height: 80),
            ],
          ),
        ),
        bottomNavigationBar: _buildStickyBottomBar(context, isDark),
      ),
    );
  }

  // ── Hero Section (Compressed Header) ───────────────────────────────────────────

  Widget _buildHeroCard(BuildContext context, bool isDark) {
    final initials = _getInitials(partner.name);
    final website = partner.websiteUrl?.trim() ?? '';
    final discount = partner.discountValue;
    final discountType = partner.discountType;

    final hasBadges =
        partner.isFeatured ||
        partner.isSponsored ||
        partner.isVerified ||
        (discount != null && discount > 0);

    return Container(
      decoration: BoxDecoration(
        gradient: AppColor.brandGradient,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: AppColor.primaryBlue.withValues(alpha: 0.28),
            blurRadius: 16,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: Colors.white, width: 2),
                  color: Colors.white,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.15),
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child:
                      partner.logoUrl != null &&
                          partner.logoUrl!.trim().isNotEmpty
                      ? CachedNetworkImage(
                          imageUrl: partner.logoUrl!.trim(),
                          fit: BoxFit.cover,
                          errorWidget: (_, _, _) => _initialsWidget(initials),
                        )
                      : _initialsWidget(initials),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            partner.name,
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                              height: 1.25,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (partner.isVerified) ...[
                          const SizedBox(width: 6),
                          const Padding(
                            padding: EdgeInsets.only(top: 2),
                            child: Icon(
                              Icons.verified_rounded,
                              color: Colors.white,
                              size: 17,
                            ),
                          ),
                        ],
                        if (_isOwner) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.25),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: const Text(
                              'YOUR BRAND',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 9.5,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.5,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    if ((partner.shortDescription ?? '').trim().isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        partner.shortDescription!.trim(),
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.9),
                          fontSize: 12,
                          height: 1.3,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                    if (website.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      GestureDetector(
                        onTap: () => _launchUrl(website),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.link_rounded,
                              size: 13,
                              color: Colors.white70,
                            ),
                            const SizedBox(width: 4),
                            Flexible(
                              child: Text(
                                website,
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  color: Colors.white,
                                  decoration: TextDecoration.underline,
                                  decorationColor: Colors.white70,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          if (hasBadges) ...[
            const SizedBox(height: 12),
            // Embedded Badges Row
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                if (partner.isFeatured)
                  _heroBadge('Featured', Icons.star_rounded, Colors.amber),
                if (partner.isSponsored)
                  _heroBadge(
                    'Sponsored',
                    Icons.campaign_rounded,
                    Colors.lightBlueAccent,
                  ),
                if (partner.isVerified)
                  _heroBadge(
                    'Verified Partner',
                    Icons.verified_rounded,
                    const Color(0xFF6EE7B7),
                  ),
                if (discount != null && discount > 0)
                  _heroBadge(
                    '${discount.toStringAsFixed(0)}${discountType == 'percentage' ? '%' : '₹'} OFF',
                    Icons.local_offer_rounded,
                    const Color(0xFF34D399),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _heroBadge(String label, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.22),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.6), width: 0.8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 11, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 10.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _initialsWidget(String initials) {
    return Container(
      decoration: const BoxDecoration(gradient: AppColor.brandGradient),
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

  // ── Owner Campaign Analytics Card ──────────────────────────────────────────────

  Widget _buildOwnerAnalyticsCard(BuildContext context, bool isDark) {
    final surface = isDark ? AppColor.darkSurface : Colors.white;
    final textSec = isDark
        ? AppColor.darkTextSecondary
        : AppColor.lightTextSecondary;
    final impressions = _ownerMetrics?.totalViews ?? 0;
    final clicks = _ownerMetrics?.totalClicks ?? 0;
    final uniqueViews = _ownerMetrics?.uniqueViews ?? 0;
    final ctr = _ownerMetrics?.ctrPercent ?? 0.0;
    final callbackRequests = _ownerMetrics?.callbackRequests ?? 0;
    final inquiries = _ownerMetrics?.safeInquiries.isNotEmpty == true
        ? _ownerMetrics!.safeInquiries
        : (_ownerDashboard?.safeInquiries ??
              const <BrandPartnerInquiryEntity>[]);

    return Container(
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark
              ? const Color(0xFF2563EB).withValues(alpha: 0.35)
              : const Color(0xFFBFDBFE),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.25 : 0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header Row
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(7),
                    decoration: BoxDecoration(
                      color: AppColor.primaryBlue.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(
                      Icons.insights_rounded,
                      size: 18,
                      color: AppColor.primaryBlue,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Campaign Analytics',
                        style: AppTypography.titleSmall.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 1),
                      Text(
                        'Live performance for this brand banner',
                        style: AppTypography.bodySmall.copyWith(
                          color: textSec,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                decoration: BoxDecoration(
                  color: const Color(0xFF10B981).withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: const Color(0xFF10B981).withValues(alpha: 0.3),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 6,
                      height: 6,
                      decoration: const BoxDecoration(
                        color: Color(0xFF10B981),
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 4),
                    const Text(
                      'LIVE',
                      style: TextStyle(
                        color: Color(0xFF059669),
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // 4-Grid Metrics Overview
          Row(
            children: [
              _buildMetricTile(
                icon: Icons.remove_red_eye_outlined,
                iconColor: AppColor.primaryBlue,
                label: 'Views',
                value: impressions.toString(),
                isDark: isDark,
              ),
              const SizedBox(width: 8),
              _buildMetricTile(
                icon: Icons.ads_click_rounded,
                iconColor: const Color(0xFF10B981),
                label: 'Clicks',
                value: clicks.toString(),
                isDark: isDark,
              ),
              const SizedBox(width: 8),
              _buildMetricTile(
                icon: Icons.people_outline_rounded,
                iconColor: const Color(0xFF8B5CF6),
                label: 'Reach',
                value: uniqueViews.toString(),
                isDark: isDark,
              ),
              const SizedBox(width: 8),
              _buildMetricTile(
                icon: Icons.trending_up_rounded,
                iconColor: const Color(0xFFF59E0B),
                label: 'CTR %',
                value: '${ctr.toStringAsFixed(1)}%',
                isDark: isDark,
              ),
            ],
          ),
          const SizedBox(height: 12),

          // ── Inquiries & Leads Section (Directly Inside This Card) ────────
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: isDark
                  ? const Color(0xFF1E293B).withValues(alpha: 0.6)
                  : const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: isDark
                    ? const Color(0xFF334155)
                    : const Color(0xFFE2E8F0),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Header
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(5),
                          decoration: BoxDecoration(
                            color: const Color(
                              0xFF2563EB,
                            ).withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(7),
                          ),
                          child: const Icon(
                            Icons.phone_callback_rounded,
                            size: 14,
                            color: Color(0xFF2563EB),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Callback Inquiries & Leads',
                          style: AppTypography.labelMedium.copyWith(
                            fontWeight: FontWeight.w700,
                            color: isDark
                                ? AppColor.darkTextPrimary
                                : const Color(0xFF0F172A),
                            fontSize: 12.5,
                          ),
                        ),
                      ],
                    ),
                    if (callbackRequests > 0 || inquiries.isNotEmpty)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: AppColor.primaryBlue.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          '${inquiries.isNotEmpty ? inquiries.length : callbackRequests}',
                          style: const TextStyle(
                            color: AppColor.primaryBlue,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 10),

                // If Inquiries list has items
                if (inquiries.isNotEmpty) ...[
                  ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: inquiries.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (context, idx) {
                      final inq = inquiries[idx];
                      final initials = _getInitials(inq.name);
                      final inqDate = _formatInquiryDate(inq.createdAt);

                      return Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: surface,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: isDark
                                ? const Color(0xFF334155)
                                : const Color(0xFFE2E8F0),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Requester Row
                            Row(
                              children: [
                                Container(
                                  width: 34,
                                  height: 34,
                                  decoration: const BoxDecoration(
                                    shape: BoxShape.circle,
                                    gradient: LinearGradient(
                                      colors: [
                                        Color(0xFF2563EB),
                                        Color(0xFF3B82F6),
                                      ],
                                      begin: Alignment.topLeft,
                                      end: Alignment.bottomRight,
                                    ),
                                  ),
                                  alignment: Alignment.center,
                                  child: Text(
                                    initials,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w700,
                                      fontSize: 12,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        inq.name.isNotEmpty
                                            ? inq.name
                                            : 'Peers Member',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w600,
                                          fontSize: 13,
                                        ),
                                      ),
                                      if (inqDate.isNotEmpty) ...[
                                        const SizedBox(height: 1),
                                        Text(
                                          inqDate,
                                          style: TextStyle(
                                            color: textSec,
                                            fontSize: 10.5,
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(
                                      0xFF10B981,
                                    ).withValues(alpha: 0.12),
                                    borderRadius: BorderRadius.circular(5),
                                  ),
                                  child: Text(
                                    (inq.status ?? 'New').toUpperCase(),
                                    style: const TextStyle(
                                      color: Color(0xFF059669),
                                      fontSize: 9.5,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: 0.4,
                                    ),
                                  ),
                                ),
                              ],
                            ),

                            // Requirement / Message
                            if (inq.message.isNotEmpty) ...[
                              const SizedBox(height: 8),
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 8,
                                ),
                                decoration: BoxDecoration(
                                  color: isDark
                                      ? const Color(
                                          0xFF0F172A,
                                        ).withValues(alpha: 0.5)
                                      : const Color(0xFFF1F5F9),
                                  borderRadius: BorderRadius.circular(7),
                                ),
                                child: Text(
                                  inq.message,
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    height: 1.35,
                                    color: isDark
                                        ? AppColor.darkTextPrimary
                                        : const Color(0xFF1E293B),
                                  ),
                                ),
                              ),
                            ],

                            const SizedBox(height: 8),

                            // Contact info row
                            Row(
                              children: [
                                if (inq.phone.isNotEmpty) ...[
                                  Icon(
                                    Icons.phone_rounded,
                                    size: 12,
                                    color: textSec,
                                  ),
                                  const SizedBox(width: 4),
                                  Expanded(
                                    child: GestureDetector(
                                      onLongPress: () =>
                                          _copyToClipboard(context, inq.phone),
                                      child: Text(
                                        inq.phone,
                                        style: TextStyle(
                                          color: textSec,
                                          fontSize: 11.5,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  ),
                                ],
                                if (inq.email.isNotEmpty) ...[
                                  const SizedBox(width: 8),
                                  Icon(
                                    Icons.mail_outline_rounded,
                                    size: 12,
                                    color: textSec,
                                  ),
                                  const SizedBox(width: 4),
                                  Expanded(
                                    child: GestureDetector(
                                      onLongPress: () =>
                                          _copyToClipboard(context, inq.email),
                                      child: Text(
                                        inq.email,
                                        style: TextStyle(
                                          color: textSec,
                                          fontSize: 11.5,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),

                            const SizedBox(height: 10),

                            // Action buttons (Call, Msg, Mail with color logos)
                            Row(
                              children: [
                                if (inq.phone.isNotEmpty) ...[
                                  _buildInquiryActionButton(
                                    context: context,
                                    leading: Container(
                                      width: 18,
                                      height: 18,
                                      decoration: const BoxDecoration(
                                        color: Color(0xFF10B981),
                                        shape: BoxShape.circle,
                                      ),
                                      alignment: Alignment.center,
                                      child: const Icon(
                                        Icons.phone_rounded,
                                        size: 10.5,
                                        color: Colors.white,
                                      ),
                                    ),
                                    label: 'Call',
                                    onTap: () => _makePhoneCall(inq.phone),
                                    isDark: isDark,
                                  ),
                                  const SizedBox(width: 8),
                                  _buildInquiryActionButton(
                                    context: context,
                                    leading: Image.asset(
                                      'assets/images/whatsapp.png',
                                      width: 18,
                                      height: 18,
                                      fit: BoxFit.contain,
                                      errorBuilder: (_, __, ___) => const Icon(
                                        Icons.chat_bubble_rounded,
                                        size: 15,
                                        color: Color(0xFF25D366),
                                      ),
                                    ),
                                    label: 'Msg',
                                    onTap: () => _openWhatsApp(inq.phone),
                                    isDark: isDark,
                                  ),
                                ],
                                if (inq.email.isNotEmpty) ...[
                                  if (inq.phone.isNotEmpty)
                                    const SizedBox(width: 8),
                                  _buildInquiryActionButton(
                                    context: context,
                                    leading: Image.asset(
                                      'assets/images/gmail.png',
                                      width: 18,
                                      height: 18,
                                      fit: BoxFit.contain,
                                      errorBuilder: (_, __, ___) => const Icon(
                                        Icons.mail_rounded,
                                        size: 15,
                                        color: Color(0xFFEA4335),
                                      ),
                                    ),
                                    label: 'Mail',
                                    onTap: () => _sendEmail(inq.email),
                                    isDark: isDark,
                                  ),
                                ],
                              ],
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ]
                // Case 2: Inquiries delivered to email
                else if (callbackRequests > 0) ...[
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: surface,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: isDark
                            ? const Color(0xFF334155)
                            : const Color(0xFFE2E8F0),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(
                              Icons.mark_email_read_rounded,
                              size: 16,
                              color: Color(0xFF10B981),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              '$callbackRequests Inquiries Delivered to Email',
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Every callback request with full customer details & requirement is delivered directly to your registered brand email.',
                          style: TextStyle(
                            color: textSec,
                            fontSize: 11,
                            height: 1.35,
                          ),
                        ),
                      ],
                    ),
                  ),
                ]
                // Case 3: Zero callback requests
                else ...[
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.inbox_outlined, size: 15, color: textSec),
                        const SizedBox(width: 6),
                        Text(
                          'No callback inquiries yet',
                          style: TextStyle(color: textSec, fontSize: 11.5),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 10),

          // Shortcut to Full Analytics Dashboard
          OutlinedButton.icon(
            icon: const Icon(
              Icons.analytics_outlined,
              size: 15,
              color: AppColor.primaryBlue,
            ),
            label: Text(
              'View Complete Analytics & Leads →',
              style: AppTypography.labelSmall.copyWith(
                color: AppColor.primaryBlue,
                fontWeight: FontWeight.w600,
              ),
            ),
            style: OutlinedButton.styleFrom(
              side: const BorderSide(color: AppColor.primaryBlue),
              padding: const EdgeInsets.symmetric(vertical: 8),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            onPressed: () => _navigateToAdvertiserDashboard(context),
          ),
        ],
      ),
    );
  }

  Widget _buildInquiryActionButton({
    required BuildContext context,
    required Widget leading,
    required String label,
    required VoidCallback onTap,
    required bool isDark,
  }) {
    final btnBg = isDark ? const Color(0xFF1E293B) : Colors.white;
    final btnBorder = isDark
        ? const Color(0xFF334155)
        : const Color(0xFFE2E8F0);
    final textColor = isDark
        ? AppColor.darkTextPrimary
        : const Color(0xFF0F172A);

    return Expanded(
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(10),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
            decoration: BoxDecoration(
              color: btnBg,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: btnBorder),
              boxShadow: isDark
                  ? null
                  : [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.04),
                        blurRadius: 3,
                        offset: const Offset(0, 1),
                      ),
                    ],
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                leading,
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    label,
                    style: AppTypography.labelSmall.copyWith(
                      color: textColor,
                      fontWeight: FontWeight.w600,
                      fontSize: 12,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _formatInquiryDate(String? raw) {
    if (raw == null || raw.isEmpty) return '';
    try {
      final dt = DateTime.parse(raw).toLocal();
      final now = DateTime.now();
      final diff = now.difference(dt);

      if (diff.inMinutes < 1) return 'Just now';
      if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
      if (diff.inHours < 24) return '${diff.inHours}h ago';
      if (diff.inDays == 1) return 'Yesterday';
      if (diff.inDays < 7) return '${diff.inDays}d ago';

      const months = [
        'Jan',
        'Feb',
        'Mar',
        'Apr',
        'May',
        'Jun',
        'Jul',
        'Aug',
        'Sep',
        'Oct',
        'Nov',
        'Dec',
      ];
      final month = months[dt.month - 1];
      final hour = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
      final minute = dt.minute.toString().padLeft(2, '0');
      final amPm = dt.hour >= 12 ? 'PM' : 'AM';
      return '${dt.day} $month ${dt.year}, $hour:$minute $amPm';
    } catch (_) {
      return raw;
    }
  }

  Widget _buildMetricTile({
    required IconData icon,
    required Color iconColor,
    required String label,
    required String value,
    required bool isDark,
  }) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
        decoration: BoxDecoration(
          color: isDark
              ? const Color(0xFF0F172A).withValues(alpha: 0.5)
              : const Color(0xFFF8FAFC),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
          ),
        ),
        child: Column(
          children: [
            Icon(icon, size: 14, color: iconColor),
            const SizedBox(height: 4),
            Text(
              value,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: isDark
                    ? AppColor.darkTextPrimary
                    : const Color(0xFF0F172A),
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                fontSize: 9.5,
                color: isDark
                    ? AppColor.darkTextSecondary
                    : AppColor.lightTextSecondary,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }

  // ── Cover Showcase ─────────────────────────────────────────────────────────────

  Widget _buildCoverCard(BuildContext context, bool isDark) {
    final coverUrl = partner.coverImageUrl?.trim();
    if (coverUrl == null || coverUrl.isEmpty || !coverUrl.startsWith('http')) {
      return const SizedBox.shrink();
    }

    return CachedNetworkImage(
      imageUrl: coverUrl,
      imageBuilder: (context, imageProvider) => Padding(
        padding: const EdgeInsets.only(top: 12),
        child: Container(
          height: 150,
          width: double.infinity,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            image: DecorationImage(image: imageProvider, fit: BoxFit.cover),
          ),
        ),
      ),
      placeholder: (_, _) => const SizedBox.shrink(),
      errorWidget: (_, _, _) => const SizedBox.shrink(),
    );
  }

  // ── Exclusive Offer (Compressed) ───────────────────────────────────────────────

  Widget _buildOfferCard(BuildContext context, bool isDark) {
    final title = partner.offerTitle?.trim();
    final desc = partner.offerDescription?.trim();
    final coupon = partner.couponCode?.trim();
    final discount = partner.discountValue;
    final discountType = partner.discountType;
    final validFrom = _formatDate(partner.validFrom);
    final validTo = _formatDate(partner.validTo);
    final hasOffer =
        (title != null && title.isNotEmpty) ||
        (coupon != null && coupon.isNotEmpty) ||
        (discount != null && discount > 0);
    if (!hasOffer) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: isDark
                ? [
                    const Color(0xFF064E3B).withValues(alpha: 0.5),
                    const Color(0xFF022C22).withValues(alpha: 0.6),
                  ]
                : [const Color(0xFFECFDF5), const Color(0xFFF0FDF4)],
          ),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isDark
                ? const Color(0xFF059669).withValues(alpha: 0.4)
                : const Color(0xFFA7F3D0),
            width: 1,
          ),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF10B981).withValues(alpha: 0.06),
              blurRadius: 10,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 24,
                  height: 24,
                  decoration: BoxDecoration(
                    color: const Color(0xFF10B981),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Center(
                    child: Icon(
                      Icons.local_offer_rounded,
                      color: Colors.white,
                      size: 13,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                const Text(
                  'EXCLUSIVE OFFER',
                  style: TextStyle(
                    color: Color(0xFF059669),
                    fontWeight: FontWeight.w800,
                    fontSize: 11.5,
                    letterSpacing: 0.8,
                  ),
                ),
                const Spacer(),
                if (discount != null && discount > 0)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFF10B981),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      '${discount.toStringAsFixed(0)}${discountType == 'percentage' ? '%' : '₹'} OFF',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10.5,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
              ],
            ),
            if (title != null && title.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                title,
                style: TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.bold,
                  color: isDark
                      ? const Color(0xFFA7F3D0)
                      : const Color(0xFF065F46),
                ),
              ),
            ],
            if (desc != null && desc.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                desc,
                style: TextStyle(
                  color: isDark
                      ? const Color(0xFF6EE7B7)
                      : const Color(0xFF047857),
                  fontSize: 12,
                  height: 1.35,
                ),
              ),
            ],
            if (coupon != null && coupon.isNotEmpty) ...[
              const SizedBox(height: 10),
              Container(
                decoration: BoxDecoration(
                  color: isDark ? AppColor.darkSurface : Colors.white,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: isDark
                        ? const Color(0xFF059669).withValues(alpha: 0.4)
                        : const Color(0xFF6EE7B7),
                  ),
                ),
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'COUPON CODE',
                          style: TextStyle(
                            fontSize: 9,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF059669),
                            letterSpacing: 0.6,
                          ),
                        ),
                        Text(
                          coupon,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: isDark
                                ? Colors.white
                                : const Color(0xFF047857),
                            letterSpacing: 1.1,
                          ),
                        ),
                      ],
                    ),
                    ElevatedButton.icon(
                      onPressed: () => _copyToClipboard(context, coupon),
                      icon: const Icon(Icons.copy_rounded, size: 12),
                      label: const Text('Copy'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF10B981),
                        foregroundColor: Colors.white,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(6),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            if (validFrom.isNotEmpty || validTo.isNotEmpty) ...[
              const SizedBox(height: 8),
              Row(
                children: [
                  const Icon(
                    Icons.timer_outlined,
                    size: 12,
                    color: Color(0xFF059669),
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      validFrom.isNotEmpty && validTo.isNotEmpty
                          ? 'Valid: $validFrom – $validTo'
                          : validTo.isNotEmpty
                          ? 'Valid till $validTo'
                          : 'Valid from $validFrom',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                        color: Color(0xFF059669),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  // ── About Brand (Compressed with Read More) ───────────────────────────────────

  Widget _buildAboutCard(BuildContext context, bool isDark) {
    final body =
        partner.description ??
        partner.shortDescription ??
        '${partner.name} is an official verified brand partner of Peers Unity.';
    final isLongText = body.length > 130;

    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: _card(
        isDark,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _sectionHeader(
              'About the Brand',
              Icons.info_outline_rounded,
              isDark,
            ),
            const SizedBox(height: 8),
            Text(
              body,
              style: AppTypography.bodySmall.copyWith(
                color: isDark
                    ? AppColor.darkTextSecondary
                    : const Color(0xFF475569),
                height: 1.5,
                fontSize: 12.5,
              ),
              maxLines: _isAboutExpanded ? null : 3,
              overflow: _isAboutExpanded ? null : TextOverflow.ellipsis,
            ),
            if (isLongText) ...[
              const SizedBox(height: 6),
              GestureDetector(
                onTap: () =>
                    setState(() => _isAboutExpanded = !_isAboutExpanded),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      _isAboutExpanded ? 'Read less' : 'Read more',
                      style: const TextStyle(
                        color: AppColor.primaryBlue,
                        fontWeight: FontWeight.w600,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(width: 2),
                    Icon(
                      _isAboutExpanded
                          ? Icons.keyboard_arrow_up_rounded
                          : Icons.keyboard_arrow_down_rounded,
                      size: 16,
                      color: AppColor.primaryBlue,
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  // ── Contact & Location (Consolidated into One Section) ──────────────────────────

  Widget _buildContactAndLocationCard(BuildContext context, bool isDark) {
    final address = partner.address ?? '';
    final website = partner.websiteUrl ?? '';
    final email = partner.contactEmail ?? '';
    final phone = partner.contactNumber ?? '';
    final whatsapp = partner.whatsapp ?? '';

    final hasContact =
        website.isNotEmpty ||
        email.isNotEmpty ||
        phone.isNotEmpty ||
        whatsapp.isNotEmpty;
    final hasAddress = address.isNotEmpty;

    if (!hasContact && !hasAddress) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: _card(
        isDark,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _sectionHeader(
              'Contact & Location',
              Icons.connect_without_contact_rounded,
              isDark,
            ),
            if (hasAddress) ...[
              const SizedBox(height: 10),
              Material(
                color: Colors.transparent,
                child: InkWell(
                  borderRadius: BorderRadius.circular(10),
                  onTap: () => _launchUrl(
                    'https://maps.google.com/?q=${Uri.encodeComponent(address)}',
                  ),
                  child: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: isDark
                          ? AppColor.darkSurfaceSubtle
                          : const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: isDark
                            ? AppColor.darkBorder
                            : const Color(0xFFE2E8F0),
                        width: 0.8,
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 32,
                          height: 32,
                          decoration: BoxDecoration(
                            gradient: AppColor.brandGradient,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Center(
                            child: Icon(
                              Icons.location_on_rounded,
                              color: Colors.white,
                              size: 15,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            address,
                            style: TextStyle(
                              color: isDark
                                  ? AppColor.darkTextPrimary
                                  : const Color(0xFF1E293B),
                              fontSize: 12,
                              height: 1.35,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Icon(
                          Icons.open_in_new_rounded,
                          size: 14,
                          color: isDark
                              ? AppColor.darkTextSecondary
                              : AppColor.primaryBlue,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
            if (hasContact) ...[
              const SizedBox(height: 8),
              if (website.isNotEmpty)
                _compactContactRow(
                  isDark,
                  icon: Icons.language_rounded,
                  label: 'Website',
                  value: website,
                  onTap: () => _launchUrl(website),
                ),
              if (email.isNotEmpty)
                _compactContactRow(
                  isDark,
                  icon: Icons.email_outlined,
                  label: 'Email',
                  value: email,
                  onTap: () => _sendEmail(email),
                  onLongPress: () => _copyToClipboard(context, email),
                ),
              if (phone.isNotEmpty)
                _compactContactRow(
                  isDark,
                  icon: Icons.phone_outlined,
                  label: 'Phone',
                  value: phone,
                  onTap: () => _makePhoneCall(phone),
                  onLongPress: () => _copyToClipboard(context, phone),
                ),
              if (whatsapp.isNotEmpty)
                _compactContactRow(
                  isDark,
                  icon: Icons.chat_rounded,
                  label: 'WhatsApp',
                  value: whatsapp,
                  iconColor: const Color(0xFF25D366),
                  onTap: () => _openWhatsApp(whatsapp),
                  onLongPress: () => _copyToClipboard(context, whatsapp),
                ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _compactContactRow(
    bool isDark, {
    required IconData icon,
    required String label,
    required String value,
    required VoidCallback onTap,
    VoidCallback? onLongPress,
    Color? iconColor,
  }) {
    final ic = iconColor ?? AppColor.primaryBlue;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: onTap,
        onLongPress: onLongPress,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
          child: Row(
            children: [
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: isDark
                      ? AppColor.darkSurfaceSubtle
                      : ic.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Center(child: Icon(icon, color: ic, size: 14)),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w500,
                        color: isDark
                            ? AppColor.darkTextSecondary
                            : const Color(0xFF64748B),
                      ),
                    ),
                    Text(
                      value,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: isDark
                            ? AppColor.darkTextPrimary
                            : const Color(0xFF1E293B),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              Icon(
                Icons.chevron_right_rounded,
                size: 16,
                color: isDark
                    ? AppColor.darkTextSecondary
                    : AppColor.lightTextSecondary,
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── Terms & Conditions (Compressed) ───────────────────────────────────────────

  Widget _buildTermsCard(BuildContext context, bool isDark) {
    final terms = partner.termsAndConditions;
    if (terms == null || terms.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: _card(
        isDark,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _sectionHeader('Terms & Conditions', Icons.gavel_rounded, isDark),
            const SizedBox(height: 8),
            Text(
              terms,
              style: AppTypography.bodySmall.copyWith(
                color: isDark
                    ? AppColor.darkTextSecondary
                    : const Color(0xFF64748B),
                fontSize: 11.5,
                height: 1.45,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Shared Card & Header Widgets ───────────────────────────────────────────────

  Widget _card(bool isDark, {required Widget child}) {
    return Container(
      decoration: BoxDecoration(
        color: isDark ? AppColor.darkSurface : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? AppColor.darkBorder : const Color(0xFFE2E8F0),
          width: 0.8,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.03),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      padding: const EdgeInsets.all(14),
      child: child,
    );
  }

  Widget _sectionHeader(String title, IconData icon, bool isDark) {
    return Row(
      children: [
        Container(
          width: 28,
          height: 28,
          decoration: BoxDecoration(
            gradient: AppColor.brandGradient,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Center(child: Icon(icon, color: Colors.white, size: 14)),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            title,
            style: AppTypography.titleMedium.copyWith(
              fontWeight: FontWeight.bold,
              color: isDark
                  ? AppColor.darkTextPrimary
                  : const Color(0xFF0F172A),
              fontSize: 14.5,
            ),
          ),
        ),
      ],
    );
  }

  void _showCallbackBottomSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _CallbackRequestSheet(partner: partner),
    );
  }

  Widget _buildStickyBottomBar(BuildContext context, bool isDark) {
    final surface = isDark ? AppColor.darkSurface : Colors.white;
    final border = isDark ? AppColor.darkBorder : const Color(0xFFE2E8F0);
    final whatsapp = partner.whatsapp ?? '';

    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: surface,
          border: Border(top: BorderSide(color: border, width: 0.8)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.35 : 0.08),
              blurRadius: 12,
              offset: const Offset(0, -3),
            ),
          ],
        ),
        child: Row(
          children: [
            if (_isOwner) ...[
              Expanded(
                child: ElevatedButton.icon(
                  icon: const Icon(
                    Icons.insights_rounded,
                    size: 18,
                    color: Colors.white,
                  ),
                  label: const Text(
                    'Campaign Analytics & Leads',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                      fontSize: 14.5,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF2563EB),
                    elevation: 0,
                    minimumSize: const Size(0, 48),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: () => _navigateToAdvertiserDashboard(context),
                ),
              ),
            ] else ...[
              if (whatsapp.isNotEmpty) ...[
                IconButton.filledTonal(
                  tooltip: 'WhatsApp',
                  style: IconButton.styleFrom(
                    backgroundColor: const Color(
                      0xFF25D366,
                    ).withValues(alpha: 0.12),
                    foregroundColor: const Color(0xFF25D366),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  icon: const Icon(Icons.chat_rounded, size: 20),
                  onPressed: () => _openWhatsApp(whatsapp),
                ),
                const SizedBox(width: 8),
              ],
              Expanded(
                child: ElevatedButton.icon(
                  icon: const Icon(
                    Icons.phone_callback_rounded,
                    size: 18,
                    color: Colors.white,
                  ),
                  label: const Text(
                    'Request Callback',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                      fontSize: 14.5,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF2563EB),
                    elevation: 0,
                    minimumSize: const Size(0, 48),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: () => _showCallbackBottomSheet(context),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _CallbackRequestSheet extends StatefulWidget {
  final BrandPartnerEntity partner;

  const _CallbackRequestSheet({required this.partner});

  @override
  State<_CallbackRequestSheet> createState() => _CallbackRequestSheetState();
}

class _CallbackRequestSheetState extends State<_CallbackRequestSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _phoneController;
  late final TextEditingController _emailController;
  late final TextEditingController _messageController;
  bool _isSubmitting = false;
  String? _submitError;

  final List<String> _quickTags = const [
    'Pricing & Quote',
    'Corporate Partnership',
    'Product Inquiry',
    'General Query',
  ];

  @override
  void initState() {
    super.initState();
    UserEntity? user;
    try {
      user = context.read<AuthBloc>().state.user;
    } catch (_) {
      try {
        user = AppDependencies.authBloc.state.user;
      } catch (_) {}
    }

    _nameController = TextEditingController(
      text: user?.effectiveDisplayName ?? '',
    );
    _phoneController = TextEditingController(text: user?.phone ?? '');
    _emailController = TextEditingController(text: user?.email ?? '');
    _messageController = TextEditingController();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _messageController.dispose();
    super.dispose();
  }

  void _addTag(String tag) {
    final current = _messageController.text.trim();
    if (current.isEmpty) {
      _messageController.text = 'I would like to inquire about $tag.';
    } else if (!current.contains(tag)) {
      _messageController.text = '$current ($tag)';
    }
    _messageController.selection = TextSelection.fromPosition(
      TextPosition(offset: _messageController.text.length),
    );
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (!await ActivityLimitsService.instance.allowOrUpgrade('brand_partner.callback') ||
        !mounted) {
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      _isSubmitting = true;
      _submitError = null;
    });

    try {
      final success = await AppDependencies.instance.homeRepository
          .submitBrandPartnerCallback(
            partnerId: widget.partner.id,
            name: _nameController.text.trim(),
            phone: _phoneController.text.trim(),
            email: _emailController.text.trim(),
            message: _messageController.text.trim(),
          );

      if (!mounted) return;
      setState(() => _isSubmitting = false);

      if (success) {
        Navigator.pop(context);
        AppSnackBar.showSuccess(
          context,
          'Callback request sent! ${widget.partner.name} has been notified and will connect with you shortly.',
        );
      } else {
        setState(() => _submitError = 'Could not send your request. Check your details and try again.');
      }
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isSubmitting = false;
        _submitError = 'Could not send your request. Check your connection and try again.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surface = isDark ? AppColor.darkSurface : Colors.white;
    final border = isDark ? AppColor.darkBorder : const Color(0xFFE2E8F0);
    final textSec = isDark
        ? AppColor.darkTextSecondary
        : const Color(0xFF64748B);
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final maxHeight = MediaQuery.of(context).size.height * 0.88;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxHeight),
        child: Container(
          decoration: BoxDecoration(
            color: surface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: SafeArea(
            top: false,
            child: Form(
              key: _formKey,
              child: SingleChildScrollView(
                physics: const ClampingScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Drag Handle
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: isDark
                              ? AppColor.darkBorder
                              : const Color(0xFFCBD5E1),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Title Header
                    Row(
                      children: [
                        Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            color: const Color(
                              0xFF2563EB,
                            ).withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(
                            Icons.phone_callback_rounded,
                            color: Color(0xFF2563EB),
                            size: 22,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Request Callback',
                                style: AppTypography.titleMedium.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: isDark
                                      ? AppColor.darkTextPrimary
                                      : const Color(0xFF0F172A),
                                ),
                              ),
                              Text(
                                'From ${widget.partner.name}',
                                style: AppTypography.bodySmall.copyWith(
                                  color: textSec,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close_rounded, size: 20),
                          onPressed: () => Navigator.pop(context),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Leave your contact details and requirement below. The brand partner will receive an instant notification and reach out to you directly.',
                      style: AppTypography.bodySmall.copyWith(
                        color: textSec,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 18),

                    // Name Field
                    TextFormField(
                      controller: _nameController,
                      decoration: InputDecoration(
                        labelText: 'Your Name *',
                        prefixIcon: const Icon(
                          Icons.person_outline_rounded,
                          size: 20,
                        ),
                        filled: true,
                        fillColor: isDark
                            ? AppColor.darkSurfaceSubtle
                            : const Color(0xFFF8FAFC),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(color: border),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(color: border),
                        ),
                      ),
                      validator: (v) => (v == null || v.trim().isEmpty)
                          ? 'Please enter your name'
                          : null,
                    ),
                    const SizedBox(height: 12),

                    // Phone Field
                    TextFormField(
                      controller: _phoneController,
                      keyboardType: TextInputType.phone,
                      decoration: InputDecoration(
                        labelText: 'Phone Number *',
                        prefixIcon: const Icon(Icons.phone_outlined, size: 20),
                        filled: true,
                        fillColor: isDark
                            ? AppColor.darkSurfaceSubtle
                            : const Color(0xFFF8FAFC),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(color: border),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(color: border),
                        ),
                      ),
                      validator: (v) => (v == null || v.trim().isEmpty)
                          ? 'Please enter your phone number'
                          : null,
                    ),
                    const SizedBox(height: 12),

                    // Email Field
                    TextFormField(
                      controller: _emailController,
                      keyboardType: TextInputType.emailAddress,
                      decoration: InputDecoration(
                        labelText: 'Email Address *',
                        prefixIcon: const Icon(Icons.email_outlined, size: 20),
                        filled: true,
                        fillColor: isDark
                            ? AppColor.darkSurfaceSubtle
                            : const Color(0xFFF8FAFC),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(color: border),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(color: border),
                        ),
                      ),
                      validator: (v) =>
                          (v == null || v.trim().isEmpty || !v.contains('@'))
                          ? 'Please enter a valid email'
                          : null,
                    ),
                    const SizedBox(height: 12),

                    // Requirement / Message Field
                    TextFormField(
                      controller: _messageController,
                      maxLines: 3,
                      decoration: InputDecoration(
                        labelText: 'Requirement / Message *',
                        hintText:
                            'e.g. Interested in corporate pricing, services, or bulk inquiry...',
                        alignLabelWithHint: true,
                        filled: true,
                        fillColor: isDark
                            ? AppColor.darkSurfaceSubtle
                            : const Color(0xFFF8FAFC),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(color: border),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(color: border),
                        ),
                      ),
                      validator: (v) => (v == null || v.trim().isEmpty)
                          ? 'Please enter your requirement'
                          : null,
                    ),
                    const SizedBox(height: 10),

                    // Quick Tag Chips
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: _quickTags
                          .map(
                            (tag) => ActionChip(
                              label: Text(
                                tag,
                                style: const TextStyle(fontSize: 11.5),
                              ),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 4,
                              ),
                              backgroundColor: isDark
                                  ? AppColor.darkSurfaceSubtle
                                  : const Color(0xFFF1F5F9),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                              onPressed: () => _addTag(tag),
                            ),
                          )
                          .toList(),
                    ),
                    const SizedBox(height: 20),

                    if (_submitError != null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Semantics(
                          liveRegion: true,
                          child: Text(_submitError!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
                        ),
                      ),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF2563EB),
                        elevation: 0,
                        minimumSize: const Size(double.infinity, 48),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      onPressed: _isSubmitting ? null : _submit,
                      child: _isSubmitting
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Text(
                              'Send Callback Request →',
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w600,
                                fontSize: 15,
                              ),
                            ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
