import 'package:flutter/material.dart';
import 'package:unity_app/core/router/app_router.dart';
import 'package:unity_app/core/theme/app_color.dart';
import 'package:unity_app/core/utils/media_url_utils.dart';
import 'package:unity_app/features/home/domain/entities/timeline_author_entity.dart';
import 'package:unity_app/features/home/domain/entities/timeline_item_entity.dart';
import 'package:unity_app/features/home/presentation/widgets/timeline_author_row.dart';

/// A collaboration request presented as a member authored timeline post.
class YouCanHelpFeedCard extends StatelessWidget {
  final TimelineItemEntity? askItem;
  final TimelineAuthorEntity? author;
  final String createdAt;
  final String? askId;
  final String? askerId;
  final String? askerName;
  final String? askerPhotoUrl;
  final String? askerCompanyName;
  final String? location;
  final String? category;
  final String? askTitle;
  final String? askSnippet;
  final String? timeAgo;
  final VoidCallback? onHelpTap;

  const YouCanHelpFeedCard({
    super.key,
    this.askItem,
    this.author,
    this.createdAt = '',
    this.askId,
    this.askerId,
    this.askerName,
    this.askerPhotoUrl,
    this.askerCompanyName,
    this.location,
    this.category,
    this.askTitle,
    this.askSnippet,
    this.timeAgo,
    this.onHelpTap,
  });

  String get _resolvedAskId {
    if (askId != null && askId!.isNotEmpty) return askId!;
    final ask = askItem?.askData ?? const <String, dynamic>{};
    return (ask['id'] ?? askItem?.id ?? '').toString();
  }

  String get _resolvedAskerName {
    if (askerName != null && askerName!.trim().isNotEmpty) {
      return askerName!.trim();
    }
    if (author?.displayName.trim().isNotEmpty == true) {
      return author!.displayName.trim();
    }
    final ask = askItem?.askData ?? const <String, dynamic>{};
    final creator = ask['creator'] is Map ? ask['creator'] as Map : const {};
    final name = (creator['name'] ?? creator['full_name'])?.toString();
    if (name != null && name.trim().isNotEmpty) return name.trim();
    final authorName = askItem?.author?.displayName.trim();
    return authorName?.isNotEmpty == true ? authorName! : 'Fellow Peer';
  }

  TimelineAuthorEntity get _resolvedAuthor =>
      author ??
      askItem?.author ??
      TimelineAuthorEntity(
        id: askerId ?? '',
        displayName: _resolvedAskerName,
        profilePhotoUrl: _resolvedPhotoUrl,
        companyName: askerCompanyName,
        city: _resolvedLocation,
      );

  String? get _resolvedPhotoUrl {
    final ask = askItem?.askData ?? const <String, dynamic>{};
    final creator = ask['creator'] is Map ? ask['creator'] as Map : const {};
    final url = askerPhotoUrl ??
        author?.profilePhotoUrl ??
        creator['photo_url']?.toString() ??
        askItem?.author?.profilePhotoUrl;
    if (url == null || url.trim().isEmpty) return null;
    return MediaUrlUtils.resolve(url);
  }

  String? get _resolvedLocation {
    if (location?.trim().isNotEmpty == true) return location!.trim();
    if (author?.city?.trim().isNotEmpty == true) return author!.city!.trim();
    final ask = askItem?.askData ?? const <String, dynamic>{};
    final creator = ask['creator'] is Map ? ask['creator'] as Map : const {};
    final value = (creator['city'] ?? creator['location'] ?? ask['city'])
        ?.toString()
        .trim();
    if (value?.isNotEmpty == true) return value;
    final authorCity = askItem?.author?.city?.trim();
    return authorCity?.isNotEmpty == true ? authorCity : null;
  }

  String? get _resolvedCategory {
    if (category?.trim().isNotEmpty == true) return category!.trim();
    final ask = askItem?.askData ?? const <String, dynamic>{};
    final value = (ask['category'] ?? ask['industry'] ?? ask['type_name'])
        ?.toString()
        .trim();
    return value?.isNotEmpty == true ? value : null;
  }

