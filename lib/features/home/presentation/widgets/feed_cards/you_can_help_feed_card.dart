import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:unity_app/core/router/app_router.dart';
import 'package:unity_app/core/theme/app_color.dart';
import 'package:unity_app/core/theme/app_typography.dart';
import 'package:unity_app/core/utils/media_url_utils.dart';
import 'package:unity_app/features/home/domain/entities/timeline_item_entity.dart';

/// Style 1: Community Spotlight Post format for Collaboration Ask ("You Can Help Someone").
/// Uses the app's brand red-blue gradient for the primary action button.
class YouCanHelpFeedCard extends StatelessWidget {
  final TimelineItemEntity? askItem;
  final String? askId;
  final String? askerName;
  final String? askerPhotoUrl;
  final String? circleName;
  final String? askTitle;
  final String? askSnippet;
  final String? timeAgo;
  final VoidCallback? onHelpTap;
  final VoidCallback? onDismiss;

  const YouCanHelpFeedCard({
    super.key,
    this.askItem,
    this.askId,
    this.askerName,
    this.askerPhotoUrl,
    this.circleName,
    this.askTitle,
    this.askSnippet,
    this.timeAgo,
    this.onHelpTap,
    this.onDismiss,
  });

  String get _resolvedAskId {
    if (askId != null && askId!.isNotEmpty) return askId!;
    if (askItem != null) {
      final ask = askItem!.askData ?? {};
      return (ask['id'] ?? askItem!.id).toString();
    }
    return '';
  }

  String get _resolvedAskerName {
    if (askerName != null && askerName!.isNotEmpty) return askerName!;
    if (askItem != null) {
      final ask = askItem!.askData ?? {};
      final creator = ask['creator'] is Map ? ask['creator'] as Map : {};
      final cName = (creator['name'] ?? creator['full_name'])?.toString();
      if (cName != null && cName.isNotEmpty) return cName;
      if (askItem!.author != null && askItem!.author!.displayName.isNotEmpty) {
        return askItem!.author!.displayName;
      }
    }
    return 'Fellow Peer';
  }

  String? get _resolvedPhotoUrl {
    final photo =
        askerPhotoUrl ??
        (askItem?.askData != null && askItem!.askData!['creator'] is Map
            ? askItem!.askData!['creator']['photo_url']?.toString()
            : null) ??
        askItem?.author?.profilePhotoUrl;
    if (photo != null && photo.isNotEmpty) {
      return MediaUrlUtils.resolve(photo);
    }
    return null;
  }

  String get _resolvedCircle {
    if (circleName != null && circleName!.isNotEmpty) return circleName!;
    if (askItem != null) {
      final ask = askItem!.askData ?? {};
      final creator = ask['creator'] is Map ? ask['creator'] as Map : {};
      final city = (creator['city'] ?? creator['location'])?.toString();
      if (city != null && city.isNotEmpty) return city;
      if (askItem!.author?.companyName != null &&
          askItem!.author!.companyName!.isNotEmpty) {
        return askItem!.author!.companyName!;
      }
    }
    return 'Peers Community';
  }

  String get _resolvedTitle {
    if (askTitle != null && askTitle!.isNotEmpty) return askTitle!;
    if (askItem != null) {
      final ask = askItem!.askData ?? {};
      final t = (ask['title'] ?? askItem!.contentText).toString().trim();
      if (t.isNotEmpty) return t;
    }
    return 'Collaboration Request from Peer';
  }

  String get _resolvedSnippet {
    if (askSnippet != null && askSnippet!.isNotEmpty) return askSnippet!;
    if (askItem != null) {
      final ask = askItem!.askData ?? {};
      final desc = (ask['description'] ?? ask['brief'] ?? ask['summary'] ?? '')
          .toString()
          .trim();
      if (desc.isNotEmpty) return desc;
      if (askItem!.contentText.isNotEmpty &&
          askItem!.contentText != _resolvedTitle) {
        return askItem!.contentText;
      }
    }
    return 'Looking for collaboration and domain expertise from a trusted peer.';
  }

  String? get label => null;

