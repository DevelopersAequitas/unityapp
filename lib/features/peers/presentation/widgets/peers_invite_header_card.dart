import 'package:font_awesome_flutter/font_awesome_flutter.dart';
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

    return BlocBuilder<ProfileBloc, ProfileState>(
      builder: (context, profileState) {
        final profile = profileState.profile;
        final code = _resolveReferralCode(profileState);
        final displayName = profile?.displayName ?? '';
        final link = InviteShareHelper.getReferralUrl(
          code,
          fallbackId: profile?.id,
        );

        final colors = Theme.of(context).colorScheme;
        final purple = AppColor.creativeHeadlineGradient.colors[1];
        return Container(
          margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [AppColor.primaryBlue, purple, AppColor.primaryPink],
              stops: const [0, 0.68, 1],
              begin: Alignment.bottomLeft,
              end: Alignment.topRight,
            ),
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: AppColor.black.withValues(alpha: 0.06),
                blurRadius: 8,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Share the Opportunity',
                            style: AppTypography.titleMedium.copyWith(
                              color: AppColor.white,
                            ),
                          ),
                          Text(
                            'Invite a friend to join Peers Global',
                            style: AppTypography.bodySmall.copyWith(
                              color: AppColor.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Tooltip(
                      message: code.isEmpty
                          ? 'Invite friends'
                          : 'Copy invite code $code',
                      child: IconButton(
                        onPressed: code.isEmpty
                            ? null
                            : () => _copyCode(context, code),
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints.tightFor(
                          width: 44,
                          height: 44,
                        ),
                        style: IconButton.styleFrom(
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        icon: const Icon(
                          Icons.people_alt_rounded,
                          color: AppColor.white,
                          size: 36,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Material(
                color: isDark ? AppColor.darkSurface : AppColor.white,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(12),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(4),
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final scale =
                          MediaQuery.textScalerOf(context).scale(11) / 11;
                      final stacked = constraints.maxWidth < 268 * scale;
                      final compact = constraints.maxWidth < 336 * scale;
                      final invite = Material(
                        borderRadius: BorderRadius.circular(12),
                        clipBehavior: Clip.antiAlias,
                        child: Ink(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [AppColor.primaryBlue, purple],
                            ),
                          ),
                          child: InkWell(
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => const InviteContactsScreen(),
                              ),
                            ),
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(minHeight: 44),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Flexible(
                                    child: Text(
                                      compact && !stacked
                                          ? 'Invite'
                                          : 'Invite a friend',
                                      style: AppTypography.labelMedium.copyWith(
                                        color: AppColor.white,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  const Icon(
                                    Icons.arrow_forward_rounded,
                                    size: 16,
                                    color: AppColor.white,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      );
                      final actions = Row(
                        children: [
                          _action(
                            'WhatsApp',
                            const FaIcon(
                              FontAwesomeIcons.whatsapp,
                              size: 20,
                              color: AppColor.success,
                            ),
                            () => _shareOnWhatsApp(
                              code: code.isEmpty ? 'PEERS' : code,
                              link: link,
                              displayName: displayName,
                            ),
                          ),
                          _divider(),
                          _action(
                            'Share',
                            _isSharing
                                ? const SizedBox.square(
                                    dimension: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : Icon(
                                    Icons.share_rounded,
                                    size: 20,
                                    color: isDark ? colors.primary : purple,
                                  ),
                            () => _shareGeneral(
                              code: code.isEmpty ? 'PEERS' : code,
                              link: link,
                              displayName: displayName,
                            ),
                          ),
                          _divider(),
                          _action(
                            'Copy link',
                            Icon(
                              Icons.copy_rounded,
                              size: 20,
                              color: isDark
                                  ? colors.primary
                                  : AppColor.primaryBlue,
                            ),
                            () => _copyLink(context, link),
                          ),
                          _divider(),
                          _action(
                            'QR code',
                            Icon(
                              Icons.qr_code_rounded,
                              size: 20,
                              color: colors.onSurface,
                            ),
                            () => Navigator.of(
                              context,
                            ).pushNamed(AppRoutes.qrCode, arguments: 1),
                          ),
                        ],
                      );
                      if (!_showSendInviteButton) return actions;
                      if (stacked) {
                        return Column(
                          children: [
                            invite,
                            const SizedBox(height: 4),
                            actions,
                          ],
                        );
                      }
                      return Row(
                        children: [
                          Expanded(flex: compact ? 22 : 35, child: invite),
                          const SizedBox(width: 4),
                          _divider(),
                          Expanded(flex: compact ? 78 : 65, child: actions),
                        ],
                      );
                    },
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _divider() =>
      const SizedBox(height: 28, child: VerticalDivider(width: 1));

  Widget _action(String label, Widget icon, VoidCallback onTap) => Expanded(
    flex: label == 'WhatsApp'
        ? 13
        : label == 'Share'
        ? 8
        : 10,
    child: InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 44),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            icon,
            const SizedBox(height: 4),
            Text(
              label,
              textAlign: TextAlign.center,
              style: AppTypography.labelSmall.copyWith(letterSpacing: 0),
            ),
          ],
        ),
      ),
    ),
  );
}
