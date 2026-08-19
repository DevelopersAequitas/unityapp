import 'package:flutter/material.dart';
import 'package:unity/services/app_config_service.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/features/profile/domain/entities/profile_entity.dart';
import 'package:url_launcher/url_launcher.dart';

class ProfileExtensiveInfo extends StatelessWidget {
  final ProfileEntity profile;
  final double Function(double) scaleFor;

  const ProfileExtensiveInfo({
    super.key,
    required this.profile,
    required this.scaleFor,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (profile.superpower != null && profile.superpower!.isNotEmpty)
          _buildTextSection(
            'Superpower',
            profile.superpower!,
            Icons.flash_on_outlined,
          ),

        if (profile.iCanHelpWith.isNotEmpty)
          _buildListSection(
            'I Can Help With',
            profile.iCanHelpWith,
            Icons.handshake_outlined,
          ),

        if (profile.iAmLookingFor.isNotEmpty)
          _buildListSection(
            'I Am Looking For',
            profile.iAmLookingFor,
            Icons.search_outlined,
          ),

        if (AppConfigService.instance.isFeatureEnabled('business_profile'))
          _buildBusinessDetailsSection(context),

        if (profile.industriesOfInterest.isNotEmpty)
          _buildListSection(
            'Industries of Interest',
            profile.industriesOfInterest,
            Icons.domain_outlined,
          ),

        if (profile.collaborationGoals.isNotEmpty)
          _buildListSection(
            'Collaboration Goals',
            profile.collaborationGoals,
            Icons.group_work_outlined,
          ),

        // if (profile.willingToMentor ||
        //     profile.openToCrossCityCollaboration ||
        //     profile.openToSpeakingAtEvents)
        // _buildListSection('Preferences', [
        //   if (profile.willingToMentor) 'Willing to Mentor',
        //   if (profile.openToCrossCityCollaboration)
        //     'Open to Cross-City Collaboration',
        //   if (profile.openToSpeakingAtEvents) 'Open to Speaking at Events',
        // ], Icons.settings_suggest_outlined),
      ],
    );
  }

  Widget _buildBusinessDetailsSection(BuildContext context) {
    final hasBusinessDetails =
        (profile.businessType != null && profile.businessType!.isNotEmpty) ||
        (profile.businessSubCategory != null &&
            profile.businessSubCategory!.isNotEmpty) ||
        (profile.companyName != null && profile.companyName!.isNotEmpty) ||
        (profile.companyType != null && profile.companyType!.isNotEmpty) ||
        (profile.yearOfEstablishment != null) ||
        (profile.annualRevenueRange != null &&
            profile.annualRevenueRange!.isNotEmpty) ||
        (profile.numberOfEmployees != null &&
            profile.numberOfEmployees!.isNotEmpty) ||
        (profile.gstNumber != null && profile.gstNumber!.isNotEmpty) ||
        (profile.businessWebsite != null &&
            profile.businessWebsite!.isNotEmpty) ||
        (profile.businessAddress != null &&
            profile.businessAddress!.isNotEmpty) ||
        (profile.productsServicesOffered != null &&
            profile.productsServicesOffered!.isNotEmpty) ||
        (profile.businessKeywords.isNotEmpty);

    if (!hasBusinessDetails) return const SizedBox.shrink();

    // Short metadata fields for 2-column layout
    final List<Widget> fields = [];

    final establishment = profile.yearOfEstablishment != null
        ? 'Est. ${profile.yearOfEstablishment}'
        : null;
    final employeeSize =
        (profile.numberOfEmployees != null &&
            profile.numberOfEmployees!.isNotEmpty)
        ? '${profile.numberOfEmployees} Employees'
        : null;
    final revenue =
        (profile.annualRevenueRange != null &&
            profile.annualRevenueRange!.isNotEmpty)
        ? profile.annualRevenueRange
        : null;
    final gst = (profile.gstNumber != null && profile.gstNumber!.isNotEmpty)
        ? profile.gstNumber
        : null;
    final website =
        (profile.businessWebsite != null && profile.businessWebsite!.isNotEmpty)
        ? profile.businessWebsite
        : null;

    if (establishment != null) {
      fields.add(
        _buildInfoField(
          Icons.calendar_today_outlined,
          'Established',
          establishment,
        ),
      );
    }
    if (employeeSize != null) {
      fields.add(
        _buildInfoField(Icons.people_outline, 'Company Size', employeeSize),
      );
    }
    if (revenue != null) {
      fields.add(
        _buildInfoField(
          Icons.monetization_on_outlined,
          'Annual Revenue',
          revenue,
        ),
      );
    }
    if (gst != null) {
      fields.add(_buildInfoField(Icons.receipt_long_outlined, 'GSTIN', gst));
    }
    if (website != null) {
      fields.add(
        _buildInfoField(
          Icons.language_outlined,
          'Website',
          website,
          isLink: true,
          onTap: () {
            String url = website.trim();
            if (!url.startsWith('http://') && !url.startsWith('https://')) {
              url = 'https://$url';
            }
            _launchUrl(context, url, 'Business Website');
          },
        ),
      );
    }

    final List<Widget> leftCol = [];
    final List<Widget> rightCol = [];

    for (int i = 0; i < fields.length; i++) {
      if (i % 2 == 0) {
        leftCol.add(fields[i]);
      } else {
        rightCol.add(fields[i]);
      }
    }

    // Address construction
    final addressParts = [
      if (profile.businessAddress != null &&
          profile.businessAddress!.isNotEmpty)
        profile.businessAddress,
      if (profile.businessCity != null && profile.businessCity!.isNotEmpty)
        profile.businessCity,
      if (profile.businessState != null && profile.businessState!.isNotEmpty)
        profile.businessState,
      if (profile.businessCountry != null &&
          profile.businessCountry!.isNotEmpty)
        profile.businessCountry,
      if (profile.businessPincode != null &&
          profile.businessPincode!.isNotEmpty)
        profile.businessPincode,
    ];
    final fullAddress = addressParts.isNotEmpty
        ? addressParts.join(', ')
        : null;

    return Padding(
      padding: EdgeInsets.only(bottom: scaleFor(24)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionHeader('Business Profile'),
          SizedBox(height: scaleFor(12)),
          Container(
            width: double.infinity,
            padding: EdgeInsets.all(scaleFor(16)),
            decoration: BoxDecoration(
              color: AppColor.background,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColor.borderLight),
              // boxShadow: [
              //   BoxShadow(
              //     color: Colors.black.withValues(alpha: 0.02),
              //     blurRadius: 8,
              //     offset: const Offset(0, 4),
              //   ),
              // ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildBusinessCardHeader(),

                if (fields.isNotEmpty) ...[
                  SizedBox(height: scaleFor(16)),
                  Divider(height: 1, color: AppColor.borderLight),
                  SizedBox(height: scaleFor(16)),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: leftCol,
                        ),
                      ),
                      SizedBox(width: scaleFor(16)),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: rightCol,
                        ),
                      ),
                    ],
                  ),
                ],

                if (fullAddress != null) ...[
                  SizedBox(height: scaleFor(12)),
                  Divider(height: 1, color: AppColor.borderLight),
                  SizedBox(height: scaleFor(12)),
                  _buildFullWidthInfoField(
                    Icons.location_on_outlined,
                    'Business Address',
                    fullAddress,
                  ),
                ],

                if (profile.productsServicesOffered != null &&
                    profile.productsServicesOffered!.isNotEmpty) ...[
                  SizedBox(height: scaleFor(12)),
                  Divider(height: 1, color: AppColor.borderLight),
                  SizedBox(height: scaleFor(12)),
                  _buildFullWidthInfoField(
                    Icons.category_outlined,
                    'Products & Services Offered',
                    profile.productsServicesOffered!,
                  ),
                ],

                if (profile.businessKeywords.isNotEmpty) ...[
                  SizedBox(height: scaleFor(12)),
                  Divider(height: 1, color: AppColor.borderLight),
                  SizedBox(height: scaleFor(12)),
                  _buildKeywordsField(profile.businessKeywords),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBusinessCardHeader() {
    final companyDisplayName = _getCompanyDisplayName();
    final businessCategory = _getBusinessCategory();

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(
          padding: EdgeInsets.all(scaleFor(10)),
          decoration: BoxDecoration(
            color: AppColor.primary.withValues(alpha: 0.08),
            shape: BoxShape.circle,
          ),
          child: Icon(
            Icons.domain,
            size: scaleFor(20),
            color: AppColor.primary,
          ),
        ),
        SizedBox(width: scaleFor(12)),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                companyDisplayName ?? 'Business Information',
                style: TextStyle(
                  color: AppColor.textHeading,
                  fontWeight: FontWeight.w700,
                  fontSize: scaleFor(14),
                ),
              ),
              if (businessCategory != null) ...[
                SizedBox(height: scaleFor(4)),
                Text(
                  businessCategory,
                  style: TextStyle(
                    color: AppColor.textSecondary,
                    fontWeight: FontWeight.w500,
                    fontSize: scaleFor(12),
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  String? _getCompanyDisplayName() {
    if (profile.companyName != null && profile.companyName!.isNotEmpty) {
      if (profile.companyType != null && profile.companyType!.isNotEmpty) {
        return '${profile.companyName} (${profile.companyType})';
      } else {
        return profile.companyName;
      }
    } else if (profile.companyType != null && profile.companyType!.isNotEmpty) {
      return profile.companyType;
    }
    return null;
  }

  String? _getBusinessCategory() {
    final businessCategoryParts = [
      if (profile.businessType != null && profile.businessType!.isNotEmpty)
        profile.businessType,
      if (profile.businessSubCategory != null &&
          profile.businessSubCategory!.isNotEmpty)
        profile.businessSubCategory,
    ];
    return businessCategoryParts.isNotEmpty
        ? businessCategoryParts.join('  •  ')
        : null;
  }

  Widget _buildInfoField(
    IconData icon,
    String label,
    String value, {
    bool isLink = false,
    VoidCallback? onTap,
  }) {
    return Padding(
      padding: EdgeInsets.only(bottom: scaleFor(12)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            icon,
            size: scaleFor(15),
            color: AppColor.textSecondary.withValues(alpha: 0.8),
          ),
          SizedBox(width: scaleFor(8)),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontSize: scaleFor(10),
                    color: AppColor.textSecondary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                SizedBox(height: scaleFor(2)),
                GestureDetector(
                  onTap: onTap,
                  child: Text(
                    value,
                    style: TextStyle(
                      fontSize: scaleFor(12),
                      color: isLink ? AppColor.primary : AppColor.textPrimary,
                      fontWeight: FontWeight.w600,
                      decoration: isLink
                          ? TextDecoration.underline
                          : TextDecoration.none,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFullWidthInfoField(IconData icon, String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          icon,
          size: scaleFor(15),
          color: AppColor.textSecondary.withValues(alpha: 0.8),
        ),
        SizedBox(width: scaleFor(8)),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: scaleFor(10),
                  color: AppColor.textSecondary,
                  fontWeight: FontWeight.w500,
                ),
              ),
              SizedBox(height: scaleFor(2)),
              Text(
                value,
                style: TextStyle(
                  fontSize: scaleFor(12),
                  color: AppColor.textPrimary,
                  fontWeight: FontWeight.w600,
                  height: 1.3,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildKeywordsField(List<String> keywords) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(
              Icons.tag,
              size: scaleFor(15),
              color: AppColor.textSecondary.withValues(alpha: 0.8),
            ),
            SizedBox(width: scaleFor(8)),
            Text(
              'Keywords',
              style: TextStyle(
                fontSize: scaleFor(10),
                color: AppColor.textSecondary,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
        SizedBox(height: scaleFor(8)),
        Wrap(
          spacing: scaleFor(6),
          runSpacing: scaleFor(6),
          children: keywords.map((keyword) {
            return Container(
              padding: EdgeInsets.symmetric(
                horizontal: scaleFor(8),
                vertical: scaleFor(4),
              ),
              decoration: BoxDecoration(
                color: AppColor.primary.withValues(alpha: 0.05),
                borderRadius: BorderRadius.circular(scaleFor(12)),
                border: Border.all(
                  color: AppColor.primary.withValues(alpha: 0.15),
                  width: 1,
                ),
              ),
              child: Text(
                keyword,
                style: TextStyle(
                  fontSize: scaleFor(11),
                  color: AppColor.primary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  Future<void> _launchUrl(
    BuildContext context,
    String urlString,
    String label,
  ) async {
    try {
      final url = Uri.parse(urlString);
      if (await canLaunchUrl(url)) {
        await launchUrl(url, mode: LaunchMode.externalApplication);
      } else {
        throw 'Could not launch $urlString';
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Could not open $label'),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    }
  }

  Widget _buildTextSection(String title, String content, IconData icon) {
    return Padding(
      padding: EdgeInsets.only(bottom: scaleFor(24)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionHeader(title),
          SizedBox(height: scaleFor(12)),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                icon,
                size: scaleFor(18),
                color: AppColor.primary.withValues(alpha: 0.7),
              ),
              SizedBox(width: scaleFor(12)),
              Expanded(
                child: Text(
                  content,
                  style: AppTypography.bodyMedium.copyWith(
                    color: AppColor.textPrimary,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildListSection(String title, List<String> items, IconData icon) {
    if (items.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: EdgeInsets.only(bottom: scaleFor(24)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionHeader(title),
          SizedBox(height: scaleFor(12)),
          ...items.map(
            (item) => Padding(
              padding: EdgeInsets.only(bottom: scaleFor(8)),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    icon,
                    size: scaleFor(18),
                    color: AppColor.primary.withValues(alpha: 0.7),
                  ),
                  SizedBox(width: scaleFor(12)),
                  Expanded(
                    child: Text(
                      item,
                      style: AppTypography.bodyMedium.copyWith(
                        color: AppColor.textPrimary,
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

  Widget _buildSectionHeader(String title) {
    return Text(
      title.toUpperCase(),
      style: AppTypography.caption.copyWith(
        color: AppColor.textTertiary,
        letterSpacing: 1.2,
        fontWeight: FontWeight.w700,
      ),
    );
  }
}