  void _handleTap(BuildContext context, {String? helpOption}) {
    if (onHelpTap != null) {
      onHelpTap!();
    } else {
      final targetId = _resolvedAskId;
      Navigator.of(context).pushNamed(
        AppRoutes.asksCollaboration,
        arguments: {
          'initialTab': 1,
          if (targetId.isNotEmpty) 'highlightAskId': targetId,
          if (targetId.isNotEmpty) 'askId': targetId,
          'openSpecificAsk': true,
          if (helpOption != null) 'selectedHelpOption': helpOption,
        },
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_resolvedAskId.isEmpty &&
        askItem == null &&
        (askTitle == null || askTitle!.isEmpty)) {
      return const SizedBox.shrink();
    }

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryTextColor = isDark
        ? AppColor.darkTextPrimary
        : AppColor.lightTextPrimary;
    final secondaryTextColor = isDark
        ? AppColor.darkTextSecondary
        : AppColor.lightTextSecondary;
    final name = _resolvedAskerName;
    final photoUrl = _resolvedPhotoUrl;
    final circle = _resolvedCircle;
    final title = _resolvedTitle;
    final snippet = _resolvedSnippet;

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      decoration: BoxDecoration(
        color: isDark ? AppColor.darkSurface : Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isDark ? AppColor.darkBorder : AppColor.lightBorder,
          width: 0.9,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.25 : 0.035),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Top Eye-Catching Red-Blue Brand Gradient Accent Strip ──
            Container(
              height: 3,
              width: double.infinity,
              decoration: const BoxDecoration(gradient: AppColor.brandGradient),
            ),
            Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ── Post Card Header (Community Spotlight) ──
                  Row(
                    children: [
                      Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: const Color(
                            0xFFE11D48,
                          ).withValues(alpha: 0.12),
                        ),
                        child: const Icon(
                          Icons.handshake_outlined,
                          color: Color(0xFFE11D48),
                          size: 18,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Peer Collaboration Ask',
                              style: AppTypography.titleSmall.copyWith(
                                fontWeight: FontWeight.w700,
                                fontSize: 13,
                                color: primaryTextColor,
                              ),
                            ),
                            Text(
                              'Community Support',
                              style: TextStyle(
                                fontSize: 10.5,
                                color: secondaryTextColor,
                                fontWeight: FontWeight.w400,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (onDismiss != null)
                        GestureDetector(
                          onTap: onDismiss,
                          behavior: HitTestBehavior.opaque,
                          child: Padding(
                            padding: const EdgeInsets.all(4.0),
                            child: Icon(
                              Icons.close_rounded,
                              size: 16,
                              color: secondaryTextColor,
                            ),
                          ),
                        ),
                    ],
                  ),

                  const SizedBox(height: 10),

                  // ── Post Body Text ──
                  Text(
                    'Can you help $name with this?',
                    style: TextStyle(
                      fontSize: 12.5,
                      color: isDark
                          ? AppColor.darkTextPrimary
                          : AppColor.lightTextPrimary,
                      height: 1.35,
                    ),
                  ),

                  const SizedBox(height: 12),

                  // ── Inner Embedded Box (Ask Details) ──
                  Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: () => _handleTap(context, helpOption: label),
                      borderRadius: BorderRadius.circular(10),
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: isDark
                              ? AppColor.darkSurfaceSubtle
                              : const Color(0xFFF8FAFC),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: isDark
                                ? AppColor.darkBorder
                                : AppColor.lightBorder,
                            width: 0.8,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                // Asker Avatar
                                Container(
                                  width: 38,
                                  height: 38,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: AppColor.secondaryBlue.withValues(
                                      alpha: 0.12,
                                    ),
                                  ),
                                  child: ClipOval(
                                    child: photoUrl != null
                                        ? CachedNetworkImage(
                                            imageUrl: photoUrl,
                                            fit: BoxFit.cover,
                                            errorWidget: (_, _, _) =>
                                                _buildInitials(name),
                                          )
                                        : _buildInitials(name),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        name,
                                        style: const TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      Text(
                                        circle,
                                        style: TextStyle(
                                          fontSize: 10.5,
                                          color: secondaryTextColor,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 2.5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColor.secondaryBlue.withValues(
                                      alpha: 0.1,
                                    ),
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  child: const Text(
                                    'Seeking Collaboration',
                                    style: TextStyle(
                                      fontSize: 9.5,
                                      color: AppColor.secondaryBlue,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ],
                            ),

                            const SizedBox(height: 10),

                            // Ask Title
                            Text(
                              title,
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                                color: primaryTextColor,
                                height: 1.3,
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),

                            const SizedBox(height: 4),

                            // Ask Snippet
                            Text(
                              snippet,
                              style: TextStyle(
                                fontSize: 11.5,
                                color: secondaryTextColor,
                                height: 1.35,
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 12),

                  // ── Action Button with Brand Red-Blue Gradient ──
                  Container(
                    width: double.infinity,
                    height: 38,
                    decoration: BoxDecoration(
                      gradient: AppColor.brandGradient,
                      borderRadius: BorderRadius.circular(8),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF1D4ED8).withValues(alpha: 0.25),
                          blurRadius: 6,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        onTap: () => _handleTap(context),
                        borderRadius: BorderRadius.circular(8),
                        child: const Center(
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.handshake_outlined, color: Colors.white, size: 16),
                              SizedBox(width: 6),
                              Text(
                                'I can help',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHelpOptionChip(
    BuildContext context, {
    required String label,
    required IconData icon,
    bool isPrimary = false,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => _handleTap(context, helpOption: label),
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            gradient: isPrimary ? AppColor.brandGradient : null,
            color: isPrimary
                ? null
                : (isDark
                      ? AppColor.darkSurfaceSubtle
                      : const Color(0xFFF1F5F9)),
            borderRadius: BorderRadius.circular(20),
            border: isPrimary
                ? null
                : Border.all(
                    color: isDark ? AppColor.darkBorder : AppColor.lightBorder,
                    width: 0.9,
                  ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 14,
                color: isPrimary ? Colors.white : AppColor.secondaryBlue,
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: isPrimary
                      ? Colors.white
                      : (isDark
                            ? AppColor.darkTextPrimary
                            : AppColor.lightTextPrimary),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInitials(String name) {
    final clean = name.trim();
    final letter = clean.isNotEmpty ? clean[0].toUpperCase() : 'P';
    return Center(
      child: Text(
        letter,
        style: const TextStyle(
          color: AppColor.secondaryBlue,
          fontWeight: FontWeight.w700,
          fontSize: 14,
        ),
      ),
    );
  }
}
