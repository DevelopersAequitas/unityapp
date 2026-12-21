import 'package:flutter/material.dart';
import '../../../../core/router/app_router.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../core/theme/app_color.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/invite_share_helper.dart';
import '../../../../core/widgets/app_snack_bar.dart';
import '../../../profile/presentation/bloc/profile_bloc.dart';
import '../../../profile/presentation/bloc/profile_state.dart';
import '../../../referrals/presentation/screens/invite_contacts_screen.dart';
import '../../../../core/models/referral_campaign_config.dart';

class PeersInviteHeaderCard extends StatefulWidget {
  const PeersInviteHeaderCard({super.key});

  @override
  State<PeersInviteHeaderCard> createState() => _PeersInviteHeaderCardState();
}

class _PeersInviteHeaderCardState extends State<PeersInviteHeaderCard> {
  bool _isSharing = false;
  bool _showSendInviteButton = true;

  @override
  void initState() {
    super.initState();
    _loadConfig();
  }

  Future<void> _loadConfig() async {
    try {
      final config = await ReferralCampaignService.fetchConfig();
      if (mounted) {
        setState(() => _showSendInviteButton = config.showSendInviteButton);
      }
    } catch (e) {
      debugPrint("Failed to load referral config: $e");
    }
  }

  String _resolveReferralCode(ProfileState profileState) {
    return InviteShareHelper.resolveReferralCode(profile: profileState.profile);
  }

  void _copyCode(BuildContext context, String code) {
    if (code.isEmpty) return;
    Clipboard.setData(ClipboardData(text: code));
    HapticFeedback.lightImpact();
    AppSnackBar.showSuccess(context, 'Invite code copied: $code');
  }

  void _copyLink(BuildContext context, String link) {
    Clipboard.setData(ClipboardData(text: link));
    HapticFeedback.lightImpact();
    AppSnackBar.showSuccess(context, 'Invite link copied to clipboard!');
  }

  Future<void> _shareOnWhatsApp({
    required String code,
    required String link,
    required String displayName,
  }) async {
    final message = InviteShareHelper.getShareMessage(
      code: code,
      referralUrl: link,
      displayName: displayName,
      isOwn: true,
    );
    final encoded = Uri.encodeComponent(message);

    final whatsappUris = [
      Uri.parse('whatsapp://send?text=$encoded'),
      Uri.parse('https://api.whatsapp.com/send?text=$encoded'),
      Uri.parse('https://wa.me/?text=$encoded'),
    ];

    bool launched = false;
    for (final uri in whatsappUris) {
      try {
        final canLaunch = await canLaunchUrl(uri);
        if (canLaunch) {
          final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
          if (ok) {
            launched = true;
            break;
          }
        }
      } catch (_) {}
    }

    if (!launched) {
      try {
        final ok = await launchUrl(
          Uri.parse('whatsapp://send?text=$encoded'),
          mode: LaunchMode.externalNonBrowserApplication,
        );
        if (ok) launched = true;
      } catch (_) {}
    }

    if (!launched) {
      try {
        final ok = await launchUrl(
          Uri.parse('https://wa.me/?text=$encoded'),
          mode: LaunchMode.externalApplication,
        );
        if (ok) launched = true;
      } catch (_) {}
    }

    if (!launched && mounted) {
      await InviteShareHelper.shareWithQrCard(
        code: code,
        referralUrl: link,
        displayName: displayName,
        isOwn: true,
      );
    }
  }