  String get _resolvedTitle {
    if (askTitle?.trim().isNotEmpty == true) return askTitle!.trim();
    final ask = askItem?.askData ?? const <String, dynamic>{};
    final title = (ask['title'] ?? askItem?.contentText ?? '').toString().trim();
    return title.isNotEmpty ? title : 'Collaboration request from a peer';
  }

  String get _resolvedSnippet {
    if (askSnippet?.trim().isNotEmpty == true) return askSnippet!.trim();
    final ask = askItem?.askData ?? const <String, dynamic>{};
    final text = (ask['description'] ?? ask['brief'] ?? ask['summary'] ?? '')
        .toString()
        .trim();
    if (text.isNotEmpty) return text;
    final content = askItem?.contentText.trim();
    if (content?.isNotEmpty == true && content != _resolvedTitle) return content!;
    return 'Looking for help from a fellow peer.';
  }

  String get _resolvedCreatedAt =>
      createdAt.trim().isNotEmpty ? createdAt.trim() : (timeAgo ?? '');

  void _openAuthorProfile(BuildContext context) {
    final peerId = _resolvedAuthor.id.trim();
    if (peerId.isEmpty) return;
    Navigator.of(context).pushNamed(AppRoutes.peerProfile, arguments: peerId);
  }

  void _handleTap(BuildContext context) {
    if (onHelpTap != null) {
      onHelpTap!();
      return;
    }
    final targetId = _resolvedAskId;
    Navigator.of(context).pushNamed(
      AppRoutes.asksCollaboration,
      arguments: {
        'initialTab': 1,
        if (targetId.isNotEmpty) 'highlightAskId': targetId,
        if (targetId.isNotEmpty) 'askId': targetId,
        'openSpecificAsk': true,
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_resolvedAskId.isEmpty &&
        askItem == null &&
        (askTitle == null || askTitle!.trim().isEmpty)) {
      return const SizedBox.shrink();
    }

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryTextColor = isDark
        ? AppColor.darkTextPrimary
        : AppColor.lightTextPrimary;
    final secondaryTextColor = isDark
        ? AppColor.darkTextSecondary
        : AppColor.lightTextSecondary;
    final tags = [
      if (_resolvedCategory != null) _resolvedCategory!,
      if (_resolvedLocation != null) _resolvedLocation!,
    ];

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      decoration: BoxDecoration(
        color: isDark ? AppColor.darkSurface : Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isDark ? AppColor.darkBorder : const Color(0xFFE2E8F0),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TimelineAuthorRow(
            author: _resolvedAuthor,
            createdAt: _resolvedCreatedAt,
            onAuthorTap: () => _openAuthorProfile(context),
          ),
          const SizedBox(height: 10),
          Divider(
            height: 1,
            color: isDark ? AppColor.darkBorder : const Color(0xFFE2E8F0),
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: const Color(0xFFEAF2FF),
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Text(
              'COLLABORATION ASK',
              style: TextStyle(
                color: Color(0xFF1457B8),
                fontSize: 9.5,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.45,
              ),
            ),
          ),
          const SizedBox(height: 7),
          Text(
            _resolvedTitle,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: primaryTextColor,
              fontSize: 16,
              fontWeight: FontWeight.w800,
              height: 1.2,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            _resolvedSnippet,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: secondaryTextColor,
              fontSize: 12,
              height: 1.35,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: tags.map(_buildTag).toList(),
                ),
              ),
              const SizedBox(width: 8),
              SizedBox(
                height: 38,
                child: ElevatedButton(
                  onPressed: () => _handleTap(context),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF1268E8),
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(9),
                    ),
                  ),
                  child: const Text(
                    'I can help',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTag(String label) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
    decoration: BoxDecoration(
      color: const Color(0xFFE8EDF4),
      borderRadius: BorderRadius.circular(6),
    ),
    child: Text(
      label,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: const TextStyle(
        color: Color(0xFF38465A),
        fontSize: 10.5,
        fontWeight: FontWeight.w600,
      ),
    ),
  );
}
