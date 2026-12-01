import 'package:flutter/material.dart';
import '../../../../core/di/app_dependencies.dart';
import '../../../../core/theme/app_color.dart';
import '../../../../core/widgets/app_avatar.dart';
import '../../../peers/domain/usecases/get_member_profile_usecase.dart';
import '../../domain/entities/peer_profile_entity.dart';

class SpeedNetworkingPeerInfoSheet extends StatefulWidget {
  final PeerProfileEntity? peer;
  final GetMemberProfileUseCase? getMemberProfileUseCase;
  final bool isRemoteAudioMuted;

  const SpeedNetworkingPeerInfoSheet({
    super.key,
    required this.peer,
    this.getMemberProfileUseCase,
    this.isRemoteAudioMuted = false,
  });

  @override
  State<SpeedNetworkingPeerInfoSheet> createState() =>
      _SpeedNetworkingPeerInfoSheetState();
}

class _SpeedNetworkingPeerInfoSheetState
    extends State<SpeedNetworkingPeerInfoSheet> {
  PeerProfileEntity? _hydratedPeer;
  String? _fetchedForPeerId;

  @override
  void initState() {
    super.initState();
    _syncPeerDetails();
  }

  @override
  void didUpdateWidget(covariant SpeedNetworkingPeerInfoSheet oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.peer?.id != widget.peer?.id ||
        oldWidget.peer != widget.peer) {
      if (oldWidget.peer?.id != widget.peer?.id) {
        _hydratedPeer = null;
        _fetchedForPeerId = null;
      }
      _syncPeerDetails();
    }
  }

  bool _needsHydration(PeerProfileEntity p) {
    final hasCategory = p.industry.trim().isNotEmpty || p.skills.isNotEmpty;
    return p.impactScore <= 0 ||
        p.city.trim().isEmpty ||
        p.designation.trim().isEmpty ||
        p.company.trim().isEmpty ||
        !hasCategory;
  }

  Future<void> _syncPeerDetails() async {
    final peer = widget.peer;
    if (peer == null || peer.id.isEmpty || peer.id.startsWith('demo_')) return;
    if (!_needsHydration(peer)) return;
    if (_fetchedForPeerId == peer.id) return;
    _fetchedForPeerId = peer.id;

    GetMemberProfileUseCase? profileUc = widget.getMemberProfileUseCase;
    try {
      profileUc ??= AppDependencies.instance.getMemberProfileUseCase;
    } catch (_) {}
    if (profileUc == null) return;

    try {
      final profile = await profileUc(peer.id);
      if (!mounted || widget.peer?.id != peer.id) return;
      setState(() {
        _hydratedPeer = peer.mergeWithMemberProfile(profile);
      });
    } catch (_) {}
  }

  Widget _metaRow(IconData icon, String text, Color color) => Padding(
    padding: const EdgeInsets.only(top: 2),
    child: Row(
      children: [
        Icon(icon, size: 11, color: color),
        const SizedBox(width: 3),
        Expanded(
          child: Text(
            text,
            style: TextStyle(fontSize: 11, color: color, height: 1.25),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final p = _hydratedPeer ?? widget.peer;
    if (p == null) return const SizedBox.shrink();

    final mutedWhite = AppColor.white.withValues(alpha: 0.78);
    final roleCompany = [
      p.designation.trim(),
      p.company.trim(),
    ].where((s) => s.isNotEmpty).join(' · ');
    final category = p.industry.trim().isNotEmpty
        ? p.industry.trim()
        : (p.skills.isNotEmpty ? p.skills.first.trim() : '');

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppColor.black.withValues(alpha: 0.68),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColor.white.withValues(alpha: 0.16)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              AppAvatar(
                imageUrl: p.avatarUrl,
                name: p.name,
                size: 40,
                showOnlineBadge: true,
                isOnline: true,
                isPro: true,
              ),
              if (widget.isRemoteAudioMuted)
                Positioned(
                  top: -8,
                  right: -6,
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEF4444),
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.black, width: 1.5),
                    ),
                    child: const Icon(
                      Icons.mic_off_rounded,
                      size: 13,
                      color: Colors.white,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        (p.name.isNotEmpty ? p.name : 'Peer Participant')
                            .toUpperCase(),
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: AppColor.white,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 4),
                    const Icon(
                      Icons.verified_rounded,
                      size: 13.5,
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
                if (p.city.trim().isNotEmpty)
                  _metaRow(
                    Icons.location_on_rounded,
                    p.city.trim(),
                    mutedWhite,
                  ),
                if (roleCompany.isNotEmpty)
                  _metaRow(
                    Icons.business_center_rounded,
                    roleCompany,
                    mutedWhite,
                  ),
                if (category.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 3),
                    child: ShaderMask(
                      blendMode: BlendMode.srcIn,
                      shaderCallback: (b) => AppColor.brandGradient
                          .createShader(Rect.fromLTWH(0, 0, b.width, b.height)),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.sell_outlined,
                            size: 10,
                            color: AppColor.white,
                          ),
                          const SizedBox(width: 3),
                          Flexible(
                            child: Text(
                              category,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 10.5,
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
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3.5),
            decoration: BoxDecoration(
              color: AppColor.white.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: AppColor.white.withValues(alpha: 0.2),
                width: 0.8,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.person_rounded,
                  size: 13.5,
                  color: AppColor.primaryBlue,
                ),
                const SizedBox(width: 3),
                Text(
                  '${p.impactScore}',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: AppColor.white,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
