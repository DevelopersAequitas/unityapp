import 'package:flutter/material.dart';
import 'package:flutter/gestures.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/features/profile/presentation/screens/member_profile_screen.dart';
import 'package:unity/services/members_cache_service.dart';

class TextSegment {
  final String text;
  final bool isUrl;
  final bool isP2PName;
  final String? originalName;

  TextSegment({
    required this.text,
    this.isUrl = false,
    this.isP2PName = false,
    this.originalName,
  });
}

class PostCardContent extends StatelessWidget {
  final String content;
  final ValueNotifier<bool> _isExpanded = ValueNotifier<bool>(false);

  PostCardContent({super.key, required this.content});


  @override
  Widget build(BuildContext context) {
    if (content.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: ValueListenableBuilder<bool>(
        valueListenable: _isExpanded,
        builder: (context, expanded, child) {
          return _buildExpandableClickableText(context, content, expanded);
        },
      ),
    );
  }

  void _navigateToMemberProfile(BuildContext context, String peerName) async {
    final cached = MembersCacheService.instance.cachedMembers;
    final normalizedSearch = peerName.toLowerCase().trim();
    
    Map<String, dynamic>? matchedMember;
    for (final member in cached) {
      final name = member['display_name']?.toString().toLowerCase().trim() ?? '';
      if (name == normalizedSearch) {
        matchedMember = member;
        break;
      }
    }
    
    if (matchedMember == null) {
      try {
        final members = await MembersCacheService.instance.getMembers();
        for (final member in members) {
          final name = member['display_name']?.toString().toLowerCase().trim() ?? '';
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
    final p2pRegex = RegExp(r'connected with ([^,]+?),\s*exchanged', caseSensitive: false);
    final dealRegex = RegExp(
      r'made a deal with ([^,\n]+?)(?:\s+of\b|\s+for\b|\s+worth\b|\s+in\b|$)',
      caseSensitive: false,
    );
    final urlRegex = RegExp(
      r'(https?://[^\s]+|www\.[^\s]+|[a-zA-Z0-9-]+\.[a-zA-Z]{2,}[^\s]*)',
      caseSensitive: false,
    );

    int currentIndex = 0;

    while (currentIndex < text.length) {
      final remainingText = text.substring(currentIndex);

      final p2pMatch = p2pRegex.firstMatch(remainingText);
      final dealMatch = dealRegex.firstMatch(remainingText);
      final urlMatch = urlRegex.firstMatch(remainingText);

      if (p2pMatch == null && dealMatch == null && urlMatch == null) {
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

      if (type == 'p2p' && earliestMatch != null) {
        if (earliestMatch.start > 0) {
          segments.add(TextSegment(text: remainingText.substring(0, earliestMatch.start)));
        }

        final fullMatchStr = earliestMatch.group(0)!;
        final peerName = earliestMatch.group(1)!;

        final prefix = "connected with ";
        final prefixIndex = fullMatchStr.toLowerCase().indexOf(prefix.toLowerCase());
        final nameIndex = prefixIndex + prefix.length;
        final suffixIndex = nameIndex + peerName.length;

        segments.add(TextSegment(text: fullMatchStr.substring(0, nameIndex)));
        segments.add(TextSegment(
          text: peerName.toUpperCase(),
          isP2PName: true,
          originalName: peerName,
        ));
        segments.add(TextSegment(text: fullMatchStr.substring(suffixIndex)));

        currentIndex += earliestMatch.end;
      } else if (type == 'deal' && earliestMatch != null) {
        if (earliestMatch.start > 0) {
          segments.add(TextSegment(text: remainingText.substring(0, earliestMatch.start)));
        }

        final fullMatchStr = earliestMatch.group(0)!;
        final peerName = earliestMatch.group(1)!;

        final prefix = "made a deal with ";
        final prefixIndex = fullMatchStr.toLowerCase().indexOf(prefix.toLowerCase());
        final nameIndex = prefixIndex + prefix.length;
        final suffixIndex = nameIndex + peerName.length;

        segments.add(TextSegment(text: fullMatchStr.substring(0, nameIndex)));
        segments.add(TextSegment(
          text: peerName.toUpperCase(),
          isP2PName: true,
          originalName: peerName,
        ));
        segments.add(TextSegment(text: fullMatchStr.substring(suffixIndex)));

        currentIndex += earliestMatch.end;
      } else if (type == 'url' && earliestMatch != null) {
        if (earliestMatch.start > 0) {
          segments.add(TextSegment(text: remainingText.substring(0, earliestMatch.start)));
        }

        final url = earliestMatch.group(0)!;
        segments.add(TextSegment(text: url, isUrl: true));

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
              ..onTap = () => _navigateToMemberProfile(context, segment.originalName ?? ''),
          ),
        );
      } else if (segment.isUrl) {
        spans.add(
          TextSpan(
            text: segment.text,
            style: AppTypography.bodyMedium.copyWith(
              color: Colors.blue,
              decoration: TextDecoration.underline,
            ),
            recognizer: TapGestureRecognizer()..onTap = () => _openLink(segment.text),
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
