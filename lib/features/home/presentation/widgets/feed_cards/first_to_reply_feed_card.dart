import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity_app/core/router/app_router.dart';
import 'package:unity_app/core/theme/app_color.dart';
import 'package:unity_app/core/utils/media_url_utils.dart';
import 'package:unity_app/features/asks/domain/entities/ask_flow_entity.dart';
import 'package:unity_app/features/asks/domain/entities/ask_match_peer_entity.dart';
import 'package:unity_app/features/asks/domain/entities/ask_submission_entity.dart';
import 'package:unity_app/features/asks/domain/entities/ask_type_entity.dart';
import 'package:unity_app/features/peers/domain/entities/peer_entity.dart';
import 'package:unity_app/features/peers/domain/usecases/get_member_profile_usecase.dart';
import 'package:unity_app/features/profile/domain/entities/profile_entity.dart';

import 'feed_peer_header.dart';

class FirstToReplyFeedCard extends StatelessWidget {
  final PeerEntity author;
  final String askId;
  final String title;
  final String snippet;
  final Map<String, dynamic> askData;

  const FirstToReplyFeedCard({
    super.key,
    required this.author,
    required this.askId,
    required this.title,
    required this.snippet,
    required this.askData,
  });

  void _openCollaborationResponse(
    BuildContext context, {
    required String stance,
  }) {
    final flowMap = askData['flow'] is Map ? askData['flow'] as Map : {};
    final typeMap = askData['type'] is Map ? askData['type'] as Map : {};
    final rawFlowCode =
        (flowMap['code'] ?? askData['flow_code'] ?? 'collaboration')
            .toString()
            .trim();
    final flowCode = rawFlowCode.isEmpty ? 'collaboration' : rawFlowCode;
    final flowName = (flowMap['name'] ?? 'Find a Collaborator').toString();
    final flow = AskFlowEntity(
      id: (flowMap['id'] ?? flowCode).toString(),
      code: flowCode,
      name: flowName,
      description: '',
    );
    final typeCode =
        (typeMap['code'] ?? askData['type_code'] ?? 'general').toString();
    final type = AskTypeEntity(
      id: (typeMap['id'] ?? typeCode).toString(),
      flowId: flow.id,
      code: typeCode,
      name: (typeMap['name'] ?? typeMap['label'] ?? flowName).toString(),
    );
    final peer = AskMatchPeerEntity(
      id: author.id,
      name: author.displayName,
      businessType: author.companyName ?? '',
      location: author.city ?? '',
      typeLabel: type.name,
      isTypeMatched: true,
      capitalLabel: '',
      isCapitalMatched: true,
      stageLabel: '',
      isStageMatched: true,
      peer: author,
    );
    final submission = AskSubmissionEntity(
      flow: flow,
      type: type,
      goal: title,
    );

    Navigator.of(context).pushNamed(
      AppRoutes.askExpressInterest,
      arguments: {
        'peer': peer,
        'submission': submission,
        'askId': askId,
        'initialStance': stance,
      },
    );
  }

  void _openAskDetail(BuildContext context) {
    final id = askId;
    Navigator.of(context).pushNamed(
      AppRoutes.asksCollaboration,
      arguments: {
        'initialTab': 1,
        if (id.isNotEmpty) 'highlightAskId': id,
        if (id.isNotEmpty) 'askId': id,
        'openSpecificAsk': true,
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final border = dark ? AppColor.darkBorder : AppColor.lightBorder;
    final ink = dark ? AppColor.darkTextPrimary : AppColor.lightTextPrimary;
    final red = dark ? const Color(0xFFFF9999) : const Color(0xFFCD1626);
    final blue = dark ? const Color(0xFF93C5FD) : AppColor.primaryBlue;

    Widget action(String label, String stance) => Expanded(
      child: TextButton(
        style: TextButton.styleFrom(
          foregroundColor: blue,
          padding: const EdgeInsets.symmetric(horizontal: 3),
          textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
        ),
        onPressed: () => _openCollaborationResponse(context, stance: stance),
        child: Text(label, textAlign: TextAlign.center),
      ),
    );

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      color: dark ? AppColor.darkSurface : AppColor.lightSurface,
      elevation: 0,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _AskPeerHeader(key: ValueKey(author.id), peer: author),
          Divider(height: 1, indent: 14, endIndent: 14, color: border),
          InkWell(
            onTap: () => _openAskDetail(context),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: red.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.access_time_rounded, size: 14, color: red),
                        const SizedBox(width: 5),
                        Flexible(
                          child: Text(
                            'URGENT BUSINESS ASK',
                            style: TextStyle(
                              color: red,
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    title,
                    style: TextStyle(
                      color: ink,
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      height: 1.2,
                    ),
                  ),
                  if (snippet.isNotEmpty && snippet != title) ...[
                    const SizedBox(height: 5),
                    Text(
                      snippet,
                      maxLines: 4,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: ink.withValues(alpha: 0.78), height: 1.35),
                    ),
                  ],
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: AppColor.primaryBlue,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
              onPressed: () => _openCollaborationResponse(
                context,
                stance: 'can_help_directly',
              ),
              child: const Text('I can help'),
            ),
          ),
          Row(
            children: [
              action('I know someone', 'know_someone'),
              Container(width: 1, height: 22, color: border),
              action('Introduce a peer', 'introduce_peer'),
            ],
          ),
        ],
      ),
    );
  }
}

