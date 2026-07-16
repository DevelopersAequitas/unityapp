import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/features/profile/presentation/screens/member_profile_screen.dart';
import 'package:unity/features/profile/presentation/screens/profile_screen.dart';
import 'package:unity/features/peers/presentation/bloc/peers_bloc.dart';
import 'package:unity/features/peers/presentation/bloc/peers_state.dart';
import 'package:unity/features/profile/presentation/bloc/profile_bloc.dart';
import 'package:unity/features/profile/presentation/bloc/profile_state.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import '../../domain/entities/circle_details_entity.dart';
import 'circle_info_section.dart';

class CircleLeadershipSection extends StatelessWidget {
  final CircleDetailsEntity circle;
  // members param kept for API compat but no longer needed for ID lookup
  final List<CircleMemberEntity> members;

  const CircleLeadershipSection({
    super.key,
    required this.circle,
    required this.members,
  });

  void _navigateToMember(BuildContext context, String memberId) {
    if (memberId.isEmpty) return;

    String? currentUserId;
    try {
      final peersState = context.read<PeersBloc>().state;
      if (peersState is PeersLoaded) {
        currentUserId = peersState.currentUserId;
      }
    } catch (_) {}
    try {
      if (currentUserId == null) {
        final profileState = context.read<ProfileBloc>().state;
        if (profileState is ProfileSuccess) {
          currentUserId = profileState.profile.id;
        }
      }
    } catch (_) {}

    if (currentUserId != null && memberId == currentUserId) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => const ProfileScreen(isOwnProfile: true),
        ),
      );
    } else {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => MemberProfileScreen(memberId: memberId),
        ),
      );
    }
  }

  Widget _buildLeaderRow(
    BuildContext context, {
    required String role,
    required String name,
    required String city,
    required String company,
    required String memberId,
  }) {
    if (name.isEmpty) return const SizedBox.shrink();

    final isTappable = memberId.isNotEmpty;
    final initials = name.trim().isNotEmpty
        ? name.trim().split(RegExp(r'\s+')).map((w) => w[0]).take(2).join().toUpperCase()
        : '?';

    return InkWell(
      onTap: isTappable ? () => _navigateToMember(context, memberId) : null,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 2),
        child: Row(
          children: [
            // Initials avatar
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: AppColor.primary.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: Center(
                child: Text(
                  initials,
                  style: TextStyle(
                    color: AppColor.primary,
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            // Text content
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    role.toUpperCase(),
                    style: AppTypography.labelSmall.copyWith(
                      color: AppColor.primary,
                      fontWeight: FontWeight.w700,
                      fontSize: 10,
                      letterSpacing: 0.8,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    name,
                    style: AppTypography.bodyMedium.copyWith(
                      fontWeight: FontWeight.w700,
                      color: AppColor.textPrimary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (company.isNotEmpty || city.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      [if (company.isNotEmpty) company, if (city.isNotEmpty) city].join(' • '),
                      style: AppTypography.bodySmall.copyWith(
                        color: AppColor.textSecondary,
                        fontWeight: FontWeight.w500,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ],
              ),
            ),
            if (isTappable) ...[
              const SizedBox(width: 8),
              Icon(
                Icons.chevron_right_rounded,
                color: AppColor.primary,
                size: 22,
              ),
            ],
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final List<Widget> rows = [];

    void addRow({
      required String role,
      required String name,
      required String city,
      required String company,
      required String memberId,
    }) {
      if (name.isEmpty) return;
      if (rows.isNotEmpty) {
        rows.add(Divider(height: 1, color: AppColor.cardBorder));
      }
      rows.add(_buildLeaderRow(
        context,
        role: role,
        name: name,
        city: city,
        company: company,
        memberId: memberId,
      ));
    }

    addRow(
      role: 'Founder',
      name: circle.founderName,
      city: circle.founderCity,
      company: circle.founderCompany,
      memberId: circle.founderId,
    );

    addRow(
      role: 'Circle Director',
      name: circle.directorName,
      city: circle.directorCity,
      company: circle.directorCompany,
      memberId: circle.directorId,
    );

    addRow(
      role: 'Industry Director',
      name: circle.industryDirectorName,
      city: circle.industryDirectorCity,
      company: circle.industryDirectorCompany,
      memberId: circle.industryDirectorId,
    );

    addRow(
      role: 'DED',
      name: circle.dedName,
      city: circle.dedCity,
      company: circle.dedCompany,
      memberId: circle.dedId,
    );

    if (rows.isEmpty) return const SizedBox.shrink();

    return CircleInfoSection(
      title: 'Circle Leadership Team',
      icon: Icons.admin_panel_settings_outlined,
      children: rows,
    );
  }
}
