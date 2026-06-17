import 'package:flutter/material.dart';
import 'package:flutter/gestures.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:iconsax/iconsax.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/features/profile/presentation/screens/member_profile_screen.dart';
import 'package:unity/services/members_cache_service.dart';
import 'package:unity/utils/link_metadata_retriever.dart';
import 'package:unity/models/post_model.dart';

class TextSegment {
  final String text;
  final bool isUrl;
  final bool isP2PName;
  final bool isMention;
  final String? originalName;

  TextSegment({
    required this.text,
    this.isUrl = false,
    this.isP2PName = false,
    this.isMention = false,
    this.originalName,
  });
}

class PostCardContent extends StatelessWidget {
  final String content;
  final bool showLinkPreview;
  final ValueNotifier<bool> _isExpanded = ValueNotifier<bool>(false);

  PostCardContent({
    super.key,
    required this.content,
    this.showLinkPreview = false,
  });

  @override
  Widget build(BuildContext context) {
    if (content.isEmpty) return const SizedBox.shrink();

    final firstUrl = showLinkPreview
        ? LinkMetadataRetriever.extractFirstUrl(content)
        : null;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ValueListenableBuilder<bool>(
            valueListenable: _isExpanded,
            builder: (context, expanded, child) {
              return _buildExpandableClickableText(context, content, expanded);
            },
          ),
          if (firstUrl != null) DynamicLinkPreview(url: firstUrl),
        ],
      ),
    );
  }

  void _navigateToMemberProfile(BuildContext context, String peerName) async {
    final cached = MembersCacheService.instance.cachedMembers;
    final normalizedSearch = peerName.toLowerCase().trim();

    Map<String, dynamic>? matchedMember;
    for (final member in cached) {
      final name =
          member['display_name']?.toString().toLowerCase().trim() ?? '';
      if (name == normalizedSearch) {
        matchedMember = member;
        break;
      }
    }

    if (matchedMember == null) {
      try {
        final members = await MembersCacheService.instance.getMembers();
        for (final member in members) {
          final name =
              member['display_name']?.toString().toLowerCase().trim() ?? '';
          if (name == normalizedSearch) {
            matchedMember = member;
            break;
          }
        }
      } catch (_) {}
    }

    if (matchedMember != null) {
      final memberId = matchedMember['id']?.toString() ?? '';
      if (memberId.isNotEmpty && context.mounted) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => MemberProfileScreen(memberId: memberId),
          ),
        );
      }
    }
  }

  List<TextSegment> _parseText(String text) {
    final List<TextSegment> segments = [];
    final p2pRegex = RegExp(
      r'connected with ([^,]+?),\s*exchanged',
      caseSensitive: false,
    );
    final dealRegex = RegExp(
      r'made a deal with ([^,\n]+?)(?:\s+of\b|\s+for\b|\s+worth\b|\s+in\b|$)',
      caseSensitive: false,
    );
    final urlRegex = RegExp(
      r'(https?://[^\s]+|www\.[^\s]+|[a-zA-Z0-9-]+\.[a-zA-Z]{2,}[^\s]*)',
      caseSensitive: false,
    );

    // Build mention regex using cached member names
    final cached = MembersCacheService.instance.cachedMembers;
    final names = cached
        .map((m) {
          for (final k in [
            'display_name',
            'displayName',
            'name',
            'full_name',
            'fullName',
          ]) {
            final v = m[k]?.toString().trim();
            if (v != null && v.isNotEmpty) return v;
          }
          final fn = (m['first_name'] ?? m['firstName'] ?? '')
              .toString()
              .trim();
          final ln = (m['last_name'] ?? m['lastName'] ?? '').toString().trim();
          return '$fn $ln'.trim();
        })
        .where((name) => name.isNotEmpty)
        .toList();

    names.sort((a, b) => b.length.compareTo(a.length));

    final mentionRegex = names.isNotEmpty
        ? RegExp(
            '@(${names.map((name) => RegExp.escape(name)).join('|')})\\b',
            caseSensitive: false,
          )
        : RegExp(r'@([a-zA-Z0-9_]+(?:\s+[a-zA-Z0-9_]+){0,2})\b');

    int currentIndex = 0;

    while (currentIndex < text.length) {
      final remainingText = text.substring(currentIndex);

      final p2pMatch = p2pRegex.firstMatch(remainingText);
      final dealMatch = dealRegex.firstMatch(remainingText);
      final urlMatch = urlRegex.firstMatch(remainingText);
      final mentionMatch = mentionRegex.firstMatch(remainingText);

      if (p2pMatch == null &&
          dealMatch == null &&
          urlMatch == null &&
          mentionMatch == null) {
        segments.add(TextSegment(text: remainingText));
        break;
      }

      // Determine which match is earliest in the remaining string
      Match? earliestMatch;
      String type = '';

      if (p2pMatch != null) {
        earliestMatch = p2pMatch;
        type = 'p2p';
      }

      if (dealMatch != null) {
        if (earliestMatch == null || dealMatch.start < earliestMatch.start) {
          earliestMatch = dealMatch;
          type = 'deal';
        }
      }

      if (urlMatch != null) {
        if (earliestMatch == null || urlMatch.start < earliestMatch.start) {
          earliestMatch = urlMatch;
          type = 'url';
        }
      }

      if (mentionMatch != null) {
        if (earliestMatch == null || mentionMatch.start < earliestMatch.start) {
          earliestMatch = mentionMatch;
          type = 'mention';
        }
      }

      if (type == 'p2p' && earliestMatch != null) {
        if (earliestMatch.start > 0) {
          segments.add(
            TextSegment(text: remainingText.substring(0, earliestMatch.start)),
          );
        }

        final fullMatchStr = earliestMatch.group(0)!;
        final peerName = earliestMatch.group(1)!;

        final prefix = "connected with ";
        final prefixIndex = fullMatchStr.toLowerCase().indexOf(
          prefix.toLowerCase(),
        );
        final nameIndex = prefixIndex + prefix.length;
        final suffixIndex = nameIndex + peerName.length;

        segments.add(TextSegment(text: fullMatchStr.substring(0, nameIndex)));
        segments.add(
          TextSegment(
            text: peerName.toUpperCase(),
            isP2PName: true,
            originalName: peerName,
          ),
        );
        segments.add(TextSegment(text: fullMatchStr.substring(suffixIndex)));

        currentIndex += earliestMatch.end;
      } else if (type == 'deal' && earliestMatch != null) {
        if (earliestMatch.start > 0) {
          segments.add(
            TextSegment(text: remainingText.substring(0, earliestMatch.start)),
          );
        }

        final fullMatchStr = earliestMatch.group(0)!;
        final peerName = earliestMatch.group(1)!;

        final prefix = "made a deal with ";
        final prefixIndex = fullMatchStr.toLowerCase().indexOf(
          prefix.toLowerCase(),
        );
        final nameIndex = prefixIndex + prefix.length;
        final suffixIndex = nameIndex + peerName.length;

        segments.add(TextSegment(text: fullMatchStr.substring(0, nameIndex)));
        segments.add(
          TextSegment(
            text: peerName.toUpperCase(),
            isP2PName: true,
            originalName: peerName,
          ),
        );
        segments.add(TextSegment(text: fullMatchStr.substring(suffixIndex)));

        currentIndex += earliestMatch.end;
      } else if (type == 'url' && earliestMatch != null) {
        if (earliestMatch.start > 0) {
          segments.add(
            TextSegment(text: remainingText.substring(0, earliestMatch.start)),
          );
        }

        final url = earliestMatch.group(0)!;
        segments.add(TextSegment(text: url, isUrl: true));

        currentIndex += earliestMatch.end;
      } else if (type == 'mention' && earliestMatch != null) {
        if (earliestMatch.start > 0) {
          segments.add(
            TextSegment(text: remainingText.substring(0, earliestMatch.start)),
          );
        }

        final peerName = earliestMatch.group(1)!;
        segments.add(
          TextSegment(text: peerName, isMention: true, originalName: peerName),
        );

        currentIndex += earliestMatch.end;
      }
    }

    return segments;
  }

  Widget _buildExpandableClickableText(
    BuildContext context,
    String text,
    bool expanded,
  ) {
    const collapsedMaxLines = 3;

    final segments = _parseText(text);
    final spans = <TextSpan>[];

    for (final segment in segments) {
      if (segment.isP2PName) {
        spans.add(
          TextSpan(
            text: segment.text,
            style: AppTypography.bodyMedium.copyWith(
              color: AppColor.primary,
              fontWeight: FontWeight.bold,
            ),
            recognizer: TapGestureRecognizer()
              ..onTap = () =>
                  _navigateToMemberProfile(context, segment.originalName ?? ''),
          ),
        );
      } else if (segment.isUrl) {
        // Shorten raw URL for a cleaner, professional display
        String displayUrl = segment.text;
        try {
          final uri = Uri.parse(
            displayUrl.startsWith('http') ? displayUrl : 'https://$displayUrl',
          );
          displayUrl = uri.host;
          if (uri.path.length > 1 && uri.path != '/') {
            String path = uri.path;
            if (path.length > 15) {
              path = '${path.substring(0, 12)}...';
            }
            displayUrl = '$displayUrl$path';
          }
        } catch (_) {}

        spans.add(
          TextSpan(
            text: displayUrl,
            style: AppTypography.bodyMedium.copyWith(
              color: Colors.blue,
              decoration: TextDecoration.underline,
            ),
            recognizer: TapGestureRecognizer()
              ..onTap = () => _openLink(segment.text),
          ),
        );
      } else if (segment.isMention) {
        spans.add(
          TextSpan(
            text: segment.text,
            style: AppTypography.bodyMedium.copyWith(
              color: AppColor.primary,
              fontWeight: FontWeight.bold,
            ),
            recognizer: TapGestureRecognizer()
              ..onTap = () =>
                  _navigateToMemberProfile(context, segment.originalName ?? ''),
          ),
        );
      } else {
        spans.add(
          TextSpan(
            text: segment.text,
            style: AppTypography.bodyMedium.copyWith(
              color: AppColor.headingtext,
            ),
          ),
        );
      }
    }

    final rootSpan = TextSpan(children: spans);

    return LayoutBuilder(
      builder: (context, constraints) {
        final painter = TextPainter(
          text: rootSpan,
          maxLines: collapsedMaxLines,
          textDirection: Directionality.of(context),
        )..layout(maxWidth: constraints.maxWidth);

        final exceeds = painter.didExceedMaxLines;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            RichText(
              text: rootSpan,
              maxLines: expanded ? null : collapsedMaxLines,
              overflow: expanded ? TextOverflow.visible : TextOverflow.ellipsis,
            ),
            if (exceeds) ...[
              const SizedBox(height: 6),
              InkWell(
                onTap: () => _isExpanded.value = !_isExpanded.value,
                child: Text(
                  expanded ? 'Hide' : 'Read more',
                  style: AppTypography.bodyMedium.copyWith(
                    color: Colors.blue,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ],
        );
      },
    );
  }

  Future<void> _openLink(String url) async {
    try {
      String urlString = url.trim();
      if (!urlString.startsWith('http://') &&
          !urlString.startsWith('https://')) {
        urlString = 'https://$urlString';
      }
      final uri = Uri.parse(urlString);
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      }
    } catch (_) {}
  }
}

