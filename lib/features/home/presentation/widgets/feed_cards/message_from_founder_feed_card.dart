import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity_app/core/router/app_router.dart';
import 'package:unity_app/core/theme/app_color.dart';
import 'package:unity_app/core/utils/media_url_utils.dart';
import 'package:unity_app/features/home/presentation/widgets/feed_cards/theme/timeline_card_theme.dart';
import 'package:unity_app/features/peers/domain/entities/peer_entity.dart';
import 'package:unity_app/features/peers/domain/usecases/get_member_profile_usecase.dart';
import 'package:unity_app/features/profile/domain/entities/profile_entity.dart';

import 'feed_peer_header.dart';

class MessageFromFounderFeedCard extends StatelessWidget {
  final PeerEntity founder;
  final String? videoUrl;
  final String? videoThumbnailUrl;
  final String noteHeadline;
  final String noteBody;
  final String noteDate;
  final VoidCallback? onReplyTap;
  final VoidCallback? onReadLetterTap;

  const MessageFromFounderFeedCard({
    super.key,
    this.founder = const PeerEntity(
      id: '',
      displayName: 'Dr. Pravin Parmar',
      designation: 'Founder',
      companyName: 'PeersGlobal',
    ),
    this.videoUrl,
    this.videoThumbnailUrl,
    this.noteHeadline = 'Why Peer Trust is Your Most Scalable Capital in 2026',
    this.noteBody =
        'Every MSME has the capacity to build a national footprint. In this community, we do not trade transactions — we invest in long-term relationships and mutual integrity .',
    this.noteDate = 'November 2026 Edition',
    this.onReplyTap,
    this.onReadLetterTap,
  });

  void _handleReply(BuildContext context) {
    if (onReplyTap != null) {
      onReplyTap!();
    } else if (founder.id.trim().isNotEmpty) {
      _openFounderChat(context);
    } else {
      Navigator.pushNamed(
        context,
        AppRoutes.directChat,
        arguments: {
          'peerUserId': founder.id,
          'peerName': founder.displayName,
          'initialMessage':
              'Respected ${founder.displayName}, reading your note on "$noteHeadline". Here are my thoughts:',
        },
      );
    }
  }

  void _openFounderChat(BuildContext context) {
    if (founder.id.trim().isEmpty) return;
    Navigator.of(context).pushNamed(
      AppRoutes.directChat,
      arguments: {
        'peerId': founder.id,
        'peerName': founder.displayName,
        'peerAvatar': founder.profilePhotoUrl == null
            ? null
            : MediaUrlUtils.resolve(founder.profilePhotoUrl!),
        'initial_message':
            'Hi ${founder.displayName}, I read your note on "$noteHeadline" and would love to connect.',
      },
    );
  }

