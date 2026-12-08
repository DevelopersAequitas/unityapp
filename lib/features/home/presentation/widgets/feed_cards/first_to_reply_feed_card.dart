import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:unity_app/core/router/app_router.dart';
import 'package:unity_app/core/utils/media_url_utils.dart';
import 'package:unity_app/features/asks/domain/entities/ask_flow_entity.dart';
import 'package:unity_app/features/asks/domain/entities/ask_match_peer_entity.dart';
import 'package:unity_app/features/asks/domain/entities/ask_submission_entity.dart';
import 'package:unity_app/features/asks/domain/entities/ask_type_entity.dart';
import 'package:unity_app/features/home/domain/entities/timeline_item_entity.dart';
import 'package:unity_app/features/home/presentation/widgets/feed_cards/theme/timeline_card_theme.dart';
import 'package:unity_app/features/peers/domain/entities/peer_entity.dart';

/// Wave 2 - Widget 05: Be the First to Reply (`L3 Help Card`)
/// Focuses on unanswered asks older than 48 hours with a crimson pulsing indicator,
/// urgent ask tag, requester profile summary, and 3 quick-action chips.
class FirstToReplyFeedCard extends StatefulWidget {
  final TimelineItemEntity? askItem;
  final String? askId;
  final String? askerId;
  final String? askerName;
  final String? askerPhotoUrl;
  final String? companyName;
  final String? city;
  final String? category;
  final String? askTitle;
  final String? askSnippet;
  final String? hoursUnanswered;
  final VoidCallback? onHelpTap;
  final VoidCallback? onDismiss;

  const FirstToReplyFeedCard({
    super.key,
    this.askItem,
    this.askId,
    this.askerId,
    this.askerName,
    this.askerPhotoUrl,
    this.companyName,
    this.city,
    this.category,
    this.askTitle,
    this.askSnippet,
    this.hoursUnanswered = '48h',
    this.onHelpTap,
    this.onDismiss,
  });

  @override
  State<FirstToReplyFeedCard> createState() => _FirstToReplyFeedCardState();
}

