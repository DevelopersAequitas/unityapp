import 'package:flutter/material.dart';
import 'package:unity/features/introduced_peers/data/datasources/introduced_peers_remote_data_source.dart';
import 'package:unity/features/introduced_peers/domain/entities/introduced_peer_entity.dart';
import 'package:unity/features/introduced_peers/presentation/screens/introduced_peers_screen.dart';
import 'package:unity/features/profile/domain/entities/profile_entity.dart';
import 'package:unity/features/profile/presentation/screens/member_profile_screen.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/utils/media_url_utils.dart';

/// Section widget on MemberProfileScreen displaying Influencers
/// (Introduced By and Peers Introduced by this member).
class MemberProfileInfluencerSection extends StatefulWidget {
  final ProfileEntity member;

  const MemberProfileInfluencerSection({super.key, required this.member});

  @override
  State<MemberProfileInfluencerSection> createState() =>
      _MemberProfileInfluencerSectionState();
}

class _MemberProfileInfluencerSectionState
    extends State<MemberProfileInfluencerSection> {
  final IntroducedPeersRemoteDataSource _dataSource =
      IntroducedPeersRemoteDataSourceImpl();

  List<IntroducedPeerEntity> _introducedPeers = [];
  int _introducedPeersCount = 0;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _loadMemberIntroducedPeers();
  }

  Future<void> _loadMemberIntroducedPeers() async {
    if (widget.member.id.isEmpty) return;
    setState(() => _isLoading = true);
    try {
      final res = await _dataSource.getMemberIntroducedPeers(widget.member.id);
      if (mounted) {
        setState(() {
          _introducedPeersCount = (res['count'] as int?) ?? 0;
          _introducedPeers =
              (res['peers'] as List<IntroducedPeerEntity>?) ?? [];
          _isLoading = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final member = widget.member;
    final hasIntroducer = member.introducerName != null &&
        member.introducerName!.trim().isNotEmpty;
    final hasPeers = _introducedPeers.isNotEmpty;

    if (!hasIntroducer && !hasPeers && !_isLoading) {
      return const SizedBox.shrink();
    }

    final totalCount = _introducedPeersCount > 0
        ? _introducedPeersCount
        : (member.lifeImpactedCount > 0 ? member.lifeImpactedCount : 0);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 6.0),
      child: Container(
        padding: const EdgeInsets.all(14.0),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16.0),
          border: Border.all(
            color: AppColor.primaryUltraLight,
            width: 1.5,
          ),
          boxShadow: [
            BoxShadow(
              color: AppColor.primary.withValues(alpha: 0.04),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Section Header
            Row(
              children: [
                Icon(
                  Icons.stars_rounded,
                  size: 18.0,
                  color: AppColor.primary,
                ),
                const SizedBox(width: 6.0),
                Text(
                  'COMMUNITY BUILDERS',
                  style: AppTypography.caption.copyWith(
                    color: AppColor.primary,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.1,
                    fontSize: 12.0,
                  ),
                ),
                const SizedBox(width: 8.0),
                if (totalCount > 0)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8.0,
                      vertical: 2.0,
                    ),
                    decoration: BoxDecoration(
                      color: AppColor.primaryUltraLight,
                      borderRadius: BorderRadius.circular(10.0),
                      border: Border.all(
                        color: AppColor.primary.withValues(alpha: 0.2),
                        width: 1.0,
                      ),
                    ),
                    child: Text(
                      '$totalCount',
                      style: AppTypography.caption.copyWith(
                        color: AppColor.primary,
                        fontWeight: FontWeight.bold,
                        fontSize: 11.0,
                      ),
                    ),
                  ),
                const Spacer(),
                if (hasPeers)
                  InkWell(
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (ctx) => const IntroducedPeersScreen(),
                        ),
                      );
                    },
                    child: Text(
                      'View All',
                      style: AppTypography.caption.copyWith(
                        color: AppColor.primary,
                        fontWeight: FontWeight.w600,
                        fontSize: 12.0,
                      ),
                    ),
                  ),
              ],
            ),

            if (hasIntroducer) ...[
              const SizedBox(height: 10.0),
              _buildIntroducerTile(context, member),
            ],

            if (_isLoading) ...[
              const SizedBox(height: 10.0),
              const Center(
                child: SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2.0),
                ),
              ),
            ] else if (hasPeers) ...[
              const SizedBox(height: 10.0),
              SizedBox(
                height: 110.0,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: _introducedPeers.length,
                  separatorBuilder: (context, index) =>
                      const SizedBox(width: 10.0),
                  itemBuilder: (context, index) {
                    final peer = _introducedPeers[index];
                    return _buildPeerCard(context, peer);
                  },
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildIntroducerTile(BuildContext context, ProfileEntity member) {
    final avatarUrl = MediaUrlUtils.resolveMediaUrl(member.introducerAvatar);
    final hasAvatar = avatarUrl.isNotEmpty;
    final name = member.introducerName!.trim();

    return InkWell(
      onTap: () {
        if (member.introducerId != null &&
            member.introducerId!.isNotEmpty &&
            member.introducerId != member.id) {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) =>
                  MemberProfileScreen(memberId: member.introducerId!),
            ),
          );
        }
      },
      borderRadius: BorderRadius.circular(12.0),
      child: Container(
        padding: const EdgeInsets.all(10.0),
        decoration: BoxDecoration(
          color: AppColor.backgroundSecondary.withValues(alpha: 0.5),
          borderRadius: BorderRadius.circular(12.0),
        ),
        child: Row(
          children: [
            CircleAvatar(
              radius: 20.0,
              backgroundColor: AppColor.primaryUltraLight,
              backgroundImage: hasAvatar ? NetworkImage(avatarUrl) : null,
              child: !hasAvatar
                  ? Text(
                      name.isNotEmpty ? name[0].toUpperCase() : 'I',
                      style: AppTypography.bodyMedium.copyWith(
                        color: AppColor.primary,
                        fontWeight: FontWeight.bold,
                      ),
                    )
                  : null,
            ),
            const SizedBox(width: 10.0),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Introduced By',
                    style: AppTypography.caption.copyWith(
                      color: AppColor.textSecondary,
                      fontSize: 10.0,
                    ),
                  ),
                  Text(
                    name,
                    style: AppTypography.bodyMedium.copyWith(
                      color: AppColor.textPrimary,
                      fontWeight: FontWeight.bold,
                      fontSize: 13.5,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            Icon(
              Icons.arrow_forward_ios_rounded,
              size: 12.0,
              color: AppColor.textSecondary,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPeerCard(BuildContext context, IntroducedPeerEntity peer) {
    final avatarUrl = MediaUrlUtils.resolveMediaUrl(peer.profilePhotoUrl);
    final hasAvatar = avatarUrl.isNotEmpty;
    final name = peer.displayName;

    return InkWell(
      onTap: () {
        if (peer.id.isNotEmpty) {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => MemberProfileScreen(memberId: peer.id),
            ),
          );
        }
      },
      borderRadius: BorderRadius.circular(12.0),
      child: Container(
        width: 110.0,
        padding: const EdgeInsets.all(8.0),
        decoration: BoxDecoration(
          color: AppColor.backgroundSecondary.withValues(alpha: 0.5),
          borderRadius: BorderRadius.circular(12.0),
          border: Border.all(
            color: AppColor.dividerLight.withValues(alpha: 0.5),
            width: 0.8,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircleAvatar(
              radius: 18.0,
              backgroundColor: AppColor.primaryUltraLight,
              backgroundImage: hasAvatar ? NetworkImage(avatarUrl) : null,
              child: !hasAvatar
                  ? Text(
                      name.isNotEmpty ? name[0].toUpperCase() : 'P',
                      style: AppTypography.bodySmall.copyWith(
                        color: AppColor.primary,
                        fontWeight: FontWeight.bold,
                      ),
                    )
                  : null,
            ),
            const SizedBox(height: 6.0),
            Text(
              name,
              style: AppTypography.caption.copyWith(
                color: AppColor.textPrimary,
                fontWeight: FontWeight.w600,
                fontSize: 11.5,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
            ),
            if (peer.companyName.isNotEmpty || peer.designation.isNotEmpty) ...[
              const SizedBox(height: 2.0),
              Text(
                peer.companyName.isNotEmpty
                    ? peer.companyName
                    : peer.designation,
                style: AppTypography.caption.copyWith(
                  color: AppColor.textSecondary,
                  fontSize: 10.0,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