class DynamicLinkPreview extends StatefulWidget {
  final String url;

  const DynamicLinkPreview({super.key, required this.url});

  @override
  State<DynamicLinkPreview> createState() => _DynamicLinkPreviewState();
}

class _DynamicLinkPreviewState extends State<DynamicLinkPreview> {
  LinkPreview? _linkPreview;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _loadMetadata();
  }

  @override
  void didUpdateWidget(DynamicLinkPreview oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.url != widget.url) {
      _loadMetadata();
    }
  }

  Future<void> _loadMetadata() async {
    if (!mounted) return;
    setState(() {
      _isLoading = true;
      _linkPreview = null;
    });

    try {
      final preview = await LinkMetadataRetriever.getMetadata(widget.url);
      if (mounted) {
        setState(() {
          _linkPreview = preview;
          _isLoading = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Container(
        margin: const EdgeInsets.only(top: 8),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          border: Border.all(color: Colors.grey.shade200),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: Colors.grey.shade100,
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Center(
                child: SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    valueColor: AlwaysStoppedAnimation<Color>(Colors.grey),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 100,
                    height: 12,
                    decoration: BoxDecoration(
                      color: Colors.grey.shade100,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    width: double.infinity,
                    height: 16,
                    decoration: BoxDecoration(
                      color: Colors.grey.shade100,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    if (_linkPreview == null) return const SizedBox.shrink();

    return Container(
      margin: const EdgeInsets.only(top: 8),
      child: InkWell(
        onTap: _openLink,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          decoration: BoxDecoration(
            border: Border.all(color: Colors.grey.shade200),
            borderRadius: BorderRadius.circular(12),
            color: Colors.white,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.02),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                if (_linkPreview!.imageUrl != null)
                  CachedNetworkImage(
                    imageUrl: _linkPreview!.imageUrl!,
                    width: 100,
                    height: 100,
                    fit: BoxFit.cover,
                    errorWidget: (context, url, error) => Container(
                      width: 100,
                      height: 100,
                      color: Colors.grey.shade100,
                      child: const Icon(
                        Iconsax.image,
                        color: Colors.grey,
                        size: 28,
                      ),
                    ),
                    placeholder: (context, url) => Container(
                      width: 100,
                      height: 100,
                      color: Colors.grey.shade50,
                      child: const Center(
                        child: SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 1.5),
                        ),
                      ),
                    ),
                  )
                else
                  Container(
                    width: 100,
                    height: 100,
                    color: AppColor.primary.withValues(alpha: 0.05),
                    child: const Icon(
                      Iconsax.link,
                      color: AppColor.primary,
                      size: 28,
                    ),
                  ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (_linkPreview!.siteName != null)
                          Text(
                            _linkPreview!.siteName!.toUpperCase(),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.captionSmall.copyWith(
                              color: Colors.grey.shade600,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 0.5,
                            ),
                          ),
                        const SizedBox(height: 4),
                        Text(
                          _linkPreview!.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.body.copyWith(
                            fontWeight: FontWeight.w600,
                            color: AppColor.textPrimary,
                          ),
                        ),
                        if (_linkPreview!.description != null) ...[
                          const SizedBox(height: 4),
                          Text(
                            _linkPreview!.description!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.bodySmall.copyWith(
                              color: Colors.grey.shade500,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _openLink() async {
    try {
      final uri = Uri.parse(widget.url);
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      }
    } catch (_) {}
  }
}
