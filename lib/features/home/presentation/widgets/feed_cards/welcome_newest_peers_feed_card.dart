import 'package:flutter/material.dart';
import 'package:unity_app/core/router/app_router.dart';
import 'package:unity_app/core/theme/app_color.dart';
import 'package:unity_app/core/utils/media_url_utils.dart';
import 'package:unity_app/core/widgets/app_avatar.dart';
import 'package:unity_app/features/peers/domain/entities/peer_entity.dart';

class WelcomeNewestPeersFeedCard extends StatelessWidget {
  final List<PeerEntity> newestPeers;

  const WelcomeNewestPeersFeedCard({super.key, required this.newestPeers});

  @override
  Widget build(BuildContext context) {
    if (newestPeers.isEmpty) return const SizedBox.shrink();

    final dark = Theme.of(context).brightness == Brightness.dark;
    final border = dark ? AppColor.darkBorder : AppColor.lightBorder;
    final title = dark ? AppColor.darkTextPrimary : AppColor.lightTextPrimary;
    final muted = dark
        ? AppColor.darkTextSecondary
        : AppColor.lightTextSecondary;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      padding: const EdgeInsets.fromLTRB(8, 5, 8, 2),
      decoration: BoxDecoration(
        color: dark ? AppColor.darkSurface : AppColor.lightSurface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: border),
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 0, 8, 5),
            child: Row(
              children: [
                Image.asset(
                  'assets/logo/peers_global_logo.png',
                  width: 34,
                  height: 34,
                  cacheWidth: 136,
                  excludeFromSemantics: true,
                ),
                const SizedBox(width: 5),
                Expanded(
                  child: Text(
                    'Welcome our new peers',
                    style: TextStyle(
                      color: title,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
          for (final peer in newestPeers.take(3)) ...[
            Divider(height: 1, color: border),
            _WelcomePeer(peer: peer, title: title, muted: muted),
          ],
        ],
      ),
    );
  }
}

class _WelcomePeer extends StatelessWidget {
  final PeerEntity peer;
  final Color title;
  final Color muted;

  const _WelcomePeer({
    required this.peer,
    required this.title,
    required this.muted,
  });

  @override
  Widget build(BuildContext context) {
    final name = peer.displayName.trim();
    final photo = MediaUrlUtils.resolve(peer.profilePhotoUrl);
    final dark = Theme.of(context).brightness == Brightness.dark;

    String details(String? first, String? second) => [
      first?.trim() ?? '',
      second?.trim() ?? '',
    ].where((part) => part.isNotEmpty).join(' · ');

    final business = details(peer.designation, peer.companyName);
    final location = details(peer.city, peer.category);

    Widget detailRow(IconData icon, String text, Color color) => Padding(
      padding: const EdgeInsets.only(top: 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 1),
            child: Icon(icon, size: 13, color: muted),
          ),
          const SizedBox(width: 4),
          Expanded(
            child: Text(
              text,
              style: TextStyle(color: color, fontSize: 12, height: 1.3),
            ),
          ),
        ],
      ),
    );

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 7),
      child: Row(
        children: [
          Expanded(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => Navigator.of(context).pushNamed(
                AppRoutes.peerProfile,
                arguments: peer.id,
              ),
              child: Row(
                children: [
                  AppAvatar(imageUrl: photo, name: name, size: 54),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          name,
                          style: TextStyle(
                            color: title,
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            height: 1.2,
                          ),
                        ),
                        if (business.isNotEmpty)
                          detailRow(
                            Icons.business_center_outlined,
                            business,
                            title.withValues(alpha: 0.82),
                          ),
                        if (location.isNotEmpty)
                          detailRow(
                            peer.city?.trim().isNotEmpty == true
                                ? Icons.location_on_outlined
                                : Icons.sell_outlined,
                            location,
                            muted,
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 8),
          FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: dark ? const Color(0xFF203756) : const Color(0xFFE3F1FF),
              foregroundColor: dark ? const Color(0xFF93C5FD) : AppColor.primaryBlue,
              minimumSize: const Size(0, 30),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(9)),
              textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
            ),
            onPressed: () => Navigator.of(context).pushNamed(
              AppRoutes.directChat,
              arguments: {
                'peerId': peer.id,
                'peerName': name,
                'peerAvatar': photo,
                'initial_message':
                    'Welcome to PeersGlobal, $name! Excited to connect and grow together.',
              },
            ),
            icon: const Icon(Icons.chat_bubble_outline_rounded, size: 15),
            label: const Text('Say hi'),
          ),
        ],
      ),
    );
  }
}
