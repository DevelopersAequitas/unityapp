import 'package:flutter/material.dart';
import '../../../../../core/theme/app_color.dart';
import '../../../../../core/widgets/app_avatar.dart';
import '../../../domain/entities/peer_profile_entity.dart';

class SpeedNetworkingCompletedPeerCard extends StatelessWidget {
  final PeerProfileEntity peer;
  final int impactScore;
  final String meetingNotes;
  final bool isConnected, isRequested, isFollowing;
  final VoidCallback onTapProfile,
      onTapPrimaryAction,
      onTapFollow,
      onTapMessage,
      onTapGiveReferral,
      onTapMeetingNotes;

  const SpeedNetworkingCompletedPeerCard({
    super.key,
    required this.peer,
    required this.impactScore,
    required this.meetingNotes,
    required this.isConnected,
    required this.isRequested,
    required this.isFollowing,
    required this.onTapProfile,
    required this.onTapPrimaryAction,
    required this.onTapFollow,
    required this.onTapMessage,
    required this.onTapGiveReferral,
    required this.onTapMeetingNotes,
  });

  Widget _metaRow(IconData icon, String text, Color color) => Padding(
    padding: const EdgeInsets.only(top: 1.5),
    child: Row(
      children: [
        Icon(icon, size: 10, color: color),
        const SizedBox(width: 2.5),
        Expanded(
          child: Text(
            text,
            style: TextStyle(fontSize: 10.5, color: color, height: 1.2),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    ),
  );

  Widget _btn({
    required String label,
    required IconData icon,
    required Color color,
    required Color border,
    Color? bg,
    required VoidCallback onTap,
  }) => Container(
    height: 36,
    decoration: BoxDecoration(
      color: bg ?? AppColor.transparent,
      borderRadius: BorderRadius.circular(8),
      border: Border.all(color: border, width: 1.1),
    ),
    child: Material(
      color: AppColor.transparent,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 13, color: color),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w500,
                    letterSpacing: 0.15,
                    color: color,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );

  Widget _primaryBtn(bool isDark, Color textSecondary) => Container(
    height: 36,
    decoration: BoxDecoration(
      gradient: !isRequested ? AppColor.brandGradient : null,
      color: isRequested
          ? (isDark ? AppColor.darkSurfaceSubtle : AppColor.lightSurfaceSubtle)
          : null,
      borderRadius: BorderRadius.circular(8),
      border: isRequested
          ? Border.all(
              color: isDark ? AppColor.darkBorder : AppColor.lightBorder,
            )
          : null,
    ),
    padding: !isRequested ? const EdgeInsets.all(1.1) : EdgeInsets.zero,
    child: Container(
      decoration: BoxDecoration(
        color: isRequested
            ? AppColor.transparent
            : (isDark ? AppColor.darkSurface : AppColor.white),
        borderRadius: BorderRadius.circular(7),
      ),
      child: Material(
        color: AppColor.transparent,
        borderRadius: BorderRadius.circular(7),
        child: InkWell(
          onTap: onTapPrimaryAction,
          borderRadius: BorderRadius.circular(7),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Center(
              child: isRequested
                  ? Text(
                      'REQUESTED',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w500,
                        letterSpacing: 0.15,
                        color: textSecondary,
                      ),
                    )
                  : ShaderMask(
                      blendMode: BlendMode.srcIn,
                      shaderCallback: (b) => AppColor.brandGradient
                          .createShader(Rect.fromLTWH(0, 0, b.width, b.height)),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            isConnected
                                ? Icons.calendar_month_rounded
                                : Icons.person_add_outlined,
                            size: 13,
                            color: AppColor.white,
                          ),
                          const SizedBox(width: 4),
                          Flexible(
                            child: Text(
                              isConnected ? 'SCHEDULE' : 'CONNECT',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w500,
                                letterSpacing: 0.15,
                                color: AppColor.white,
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
    ),
  );

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surface = isDark ? AppColor.darkSurface : AppColor.lightSurface;
    final subtle = isDark
        ? AppColor.darkSurfaceSubtle
        : AppColor.lightSurfaceSubtle;
    final border = isDark ? AppColor.darkBorder : AppColor.lightBorder;
    final textPrimary = isDark
        ? AppColor.darkTextPrimary
        : AppColor.lightTextPrimary;
    final textSecondary = isDark
        ? AppColor.darkTextSecondary
        : AppColor.lightTextSecondary;
    final roleCompany = [
      peer.designation.trim(),
      peer.company.trim(),
    ].where((s) => s.isNotEmpty).join(' · ');
    final category = peer.industry.trim().isNotEmpty
        ? peer.industry.trim()
        : (peer.skills.isNotEmpty ? peer.skills.first.trim() : '');
    const noteBg = Color(0xFFFFF7D3);
    const noteBorder = Color(0xFFEDE0A6);
    const noteIconColor = Color(0xFF6B5416);
    const noteTextColor = Color(0xFF3A2D0B);
    const noteBtnTextColor = Color(0xFF3A2D0B);

    return Container(
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: border),
      ),
      child: InkWell(
        onTap: onTapProfile,
        borderRadius: BorderRadius.circular(10),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AppAvatar(
                    imageUrl: peer.avatarUrl,
                    name: peer.name,
                    size: 38,
                    showOnlineBadge: true,
                    isOnline: true,
                    isPro: true,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                (peer.name.isNotEmpty
                                        ? peer.name
                                        : 'Peer Participant')
                                    .toUpperCase(),
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w500,
                                  color: textPrimary,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(width: 3),
                            const Icon(
                              Icons.verified_rounded,
                              size: 13,
                              color: AppColor.primaryBlue,
                            ),
                            const SizedBox(width: 4),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 5,
                                vertical: 1.5,
                              ),
                              decoration: BoxDecoration(
                                gradient: AppColor.brandGradient,
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: const Text(
                                'PRO',
                                style: TextStyle(
                                  fontSize: 8,
                                  fontWeight: FontWeight.w500,
                                  color: AppColor.white,
                                  letterSpacing: 0.4,
                                ),
                              ),
                            ),
                          ],
                        ),
                        if (peer.city.trim().isNotEmpty)
                          _metaRow(
                            Icons.location_on_rounded,
                            peer.city.trim(),
                            textSecondary,
                          ),
                        if (roleCompany.isNotEmpty)
                          _metaRow(
                            Icons.business_center_rounded,
                            roleCompany,
                            textSecondary,
                          ),
                        if (category.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 2.5),
                            child: ShaderMask(
                              blendMode: BlendMode.srcIn,
                              shaderCallback: (b) =>
                                  AppColor.brandGradient.createShader(
                                    Rect.fromLTWH(0, 0, b.width, b.height),
                                  ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.sell_outlined,
                                    size: 9,
                                    color: AppColor.white,
                                  ),
                                  const SizedBox(width: 3),
                                  Flexible(
                                    child: Text(
                                      category,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 9.5,
                                        fontWeight: FontWeight.w500,
                                        color: AppColor.white,
                                        letterSpacing: 0.1,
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
                  const SizedBox(width: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2.5,
                    ),
                    decoration: BoxDecoration(
                      color: isDark ? subtle : AppColor.lightSurfaceMuted,
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(
                        color: border.withValues(alpha: 0.8),
                        width: 0.8,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.person_rounded,
                          size: 13,
                          color: AppColor.primaryBlue,
                        ),
                        const SizedBox(width: 3),
                        Text(
                          '$impactScore',
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w500,
                            color: AppColor.primaryBlue,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              GestureDetector(
                onTap: onTapMeetingNotes,
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: noteBg,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: noteBorder),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.notes_outlined,
                        size: 13,
                        color: noteIconColor,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          meetingNotes.isNotEmpty
                              ? meetingNotes
                              : 'Add meeting notes...',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11.5,
                            color: meetingNotes.isNotEmpty
                                ? noteTextColor
                                : textSecondary,
                            fontStyle: meetingNotes.isEmpty
                                ? FontStyle.italic
                                : FontStyle.normal,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Icon(
                        Icons.edit_outlined,
                        size: 15,
                        color: AppColor.primaryBlue,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(child: _primaryBtn(isDark, textSecondary)),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _btn(
                      label: isFollowing ? 'FOLLOWING' : 'FOLLOW',
                      icon: isFollowing
                          ? Icons.check_rounded
                          : Icons.person_add_alt_1_outlined,
                      color: AppColor.primaryBlue,
                      border: AppColor.primaryBlue,
                      bg: isFollowing
                          ? AppColor.primaryBlue.withValues(alpha: 0.1)
                          : surface,
                      onTap: onTapFollow,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _btn(
                      label: 'MESSAGE',
                      icon: Icons.chat_bubble_outline_rounded,
                      color: AppColor.primaryBlue,
                      border: AppColor.primaryBlue,
                      bg: isDark
                          ? AppColor.primaryBlue.withValues(alpha: 0.14)
                          : AppColor.badgeBlueBg,
                      onTap: onTapMessage,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: _btn(
                      label: 'GIVE REFERRAL',
                      icon: Icons.card_giftcard_outlined,
                      color: AppColor.primaryBlue,
                      border: AppColor.primaryBlue.withValues(alpha: 0.45),
                      bg: AppColor.primaryBlue.withValues(alpha: 0.06),
                      onTap: onTapGiveReferral,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _btn(
                      label: 'SCHEDULE MEETING',
                      icon: Icons.calendar_today_outlined,
                      color: AppColor.primaryBlue,
                      border: AppColor.primaryBlue.withValues(alpha: 0.45),
                      bg: AppColor.primaryBlue.withValues(alpha: 0.06),
                      onTap: () => Navigator.of(context).pushNamed(
                        '/add-p2p-meeting',
                        arguments: {'peerId': peer.id, 'peerName': peer.name},
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
