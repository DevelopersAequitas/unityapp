import 'package:flutter/material.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/services/profile_service.dart';
import 'package:unity/features/profile/presentation/screens/global_peer_certificate_screen.dart';
import 'package:unity/features/profile/domain/entities/profile_entity.dart';
import 'package:unity/models/profile_model.dart';

class GlobalPeerCertificateCard extends StatefulWidget {
  final UserProfile? profile;

  const GlobalPeerCertificateCard({super.key, this.profile});

  @override
  State<GlobalPeerCertificateCard> createState() => _GlobalPeerCertificateCardState();
}

class _GlobalPeerCertificateCardState extends State<GlobalPeerCertificateCard> {
  final ProfileService _profileService = ProfileService();
  bool _isLoading = true;
  bool _isVerified = false;

  @override
  void initState() {
    super.initState();
    _fetchCertificateStatus();
  }

  Future<void> _fetchCertificateStatus() async {
    try {
      final result = await _profileService.getMyGlobalPeerCertificate();
      if (result['success'] == true && result['data'] != null) {
        final data = result['data'] as Map<String, dynamic>;
        if (mounted) {
          setState(() {
            _isVerified = data['is_verified_peer'] == true;
            _isLoading = false;
          });
        }
      } else {
        if (mounted) {
          setState(() {
            _isLoading = false;
          });
        }
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  void _onViewPressed(BuildContext context) {
    if (widget.profile == null) return;
    
    // Create a dummy ProfileEntity to pass to the screen (since the screen expects a ProfileEntity)
    final profileEntity = ProfileEntity(
      id: widget.profile!.id,
      fullName: widget.profile!.fullName,
      username: widget.profile!.username,
      bio: widget.profile!.bio,
      avatar: widget.profile!.avatar,
      posts: widget.profile!.posts,
      connections: widget.profile!.connections,
      badges: widget.profile!.badges,
      isOwnProfile: true,
      isVerifiedPeer: _isVerified,
      referralCode: widget.profile!.referralCode,
    );

    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => GlobalPeerCertificateScreen(
          profile: profileEntity,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const SizedBox.shrink(); // Hide while loading certificate info
    }

    final double screenWidth = MediaQuery.of(context).size.width;
    final Color accentColor = AppColor.info;

    final String bannerBadge = _isVerified ? 'VIEW' : 'CLAIM';
    final String descriptionText = _isVerified
        ? 'Your Global Peer Certificate is ready!'
        : 'Verify your profile and claim your Certificate.';

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
      child: Container(
        width: screenWidth,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16.0),
          border: Border.all(
            color: accentColor.withValues(alpha: 0.15),
            width: 1.0,
          ),
          boxShadow: [
            BoxShadow(
              color: accentColor.withValues(alpha: 0.05),
              blurRadius: 16,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Blue accent bar on the left edge
              Container(
                width: 4.5,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [accentColor.withValues(alpha: 0.8), accentColor],
                  ),
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16.0,
                    vertical: 14.0,
                  ),
                  child: Row(
                    children: [
                      // Icon badge
                      Container(
                        padding: const EdgeInsets.all(8.0),
                        decoration: BoxDecoration(
                          color: AppColor.infoLight.withValues(alpha: 0.5),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.workspace_premium_outlined,
                          size: 20.0,
                          color: AppColor.info,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Flexible(
                                  child: Text(
                                    'Global Peer Certificate',
                                    style: AppTypography.body.copyWith(
                                      color: AppColor.textPrimary,
                                      fontSize: 13.0,
                                      fontWeight: FontWeight.w700,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                if (_isVerified) ...[
                                  const SizedBox(width: 4),
                                  Icon(
                                    Icons.verified,
                                    size: 14,
                                    color: AppColor.info,
                                  ),
                                ],
                              ],
                            ),
                            const SizedBox(height: 2),
                            Text(
                              descriptionText,
                              style: AppTypography.bodySmall.copyWith(
                                color: AppColor.textSecondary,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      // Action button
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColor.info,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 8,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(20),
                          ),
                        ),
                        onPressed: () => _onViewPressed(context),
                        child: Text(
                          bannerBadge,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
