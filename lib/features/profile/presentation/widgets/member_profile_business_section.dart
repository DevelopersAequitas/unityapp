import 'package:flutter/material.dart';
import 'package:unity/features/profile/domain/entities/profile_entity.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:url_launcher/url_launcher.dart';

class MemberProfileBusinessSection extends StatelessWidget {
  final ProfileEntity member;

  const MemberProfileBusinessSection({
    super.key,
    required this.member,
  });

  @override
  Widget build(BuildContext context) {
    final hasCompany =
        member.companyName != null && member.companyName!.trim().isNotEmpty;
    if (!hasCompany) return const SizedBox.shrink();

    final double w = MediaQuery.sizeOf(context).width;
    double scaleFor(double val) => w >= 600 ? val * 1.15 : val;

    final status = member.connectionStatus?.toLowerCase() ?? 'none';
    final isConnected = status == 'connected';

    final category = member.businessType ?? 'Business';
    final role = member.designation ?? 'Founder';

    // --- Build grid items — only include cells that have real data ---
    final List<_GridItem> gridItems = [];

    if (member.yearOfEstablishment != null && member.yearOfEstablishment! > 0) {
      gridItems.add(_GridItem(
        label: 'Established',
        value: 'Est. ${member.yearOfEstablishment}',
        color: Colors.grey.shade900,
      ));
    }

    if (member.numberOfEmployees != null &&
        member.numberOfEmployees!.isNotEmpty) {
      gridItems.add(_GridItem(
        label: 'Company Size',
        value: member.numberOfEmployees!,
        color: Colors.grey.shade900,
      ));
    }

    // Revenue: show "Hidden" when NOT connected (data may exist but is private).
    // When connected, only show if real data exists.
    if (!isConnected) {
      gridItems.add(_GridItem(
        label: 'Annual Revenue',
        value: 'Hidden',
        color: Colors.grey.shade400,
      ));
    } else if (member.annualRevenueRange != null &&
        member.annualRevenueRange!.isNotEmpty) {
      gridItems.add(_GridItem(
        label: 'Annual Revenue',
        value: member.annualRevenueRange!,
        color: Colors.grey.shade900,
      ));
    }

    final websiteRaw = member.businessWebsite?.trim().isNotEmpty == true
        ? member.businessWebsite!
        : (member.website?.trim().isNotEmpty == true ? member.website! : null);
    if (websiteRaw != null) {
      gridItems.add(_GridItem(
        label: 'Website',
        value: websiteRaw,
        color: AppColor.primary,
        onTap: () => _launchUrl(websiteRaw),
      ));
    }

    return Padding(
      padding:
          EdgeInsets.symmetric(horizontal: scaleFor(13), vertical: scaleFor(6)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Section Header
          Padding(
            padding:
                EdgeInsets.only(bottom: scaleFor(6), left: scaleFor(3)),
            child: Text(
              'BUSINESS PROFILE',
              style: TextStyle(
                fontSize: scaleFor(10.5),
                fontWeight: FontWeight.w800,
                letterSpacing: 1.2,
                color: Colors.grey.shade500,
              ),
            ),
          ),

          // Business Card
          Container(
            width: double.infinity,
            padding: EdgeInsets.all(scaleFor(14)),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(scaleFor(12)),
              border: Border.all(color: AppColor.borderLight),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Top Header Row — always shown when company name exists
                Row(
                  children: [
                    Container(
                      width: scaleFor(42),
                      height: scaleFor(42),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEFEAFE),
                        borderRadius: BorderRadius.circular(scaleFor(13)),
                      ),
                      child: const Icon(
                        Icons.apartment_rounded,
                        color: Color(0xFF6D44D6),
                        size: 23,
                      ),
                    ),
                    SizedBox(width: scaleFor(12)),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            member.companyName!,
                            style: TextStyle(
                              fontFamily: 'Plus Jakarta Sans',
                              fontSize: scaleFor(14.5),
                              fontWeight: FontWeight.w800,
                              color: Colors.grey.shade900,
                              height: 1.2,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          SizedBox(height: scaleFor(3)),
                          RichText(
                            text: TextSpan(
                              style: TextStyle(
                                fontSize: scaleFor(12),
                                fontWeight: FontWeight.w600,
                                color: Colors.grey.shade500,
                                fontFamily: 'Manrope',
                              ),
                              children: [
                                TextSpan(text: category),
                                const TextSpan(text: '  •  '),
                                TextSpan(text: role),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),

                // Grid section — only rendered when at least one item has data
                if (gridItems.isNotEmpty) ...[
                  SizedBox(height: scaleFor(11)),
                  const Divider(height: 1, thickness: 1),
                  SizedBox(height: scaleFor(11)),

                  // 2-column layout built from pairs — handles odd count gracefully
                  for (int i = 0; i < gridItems.length; i += 2) ...[
                    if (i > 0) SizedBox(height: scaleFor(11)),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                            child: _buildGridCell(gridItems[i], scaleFor)),
                        if (i + 1 < gridItems.length) ...[
                          SizedBox(width: scaleFor(11)),
                          Expanded(
                              child: _buildGridCell(
                                  gridItems[i + 1], scaleFor)),
                        ] else
                          const Expanded(child: SizedBox.shrink()),
                      ],
                    ),
                  ],
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGridCell(_GridItem item, double Function(double) scaleFor) {
    return GestureDetector(
      onTap: item.onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            item.label,
            style: TextStyle(
              fontSize: scaleFor(10.5),
              fontWeight: FontWeight.w600,
              color: Colors.grey.shade500,
            ),
          ),
          SizedBox(height: scaleFor(3)),
          Text(
            item.value,
            style: TextStyle(
              fontFamily: 'Plus Jakarta Sans',
              fontSize: scaleFor(13),
              fontWeight: FontWeight.w700,
              color: item.color,
              decoration: item.onTap != null
                  ? TextDecoration.underline
                  : TextDecoration.none,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Future<void> _launchUrl(String urlString) async {
    String formattedUrl = urlString;
    if (!formattedUrl.startsWith('http://') &&
        !formattedUrl.startsWith('https://')) {
      formattedUrl = 'https://$formattedUrl';
    }
    final uri = Uri.parse(formattedUrl);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    }
  }
}

class _GridItem {
  final String label;
  final String value;
  final Color color;
  final VoidCallback? onTap;

  const _GridItem({
    required this.label,
    required this.value,
    required this.color,
    this.onTap,
  });
}