  Future<void> _shareGeneral({
    required String code,
    required String link,
    required String displayName,
  }) async {
    if (_isSharing) return;
    setState(() => _isSharing = true);

    try {
      await InviteShareHelper.shareWithQrCard(
        code: code,
        referralUrl: link,
        displayName: displayName,
        isOwn: true,
      );
    } catch (e) {
      debugPrint('[PeersInviteHeaderCard] Error sharing general: $e');
    } finally {
      if (mounted) {
        setState(() => _isSharing = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryText = isDark
        ? AppColor.darkTextPrimary
        : AppColor.lightTextPrimary;

    return BlocBuilder<ProfileBloc, ProfileState>(
      builder: (context, profileState) {
        final profile = profileState.profile;
        final code = _resolveReferralCode(profileState);
        final displayName = profile?.displayName ?? '';
        final link = InviteShareHelper.getReferralUrl(
          code,
          fallbackId: profile?.id,
        );

        final cardBg = isDark ? const Color(0xFF141417) : Colors.white;
        final borderColor = isDark
            ? const Color(0xFF26262B)
            : const Color(0xFFE5E7EB);
        final pillBg = isDark
            ? const Color(0xFF1E1E23)
            : const Color(0xFFF3F4F6);

        return Container(
          margin: const EdgeInsets.fromLTRB(12, 4, 12, 6),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
          decoration: BoxDecoration(
            color: cardBg,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: borderColor, width: 0.8),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.3 : 0.04),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              // Row 1: Coin Icon + Incentive Text + Send Invite Chip
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Container(
                    width: 20,
                    height: 20,
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFB800).withValues(alpha: 0.16),
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: Image.asset(
                        'assets/images/coin.png',
                        width: 14,
                        height: 14,
                        fit: BoxFit.contain,
                        errorBuilder: (_, _, _) => const Icon(
                          Icons.monetization_on_rounded,
                          color: Color(0xFFFFB800),
                          size: 13,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'Invite & earn 1,000 coins',
                      style: AppTypography.titleSmall.copyWith(
                        color: primaryText,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        letterSpacing: -0.1,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (_showSendInviteButton)
                    InkWell(
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const InviteContactsScreen(),
                          ),
                        );
                      },
                      borderRadius: BorderRadius.circular(16),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3.5,
                        ),
                        decoration: BoxDecoration(
                          gradient: AppColor.brandGradient,
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [
                            BoxShadow(
                              color: AppColor.primaryBlue.withValues(
                                alpha: 0.25,
                              ),
                              blurRadius: 4,
                              offset: const Offset(0, 1),
                            ),
                          ],
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.send_rounded,
                              size: 10,
                              color: Colors.white,
                            ),
                            const SizedBox(width: 3.5),
                            Text(
                              'Send Invite',
                              style: AppTypography.labelSmall.copyWith(
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                                color: Colors.white,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 8),

              // Row 2: Compact Code Capsule + Action Buttons
              Row(
                children: [
                  // Compact Code Pill with Gradient Text
                  Expanded(
                    child: Container(
                      height: 34,
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      decoration: BoxDecoration(
                        color: pillBg,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: isDark
                              ? const Color(0xFF2C2C33)
                              : const Color(0xFFE2E8F0),
                          width: 0.8,
                        ),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: ShaderMask(
                              shaderCallback: (bounds) =>
                                  AppColor.brandGradient.createShader(
                                    Rect.fromLTWH(
                                      0,
                                      0,
                                      bounds.width,
                                      bounds.height,
                                    ),
                                  ),
                              blendMode: BlendMode.srcIn,
                              child: Text(
                                code.isNotEmpty ? code : '------',
                                style: AppTypography.titleSmall.copyWith(
                                  color: Colors.white,
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.8,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ),
                          const SizedBox(width: 4),
                          InkWell(
                            onTap: () => _copyCode(context, code),
                            borderRadius: BorderRadius.circular(12),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: isDark
                                    ? const Color(0xFF2C2C33)
                                    : Colors.white,
                                borderRadius: BorderRadius.circular(12),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.06),
                                    blurRadius: 2,
                                  ),
                                ],
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.copy_rounded,
                                    size: 14,
                                    color: isDark
                                        ? Colors.white70
                                        : Colors.black87,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),

                  // 1. WhatsApp Button (shares QR card + invite message)
                  _buildCircleButton(
                    context: context,
                    isDark: isDark,
                    backgroundColor: const Color(0xFF25D366),
                    isLoading: _isSharing,
                    customIcon: Image.asset(
                      'assets/images/whatsapp.png',
                      width: 17,
                      height: 17,
                      fit: BoxFit.contain,
                      errorBuilder: (_, _, _) => const Icon(
                        Icons.chat_bubble_outline_rounded,
                        color: Colors.white,
                        size: 15,
                      ),
                    ),
                    tooltip: 'Share QR on WhatsApp',
                    onTap: () => _shareOnWhatsApp(
                      code: code.isNotEmpty ? code : 'PEERS',
                      link: link,
                      displayName: displayName,
                    ),
                  ),
                  const SizedBox(width: 5),

                  // 2. Share Button (shares QR card + invite message)
                  _buildCircleButton(
                    context: context,
                    isDark: isDark,
                    backgroundColor: isDark
                        ? const Color(0xFF24242A)
                        : const Color(0xFFF1F3F5),
                    icon: Icons.share_outlined,
                    iconSize: 15,
                    iconColor: isDark ? Colors.white : Colors.black87,
                    tooltip: 'Share Invite & QR',
                    onTap: () => _shareGeneral(
                      code: code.isNotEmpty ? code : 'PEERS',
                      link: link,
                      displayName: displayName,
                    ),
                  ),
                  const SizedBox(width: 5),

                  // 3. Link Button
                  _buildCircleButton(
                    context: context,
                    isDark: isDark,
                    backgroundColor: isDark
                        ? const Color(0xFF24242A)
                        : const Color(0xFFF1F3F5),
                    icon: Icons.link_rounded,
                    iconSize: 16,
                    iconColor: isDark ? Colors.white : Colors.black87,
                    tooltip: 'Copy Invite Link',
                    onTap: () => _copyLink(context, link),
                  ),
                  const SizedBox(width: 5),

                  // 4. QR Code Button
                  _buildCircleButton(
                    context: context,
                    isDark: isDark,
                    backgroundColor: isDark
                        ? const Color(0xFF24242A)
                        : const Color(0xFFF1F3F5),
                    icon: Icons.qr_code_2_rounded,
                    iconSize: 16,
                    iconColor: isDark ? Colors.white : Colors.black87,
                    tooltip: 'Open QR Screen',
                    onTap: () {
                      // Opens My cards, where the Peers Global card is first.
                      Navigator.of(
                        context,
                      ).pushNamed(AppRoutes.qrCode, arguments: 1);
                    },
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildCircleButton({
    required BuildContext context,
    required bool isDark,
    Color? backgroundColor,
    IconData? icon,
    double iconSize = 16,
    Widget? customIcon,
    Color? iconColor,
    bool isLoading = false,
    required String tooltip,
    required VoidCallback onTap,
  }) {
    final borderColor = isDark
        ? const Color(0xFF33333C)
        : const Color(0xFFE2E8F0);

    return Tooltip(
      message: tooltip,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: isLoading ? null : onTap,
          borderRadius: BorderRadius.circular(17),
          child: Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: backgroundColor,
              shape: BoxShape.circle,
              border: backgroundColor != const Color(0xFF25D366)
                  ? Border.all(color: borderColor, width: 0.8)
                  : null,
            ),
            child: Center(
              child: isLoading
                  ? const SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : (customIcon ??
                        (icon != null
                            ? Icon(
                                icon,
                                size: iconSize,
                                color:
                                    iconColor ??
                                    (isDark ? Colors.white : Colors.black87),
                              )
                            : const SizedBox.shrink())),
            ),
          ),
        ),
      ),
    );
  }
}
