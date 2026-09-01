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
import 'package:unity/utils/media_url_utils.dart';
import '../../domain/entities/circle_details_entity.dart';

class CircleLeadershipSection extends StatefulWidget {
  final CircleDetailsEntity circle;
  // members param kept for API compat but no longer needed for ID lookup
  final List<CircleMemberEntity> members;

  const CircleLeadershipSection({
    super.key,
    required this.circle,
    required this.members,
  });

  @override
  State<CircleLeadershipSection> createState() => _CircleLeadershipSectionState();
}

class _CircleLeadershipSectionState extends State<CircleLeadershipSection> {
  int _selectedTab = 0; // 0: Circle Leadership, 1: Regional Leadership

  @override
  void initState() {
    super.initState();
    if (widget.circle.circleLeadership.isEmpty && widget.circle.regionalLeadership.isNotEmpty) {
      _selectedTab = 1;
    }
  }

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

  String _formatChairRole(String rawRole) {
    final trimmed = rawRole.trim();
    final lower = trimmed.toLowerCase();

    if (lower.contains('business growth') ||
        (lower.contains('growth') && (lower.contains('chair') || lower.contains('committee')))) {
      return 'Chair - Business Growth Committee';
    }

    if (lower.contains('membership') &&
        (lower.contains('chair') || lower.contains('committee') || lower.contains('lead') || lower.contains('head') || lower == 'membership')) {
      return 'Chair - Membership Committee';
    }

    if ((lower.contains('events') || lower.contains('event') || lower.contains('program')) &&
        (lower.contains('chair') || lower.contains('committee') || lower.contains('lead') || lower.contains('head') || lower.contains('events & programs'))) {
      return 'Chair - Events & Programs Committee';
    }

    return trimmed;
  }

  Widget _buildLeaderRow(
    BuildContext context, {
    required String role,
    required String name,
    required String city,
    required String company,
    required String memberId,
    String avatar = '',
  }) {
    if (name.isEmpty) return const SizedBox.shrink();

    final formattedRole = _formatChairRole(role);
    final displayRole = formattedRole.startsWith('Chair - ')
        ? formattedRole
        : formattedRole.toUpperCase();

    final isTappable = memberId.isNotEmpty;
    final initials = name.trim().isNotEmpty
        ? name.trim().split(RegExp(r'\s+')).map((w) => w[0]).take(2).join().toUpperCase()
        : '?';

    String effectiveAvatar = MediaUrlUtils.resolveMediaUrl(avatar);
    if (effectiveAvatar.isEmpty) {
      try {
        final match = widget.circle.members.firstWhere(
          (m) => (memberId.isNotEmpty && m.id == memberId) || (name.isNotEmpty && m.name.toLowerCase() == name.toLowerCase()),
          orElse: () => widget.members.firstWhere(
            (m) => (memberId.isNotEmpty && m.id == memberId) || (name.isNotEmpty && m.name.toLowerCase() == name.toLowerCase()),
            orElse: () => const CircleMemberEntity(id: '', name: '', username: '', avatar: ''),
          ),
        );
        if (match.avatar.isNotEmpty) {
          effectiveAvatar = MediaUrlUtils.resolveMediaUrl(match.avatar);
        }
      } catch (_) {}
    }

    return InkWell(
      onTap: isTappable ? () => _navigateToMember(context, memberId) : null,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 2),
        child: Row(
          children: [
            // Avatar (network image if available, else initials)
            if (effectiveAvatar.isNotEmpty && (effectiveAvatar.startsWith('http://') || effectiveAvatar.startsWith('https://')))
              ClipRRect(
                borderRadius: BorderRadius.circular(22),
                child: Image.network(
                  effectiveAvatar,
                  width: 44,
                  height: 44,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) => Container(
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
                ),
              )
            else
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
                    displayRole,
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

  List<Widget> _buildLeaderRows(BuildContext context, List<CircleLeaderEntity> leaders) {
    final List<Widget> rows = [];
    for (int i = 0; i < leaders.length; i++) {
      final l = leaders[i];
      if (l.name.trim().isEmpty) continue;
      if (rows.isNotEmpty) {
        rows.add(Divider(height: 1, color: AppColor.cardBorder));
      }
      rows.add(_buildLeaderRow(
        context,
        role: l.role,
        name: l.name,
        city: l.city,
        company: l.company,
        memberId: l.id,
        avatar: l.avatar,
      ));
    }

    if (rows.isEmpty) {
      rows.add(
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Center(
            child: Text(
              'No leadership data available',
              style: AppTypography.bodySmall.copyWith(color: AppColor.textSecondary),
            ),
          ),
        ),
      );
    }
    return rows;
  }

  @override
  Widget build(BuildContext context) {
    final regionalLeaders = widget.circle.regionalLeadership;
    final circleLeaders = widget.circle.circleLeadership;

    if (regionalLeaders.isEmpty && circleLeaders.isEmpty) {
      return const SizedBox.shrink();
    }

    final activeLeaders = (_selectedTab == 0) ? circleLeaders : regionalLeaders;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
        border: Border.all(color: AppColor.borderLight, width: 0.5),
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Side-by-side Toggle Segment Control
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: AppColor.backgroundSecondary,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Expanded(
                  child: GestureDetector(
                    onTap: () {
                      setState(() {
                        _selectedTab = 0;
                      });
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      decoration: BoxDecoration(
                        color: _selectedTab == 0 ? AppColor.primary : Colors.transparent,
                        borderRadius: BorderRadius.circular(8),
                        boxShadow: _selectedTab == 0
                            ? [
                                BoxShadow(
                                  color: AppColor.primary.withValues(alpha: 0.2),
                                  blurRadius: 6,
                                  offset: const Offset(0, 2),
                                ),
                              ]
                            : [],
                      ),
                      child: Center(
                        child: Text(
                          'Circle Leadership',
                          style: AppTypography.bodySmall.bold.copyWith(
                            color: _selectedTab == 0 ? Colors.white : AppColor.textSecondary,
                            fontSize: 12,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: GestureDetector(
                    onTap: () {
                      setState(() {
                        _selectedTab = 1;
                      });
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      decoration: BoxDecoration(
                        color: _selectedTab == 1 ? AppColor.primary : Colors.transparent,
                        borderRadius: BorderRadius.circular(8),
                        boxShadow: _selectedTab == 1
                            ? [
                                BoxShadow(
                                  color: AppColor.primary.withValues(alpha: 0.2),
                                  blurRadius: 6,
                                  offset: const Offset(0, 2),
                                ),
                              ]
                            : [],
                      ),
                      child: Center(
                        child: Text(
                          'Regional Leadership',
                          style: AppTypography.bodySmall.bold.copyWith(
                            color: _selectedTab == 1 ? Colors.white : AppColor.textSecondary,
                            fontSize: 12,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          // Active List Rows
          ..._buildLeaderRows(context, activeLeaders),
        ],
      ),
    );
  }
}