class _AskPeerHeader extends StatefulWidget {
  final PeerEntity peer;

  const _AskPeerHeader({required super.key, required this.peer});

  @override
  State<_AskPeerHeader> createState() => _AskPeerHeaderState();
}

class _AskPeerHeaderState extends State<_AskPeerHeader> {
  static final Map<String, ProfileEntity> _profileCache = {};
  static final Map<String, Future<ProfileEntity>> _profileLookups = {};

  // A lazy timeline can dispose this row offscreen. Reuse both an in-flight
  // lookup and its resolved profile when the user scrolls back to the card.
  late final Future<ProfileEntity> _profile = _loadProfile(widget.peer.id);

  Future<ProfileEntity> _loadProfile(String peerId) {
    final key = peerId.trim().toLowerCase();
    return _profileLookups.putIfAbsent(key, () async {
      try {
        final profile = await context.read<GetMemberProfileUseCase>()(peerId);
        _profileCache[key] = profile;
        return profile;
      } catch (_) {
        _profileLookups.remove(key);
        rethrow;
      }
    });
  }

  String? _nonEmpty(String? value) {
    final text = value?.trim();
    return text == null || text.isEmpty ? null : text;
  }

  Widget _headerWithProfile(PeerEntity peer, ProfileEntity? profile) {
    if (profile == null ||
        ![profile.id, profile.userId, profile.peerId].any(
          (id) => id?.trim().toLowerCase() == peer.id.trim().toLowerCase(),
        )) {
      return FeedPeerHeader(peer: peer);
    }

    final photo = _nonEmpty(profile.profilePhotoUrl);
    return FeedPeerHeader(
      peer: peer.copyWith(
        displayName: peer.displayName == 'Fellow Peer'
            ? _nonEmpty(profile.displayName) ?? peer.displayName
            : peer.displayName,
        profilePhotoUrl: _nonEmpty(peer.profilePhotoUrl) ??
            (photo == null ? null : MediaUrlUtils.resolve(photo)),
        designation: _nonEmpty(peer.designation) ?? _nonEmpty(profile.designation),
        companyName: _nonEmpty(peer.companyName) ?? _nonEmpty(profile.companyName),
        city: _nonEmpty(peer.city) ?? _nonEmpty(profile.city?.name),
        lifeImpactedCount: peer.lifeImpactedCount ?? profile.lifeImpactedCount,
        category: _nonEmpty(peer.category) ??
            _nonEmpty(profile.categories.firstOrNull?.level4) ??
            _nonEmpty(profile.businessSubCategory) ??
            _nonEmpty(profile.businessCategory),
        isVerified: peer.isVerified || profile.isVerified,
        isPro: peer.isPro || profile.isPro,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final peer = widget.peer;
    if (_nonEmpty(peer.companyName) != null &&
        _nonEmpty(peer.designation) != null &&
        _nonEmpty(peer.city) != null &&
        peer.lifeImpactedCount != null &&
        peer.displayName != 'Fellow Peer') {
      return FeedPeerHeader(peer: peer);
    }

    final cachedProfile = _profileCache[peer.id.trim().toLowerCase()];
    if (cachedProfile != null) {
      return _headerWithProfile(peer, cachedProfile);
    }

    return FutureBuilder<ProfileEntity>(
      future: _profile,
      builder: (context, snapshot) {
        return _headerWithProfile(peer, snapshot.data);
      },
    );
  }
}