  void _showFullNote(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: dark ? AppColor.darkSurface : Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 12, 22, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 38,
                  height: 4,
                  decoration: BoxDecoration(
                    color: dark ? AppColor.darkBorder : AppColor.lightBorder,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Text(
                noteHeadline,
                style: TextStyle(
                  color: dark
                      ? AppColor.darkTextPrimary
                      : AppColor.lightTextPrimary,
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 14),
              Text(
                noteBody,
                style: TextStyle(
                  color: dark
                      ? AppColor.darkTextSecondary
                      : AppColor.lightTextSecondary,
                  fontSize: 15,
                  height: 1.55,
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () {
                    Navigator.of(sheetContext).pop();
                    _handleReply(context);
                  },
                  icon: const Icon(Icons.reply_rounded),
                  label: const Text('Reply to the founder'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: TimelineCardTheme.navy,
                    foregroundColor: Colors.white,
                    minimumSize: const Size.fromHeight(48),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final ink = dark ? AppColor.darkTextPrimary : AppColor.lightTextPrimary;
    final muted = dark
        ? AppColor.darkTextSecondary
        : AppColor.lightTextSecondary;
    final border = dark ? AppColor.darkBorder : AppColor.lightBorder;

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 9),
      decoration: BoxDecoration(
        color: dark ? AppColor.darkSurface : Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: dark ? 0.18 : 0.035),
            blurRadius: 7,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Image.asset(
                'assets/logo/logo-full.png',
                width: 128,
                height: 32,
                fit: BoxFit.contain,
                excludeFromSemantics: true,
              ),
              const SizedBox(width: 10),
              Container(width: 1, height: 25, color: border),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'A note from our founder',
                  maxLines: 2,
                  style: TextStyle(
                    color: muted,
                    fontFamily: 'Inter',
                    fontSize: 12,
                    height: 1.15,
                  ),
                ),
              ),
            ],
          ),
          Divider(height: 12, color: border),
          _FounderPeerHeader(peer: founder),
          if (videoUrl?.trim().isNotEmpty == true) ...[
            const SizedBox(height: 12),
            GestureDetector(
              onTap:
                  onReadLetterTap ??
                  () => Navigator.pushNamed(context, AppRoutes.shorts),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    SizedBox(
                      width: double.infinity,
                      height: 180,
                      child: videoThumbnailUrl?.trim().isNotEmpty == true
                          ? CachedNetworkImage(
                              imageUrl: MediaUrlUtils.resolve(
                                videoThumbnailUrl!,
                              ),
                              fit: BoxFit.cover,
                            )
                          : ColoredBox(
                              color: dark
                                  ? AppColor.darkSurfaceSubtle
                                  : AppColor.lightSurfaceSubtle,
                            ),
                    ),
                    const CircleAvatar(
                      backgroundColor: Color(0xB3000000),
                      child: Icon(
                        Icons.play_arrow_rounded,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
          const SizedBox(height: 14),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.only(left: 12),
            decoration: BoxDecoration(
              border: Border(
                left: BorderSide(color: TimelineCardTheme.gold, width: 4),
              ),
            ),
            child: Text(
              noteHeadline,
              style: TextStyle(
                color: ink,
                fontFamily: 'Inter',
                fontSize: 20,
                height: 1.15,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
            decoration: BoxDecoration(
              color: dark ? const Color(0xFF202D3B) : const Color(0xFFEFF7FC),
              borderRadius: BorderRadius.circular(13),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  '“',
                  style: TextStyle(
                    color: AppColor.primaryBlue,
                    fontFamily: 'Georgia',
                    fontSize: 46,
                    height: 0.8,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  noteBody,
                  style: TextStyle(
                    color: ink,
                    fontFamily: 'Inter',
                    fontSize: 14,
                    height: 1.45,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton(
              onPressed: onReadLetterTap ?? () => _showFullNote(context),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColor.primaryBlue,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(9),
                ),
                textStyle: const TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
              child: const Text("Read the founder's note"),
            ),
          ),
        ],
      ),
    );
  }
}

class _FounderPeerHeader extends StatefulWidget {
  final PeerEntity peer;

  const _FounderPeerHeader({required this.peer});

  @override
  State<_FounderPeerHeader> createState() => _FounderPeerHeaderState();
}

class _FounderPeerHeaderState extends State<_FounderPeerHeader> {
  late final Future<ProfileEntity?> _profile = _loadProfile();

  Future<ProfileEntity?> _loadProfile() async {
    final hasDetails =
        widget.peer.companyName?.trim().isNotEmpty == true &&
        widget.peer.designation?.trim().isNotEmpty == true &&
        widget.peer.city?.trim().isNotEmpty == true &&
        widget.peer.lifeImpactedCount != null;
    if (hasDetails || widget.peer.id.trim().isEmpty) {
      return null;
    }
    try {
      return await context.read<GetMemberProfileUseCase>().call(widget.peer.id);
    } catch (_) {
      return null;
    }
  }

  String? _text(String? value) {
    final text = value?.trim();
    return text == null || text.isEmpty ? null : text;
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<ProfileEntity?>(
    future: _profile,
    builder: (context, snapshot) {
      final profile = snapshot.data;
      final peer = widget.peer;
      if (profile == null ||
          ![profile.id, profile.userId, profile.peerId].any(
            (id) => id?.trim().toLowerCase() == peer.id.trim().toLowerCase(),
          )) {
        return FeedPeerHeader(
          peer: peer,
          showCategory: false,
          singleLineName: true,
        );
      }
      var category = _text(peer.category);
      if (category == null) {
        for (final item in profile.categories) {
          category = _text(item.level4) ?? _text(item.level3);
          if (category != null) break;
        }
      }
      return FeedPeerHeader(
        showCategory: false,
        singleLineName: true,
        peer: peer.copyWith(
          displayName: peer.displayName == 'Dr. Pravin Parmar'
              ? _text(profile.displayName) ?? peer.displayName
              : peer.displayName,
          profilePhotoUrl:
              _text(peer.profilePhotoUrl) ??
              (_text(profile.profilePhotoUrl) == null
                  ? null
                  : MediaUrlUtils.resolve(profile.profilePhotoUrl!)),
          designation: _text(peer.designation) ?? _text(profile.designation),
          companyName: _text(peer.companyName) ?? _text(profile.companyName),
          city: _text(peer.city) ?? _text(profile.city?.name),
          category:
              category ??
              _text(profile.businessSubCategory) ??
              _text(profile.businessCategory),
          lifeImpactedCount:
              peer.lifeImpactedCount ?? profile.lifeImpactedCount,
          isVerified: peer.isVerified || profile.isVerified,
          isPro: peer.isPro || profile.isPro,
        ),
      );
    },
  );
}
