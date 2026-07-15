import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

import 'package:unity/features/profile/domain/entities/profile_entity.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/core/constants/app_environment.dart';
import 'package:unity/widgets/animated_rank_avatar.dart';

class ProfileShareCard extends StatelessWidget {
  final ProfileEntity profile;
  final int? connectionsOverride;
  final bool isSimplified;
  final int? p2pMeetings;
  final int? businessDeals;
  final int? testimonials;

  const ProfileShareCard({
    super.key,
    required this.profile,
    this.connectionsOverride,
    this.isSimplified = false,
    this.p2pMeetings,
    this.businessDeals,
    this.testimonials,
  });

  @override
  Widget build(BuildContext context) {
    final displayConnections = connectionsOverride ?? profile.connections;

    return Container(
      width: 350,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
        border: Border.all(
          color: AppColor.primary.withValues(alpha: 0.12),
          width: 1.5,
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Premium Header Band
          // Container(
          //   padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
          //   decoration: BoxDecoration(
          //     gradient: LinearGradient(
          //       colors: [
          //         AppColor.primary,
          //         AppColor.primary.withValues(alpha: 0.85),
          //       ],
          //       begin: Alignment.topLeft,
          //       end: Alignment.bottomRight,
          //     ),
          //     borderRadius: const BorderRadius.only(
          //       topLeft: Radius.circular(22),
          //       topRight: Radius.circular(22),
          //     ),
          //   ),
          //   child: Row(
          //     mainAxisAlignment: MainAxisAlignment.spaceBetween,
          //     children: [
          //       Column(
          //         crossAxisAlignment: CrossAxisAlignment.start,
          //         children: [
          //           Text(
          //             'PEERS GLOBAL',
          //             style: AppTypography.caption.copyWith(
          //               color: Colors.white.withValues(alpha: 0.9),
          //               fontWeight: FontWeight.w900,
          //               fontSize: 12,
          //               letterSpacing: 1.5,
          //             ),
          //           ),
          //           const SizedBox(height: 2),
          //           Text(
          //             'UNITY MEMBER CARD',
          //             style: AppTypography.caption.copyWith(
          //               color: Colors.white.withValues(alpha: 0.7),
          //               fontWeight: FontWeight.w700,
          //               fontSize: 9,
          //               letterSpacing: 1.0,
          //             ),
          //           ),
          //         ],
          //       ),
          //       _buildLogoIcon(),
          //     ],
          //   ),
          // ),

          // Body Content
          Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              children: [
                // Avatar with premium border
                Center(
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: AppColor.primary.withValues(alpha: 0.3),
                        width: 2.5,
                      ),
                    ),
                    child: AnimatedRankAvatar(
                      avatarUrl: profile.avatar,
                      userName: profile.fullName,
                      completionPercentage: profile.completionPercentage,
                      medalRank: profile.medalRank,
                      size: 90,
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // Full Name - strictly linear, ensuring no overlap or going below cover images
                Text(
                  profile.fullName.toUpperCase(),
                  style: AppTypography.h3.copyWith(
                    color: AppColor.textHeading,
                    fontWeight: FontWeight.w900,
                    fontSize: 20,
                    letterSpacing: 0.5,
                  ),
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),

                // Designation & Company
                if (profile.designation != null || profile.companyName != null)
                  Text(
                    _buildDesignationText(),
                    style: AppTypography.bodySmall.copyWith(
                      color: AppColor.primary,
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                    ),
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                const SizedBox(height: 16),

                const Divider(
                  height: 1,
                  thickness: 1,
                  color: Color(0xFFF1F3F5),
                ),
                const SizedBox(height: 16),

                // Professional Stats Row
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _buildStatItem(
                      'CONNECTIONS',
                      displayConnections.toString(),
                    ),
                    Container(
                      width: 1,
                      height: 28,
                      color: const Color(0xFFE9ECEF),
                    ),
                    _buildStatItem(
                      'LOCATION',
                      (profile.city != null && profile.city!.isNotEmpty)
                          ? profile.city!
                          : (profile.country != null &&
                                    profile.country!.isNotEmpty
                                ? profile.country!
                                : 'Global'),
                    ),
                    if (profile.experienceYears != null) ...[
                      Container(
                        width: 1,
                        height: 28,
                        color: const Color(0xFFE9ECEF),
                      ),
                      _buildStatItem(
                        'EXPERIENCE',
                        '${profile.experienceYears} Yrs',
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 20),

                // Collaboration Stats Row (P2P Meetings, Business Deals, Testimonials)
                if ((p2pMeetings != null && p2pMeetings! > 0) ||
                    (businessDeals != null && businessDeals! > 0) ||
                    (testimonials != null && testimonials! > 0)) ...[
                  const Divider(height: 1, thickness: 1, color: Color(0xFFF1F3F5)),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      if (p2pMeetings != null && p2pMeetings! > 0)
                        _buildStatItem('P2P MEETINGS', p2pMeetings.toString()),
                      if (p2pMeetings != null && p2pMeetings! > 0 && 
                          ((businessDeals != null && businessDeals! > 0) || (testimonials != null && testimonials! > 0)))
                        Container(width: 1, height: 28, color: const Color(0xFFE9ECEF)),
                      if (businessDeals != null && businessDeals! > 0)
                        _buildStatItem('BUSINESS DEALS', businessDeals.toString()),
                      if (businessDeals != null && businessDeals! > 0 && (testimonials != null && testimonials! > 0))
                        Container(width: 1, height: 28, color: const Color(0xFFE9ECEF)),
                      if (testimonials != null && testimonials! > 0)
                        _buildStatItem('TESTIMONIALS', testimonials.toString()),
                    ],
                  ),
                  const SizedBox(height: 20),
                ],

                // Business Details Section
                if ((profile.businessKeywords.isNotEmpty) ||
                    (profile.productsServicesOffered != null && profile.productsServicesOffered!.isNotEmpty)) ...[
                  const Divider(height: 1, thickness: 1, color: Color(0xFFF1F3F5)),
                  const SizedBox(height: 16),
                  if (profile.productsServicesOffered != null && profile.productsServicesOffered!.isNotEmpty) ...[
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'PRODUCTS / SERVICES',
                        style: AppTypography.caption.copyWith(
                          color: AppColor.textSecondary.withValues(alpha: 0.6),
                          fontSize: 8,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        profile.productsServicesOffered!,
                        style: AppTypography.bodySmall.copyWith(
                          color: AppColor.textHeading,
                          fontWeight: FontWeight.w700,
                          fontSize: 11,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                  if (profile.businessKeywords.isNotEmpty) ...[
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'BUSINESS KEYWORDS',
                        style: AppTypography.caption.copyWith(
                          color: AppColor.textSecondary.withValues(alpha: 0.6),
                          fontSize: 8,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: profile.businessKeywords
                            .take(5)
                            .map((kw) => _buildKeywordChip(kw))
                            .toList(),
                      ),
                    ),
                  ],
                  const SizedBox(height: 20),
                ],

                // QR Code Block
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8F9FA),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: Colors.black.withValues(alpha: 0.05),
                    ),
                  ),
                  child: Row(
                    children: [
                      _buildQRCode(size: 64),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'SCAN TO CONNECT',
                              style: AppTypography.caption.copyWith(
                                color: AppColor.textHeading,
                                fontWeight: FontWeight.w800,
                                fontSize: 10,
                                letterSpacing: 0.8,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Scan this QR code to view my full professional profile and connect with me.',
                              style: AppTypography.bodySmall.copyWith(
                                color: AppColor.textSecondary,
                                fontSize: 9.5,
                                height: 1.3,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }



  Widget _buildStatItem(String label, String value) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: AppTypography.caption.copyWith(
            color: AppColor.textSecondary.withValues(alpha: 0.6),
            fontSize: 8,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.5,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          value,
          style: AppTypography.bodySmall.copyWith(
            color: AppColor.textHeading,
            fontWeight: FontWeight.w800,
            fontSize: 12,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
  }

  Widget _buildQRCode({required double size}) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.black.withValues(alpha: 0.05)),
      ),
      child: QrImageView(
        data:
            'https://${AppEnvironment.appDomain}/register?ref=${profile.referralCode ?? profile.id}',
        version: QrVersions.auto,
        size: size,
        gapless: false,
        errorCorrectionLevel: QrErrorCorrectLevel.M,
        eyeStyle: const QrEyeStyle(
          eyeShape: QrEyeShape.square,
          color: AppColor.primary,
        ),
        dataModuleStyle: const QrDataModuleStyle(
          dataModuleShape: QrDataModuleShape.square,
          color: Colors.black,
        ),
      ),
    );
  }

  Widget _buildKeywordChip(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: AppColor.primary.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(
          color: AppColor.primary.withValues(alpha: 0.12),
        ),
      ),
      child: Text(
        text,
        style: AppTypography.caption.copyWith(
          color: AppColor.primary,
          fontWeight: FontWeight.bold,
          fontSize: 9,
        ),
      ),
    );
  }

  String _buildDesignationText() {
    final des = profile.designation;
    final com = profile.companyName;
    if (des != null && des.isNotEmpty && com != null && com.isNotEmpty) {
      return '$des at $com';
    }
    return (des != null && des.isNotEmpty)
        ? des
        : ((com != null && com.isNotEmpty) ? com : '');
  }
}