class _FirstToReplyFeedCardState extends State<FirstToReplyFeedCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulseController;
  late final Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat(reverse: true);
    _pulseAnimation = Tween<double>(begin: 0.5, end: 1.0).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  String get _resolvedAskId {
    if (widget.askId != null && widget.askId!.isNotEmpty) return widget.askId!;
    if (widget.askItem != null) {
      final ask = widget.askItem!.askData ?? {};
      return (ask['id'] ?? widget.askItem!.id).toString();
    }
    return '';
  }

  String get _resolvedAskerId {
    if (widget.askerId != null && widget.askerId!.isNotEmpty)
      return widget.askerId!;
    if (widget.askItem != null) {
      final ask = widget.askItem!.askData ?? {};
      final creator = ask['creator'] is Map ? ask['creator'] as Map : {};
      final cId = (creator['id'] ?? creator['user_id'])?.toString();
      if (cId != null && cId.isNotEmpty) return cId;
      if (widget.askItem!.author != null &&
          widget.askItem!.author!.id.isNotEmpty) {
        return widget.askItem!.author!.id;
      }
    }
    return '';
  }

  String get _resolvedAskerName {
    if (widget.askerName != null && widget.askerName!.isNotEmpty)
      return widget.askerName!;
    if (widget.askItem != null) {
      final ask = widget.askItem!.askData ?? {};
      final creator = ask['creator'] is Map ? ask['creator'] as Map : {};
      final cName = (creator['name'] ?? creator['full_name'])?.toString();
      if (cName != null && cName.isNotEmpty) return cName;
      if (widget.askItem!.author != null &&
          widget.askItem!.author!.displayName.isNotEmpty) {
        return widget.askItem!.author!.displayName;
      }
    }
    return 'Fellow Peer';
  }

  String? get _resolvedPhotoUrl {
    final photo =
        widget.askerPhotoUrl ??
        (widget.askItem?.askData != null &&
                widget.askItem!.askData!['creator'] is Map
            ? widget.askItem!.askData!['creator']['photo_url']?.toString()
            : null) ??
        widget.askItem?.author?.profilePhotoUrl;
    if (photo != null && photo.isNotEmpty) {
      return MediaUrlUtils.resolve(photo);
    }
    return null;
  }

  String get _resolvedCompanyCity {
    final comp =
        widget.companyName ??
        (widget.askItem?.author?.companyName) ??
        'Peers Community';
    final cCity = widget.city ?? (widget.askItem?.author?.city) ?? '';
    if (cCity.isNotEmpty) {
      return '$comp · $cCity';
    }
    return comp;
  }

  String get _resolvedCategory {
    if (widget.category != null && widget.category!.isNotEmpty)
      return widget.category!;
    if (widget.askItem != null) {
      final ask = widget.askItem!.askData ?? {};
      final cat = (ask['category'] ?? ask['domain'] ?? ask['industry'])
          ?.toString();
      if (cat != null && cat.isNotEmpty) return cat;
    }
    return 'Urgent Business Ask';
  }

  String get _resolvedTitle {
    if (widget.askTitle != null && widget.askTitle!.isNotEmpty)
      return widget.askTitle!;
    if (widget.askItem != null) {
      final ask = widget.askItem!.askData ?? {};
      final t = (ask['title'] ?? widget.askItem!.contentText).toString().trim();
      if (t.isNotEmpty) return t;
    }
    return '';
  }

  String get _resolvedSnippet {
    if (widget.askSnippet != null && widget.askSnippet!.isNotEmpty)
      return widget.askSnippet!;
    if (widget.askItem != null) {
      final ask = widget.askItem!.askData ?? {};
      final desc = (ask['description'] ?? ask['brief'] ?? ask['summary'] ?? '')
          .toString()
          .trim();
      if (desc.isNotEmpty) return desc;
      if (widget.askItem!.contentText.isNotEmpty)
        return widget.askItem!.contentText;
    }
    return '';
  }

  void _openCollaborationResponse(
    BuildContext context, {
    required String stance,
  }) {
    final askData = widget.askItem?.askData ?? const <String, dynamic>{};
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
    final peerId = _resolvedAskerId;
    final peerName = _resolvedAskerName;
    final company = widget.companyName ?? widget.askItem?.author?.companyName;
    final city = widget.city ?? widget.askItem?.author?.city;
    final peer = AskMatchPeerEntity(
      id: peerId,
      name: peerName,
      businessType: company ?? '',
      location: city ?? '',
      typeLabel: type.name,
      isTypeMatched: true,
      capitalLabel: '',
      isCapitalMatched: true,
      stageLabel: '',
      isStageMatched: true,
      peer: PeerEntity(
        id: peerId,
        displayName: peerName,
        companyName: company,
        city: city,
        profilePhotoUrl:
            widget.askerPhotoUrl ?? widget.askItem?.author?.profilePhotoUrl,
      ),
    );
    final submission = AskSubmissionEntity(
      flow: flow,
      type: type,
      goal: _resolvedTitle,
    );

    Navigator.of(context).pushNamed(
      AppRoutes.askExpressInterest,
      arguments: {
        'peer': peer,
        'submission': submission,
        'askId': _resolvedAskId,
        'initialStance': stance,
      },
    );
  }

  void _openAskDetail(BuildContext context) {
    if (widget.onHelpTap != null) {
      widget.onHelpTap!();
      return;
    }
    final id = _resolvedAskId;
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
    if (_resolvedTitle.isEmpty) return const SizedBox.shrink();

    return Container(
      margin: TimelineCardTheme.cardMargin,
      decoration: TimelineCardTheme.standardCardDecoration,
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top Accent Line
          Container(
            height: 3.5,
            width: double.infinity,
            color: TimelineCardTheme.alertRed,
          ),

          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Top Meta: Category
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: TimelineCardTheme.feedMist,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        _resolvedCategory,
                        style: const TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: TimelineCardTheme.textSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                // Asker Identity Row
                GestureDetector(
                  onTap: () {
                    final id = _resolvedAskerId;
                    if (id.isNotEmpty) {
                      Navigator.pushNamed(
                        context,
                        AppRoutes.peerProfile,
                        arguments: id,
                      );
                    }
                  },
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 20,
                        backgroundColor: TimelineCardTheme.feedMist,
                        backgroundImage: _resolvedPhotoUrl != null
                            ? CachedNetworkImageProvider(_resolvedPhotoUrl!)
                            : null,
                        child: _resolvedPhotoUrl == null
                            ? Text(
                                _resolvedAskerName.isNotEmpty
                                    ? _resolvedAskerName[0].toUpperCase()
                                    : 'P',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: TimelineCardTheme.navy,
                                  fontSize: 15,
                                ),
                              )
                            : null,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _resolvedAskerName,
                              style: TimelineCardTheme.titleMedium.copyWith(
                                fontSize: 15,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              _resolvedCompanyCity,
                              style: TimelineCardTheme.captionStyle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                // Ask Title
                InkWell(
                  onTap: () => _openAskDetail(context),
                  child: Text(
                    _resolvedTitle,
                    style: TimelineCardTheme.titleLarge.copyWith(
                      fontSize: 16,
                      height: 1.3,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(height: 8),

                // Ask Snippet / Description
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: TimelineCardTheme.feedMist.withOpacity(0.4),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: TimelineCardTheme.feedMist),
                  ),
                  child: Text(
                    _resolvedSnippet,
                    style: TimelineCardTheme.bodyRegular.copyWith(
                      color: TimelineCardTheme.textPrimary.withOpacity(0.85),
                      fontSize: 13,
                      height: 1.4,
                    ),
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(height: 10),

                // Encouragement Microcopy
                Row(
                  children: [
                    const Icon(
                      Icons.bolt_rounded,
                      size: 16,
                      color: TimelineCardTheme.actionBlue,
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        'No responses yet — your 1 reply can solve this peer\'s need.',
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 12,
                          color: TimelineCardTheme.textSecondary.withOpacity(
                            0.9,
                          ),
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // 1 Primary Action Button: "I Can Help"
                SizedBox(
                  width: double.infinity,
                  height: TimelineCardTheme.buttonHeight,
                  child: ElevatedButton.icon(
                    onPressed: () => _openCollaborationResponse(
                      context,
                      stance: 'can_help_directly',
                    ),
                    icon: const Icon(
                      Icons.handshake_rounded,
                      size: 20,
                      color: Colors.white,
                    ),
                    label: const Text(
                      'I Can Help',
                      style: TimelineCardTheme.buttonText,
                    ),
                    style: TimelineCardTheme.primaryButtonStyle.copyWith(
                      backgroundColor: WidgetStateProperty.all(
                        TimelineCardTheme.actionBlue,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 10),

                // 2 Secondary Quick-action Chips: "I Know Someone" & "Let's Discuss"
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _openCollaborationResponse(
                          context,
                          stance: 'know_someone',
                        ),
                        icon: const Icon(
                          Icons.share_outlined,
                          size: 16,
                          color: TimelineCardTheme.navy,
                        ),
                        label: const Text(
                          'I Know Someone',
                          style: TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: TimelineCardTheme.navy,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 10,
                          ),
                          side: const BorderSide(
                            color: TimelineCardTheme.feedMist,
                            width: 1.5,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _openCollaborationResponse(
                          context,
                          stance: 'introduce_peer',
                        ),
                        icon: const Icon(
                          Icons.chat_bubble_outline_rounded,
                          size: 16,
                          color: TimelineCardTheme.navy,
                        ),
                        label: const Text(
                          'I Can Introduce a Peer',
                          style: TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 10.5,
                            fontWeight: FontWeight.w600,
                            color: TimelineCardTheme.navy,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 10,
                          ),
                          side: const BorderSide(
                            color: TimelineCardTheme.feedMist,
                            width: 1.5,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
