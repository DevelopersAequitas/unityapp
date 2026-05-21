import 'package:flutter/material.dart';
import 'package:flutter/gestures.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';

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

  Widget _buildExpandableClickableText(
    BuildContext context,
    String text,
    bool expanded,
  ) {
    const collapsedMaxLines = 3;

    final urlRegex = RegExp(
      r'(https?://[^\s]+|www\.[^\s]+|[a-zA-Z0-9-]+\.[a-zA-Z]{2,}[^\s]*)',
      caseSensitive: false,
    );

    final matches = urlRegex.allMatches(text);
    final spans = <TextSpan>[];

    if (matches.isEmpty) {
      spans.add(
        TextSpan(
          text: text,
          style: AppTypography.bodyMedium.copyWith(color: AppColor.headingtext),
        ),
      );
    } else {
      int lastEnd = 0;
      for (final match in matches) {
        if (match.start > lastEnd) {
          spans.add(
            TextSpan(
              text: text.substring(lastEnd, match.start),
              style: AppTypography.bodyMedium.copyWith(
                color: AppColor.headingtext,
              ),
            ),
          );
        }

        final url = match.group(0)!;
        spans.add(
          TextSpan(
            text: url,
            style: AppTypography.bodyMedium.copyWith(
              color: Colors.blue,
              decoration: TextDecoration.underline,
            ),
            recognizer: TapGestureRecognizer()..onTap = () => _openLink(url),
          ),
        );

        lastEnd = match.end;
      }

      if (lastEnd < text.length) {
        spans.add(
          TextSpan(
            text: text.substring(lastEnd),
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
