import 'package:flutter/material.dart';
import 'package:unity/models/notification_payload_models.dart';
import 'package:unity/shared_widgets/shared_app_bar.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';

class NewsletterDetailScreen extends StatelessWidget {
  final NewsletterModel newsletter;

  const NewsletterDetailScreen({
    super.key,
    required this.newsletter,
  });

  String _stripHtml(String htmlString) {
    String result = htmlString
        .replaceAll(RegExp(r'<br\s*/?>', caseSensitive: false), '\n')
        .replaceAll(RegExp(r'</p>', caseSensitive: false), '\n\n')
        .replaceAll(RegExp(r'</h1>|</h2>|</h3>', caseSensitive: false), '\n\n');
    result = result.replaceAll(RegExp(r'<[^>]*>'), '');
    return result
        .replaceAll('&amp;', '&')
        .replaceAll('&lt;', '<')
        .replaceAll('&gt;', '>')
        .replaceAll('&quot;', '"')
        .replaceAll('&#39;', "'")
        .replaceAll('&nbsp;', ' ')
        .trim();
  }

  @override
  Widget build(BuildContext context) {
    final cleanBody = _stripHtml(newsletter.contentHtml);

    return Scaffold(
      backgroundColor: AppColor.backgroundLight,
      appBar: SharedAppBar(
        titleText: newsletter.title.isNotEmpty
            ? newsletter.title
            : 'Weekly Newsletter',
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Published Date
            if (newsletter.publishedDate.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 12.0),
                child: Text(
                  'Published on: ${newsletter.publishedDate}',
                  style: AppTypography.bodySmall.copyWith(
                    color: AppColor.textSecondary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),

            // Title
            Text(
              newsletter.title,
              style: AppTypography.headingLarge.copyWith(
                color: AppColor.textHeading,
              ),
            ),
            const SizedBox(height: 16),

            // Highlights Card
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16.0),
              decoration: BoxDecoration(
                color: AppColor.primaryUltraLight,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: AppColor.primary.withValues(alpha: 0.15),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'HIGHLIGHTS',
                    style: AppTypography.titleSmall.copyWith(
                      color: AppColor.primary,
                      letterSpacing: 1.1,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Icon(
                        Icons.people_alt_rounded,
                        color: AppColor.primary,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          '${newsletter.newMembersCount} New Members Joined This Week',
                          style: AppTypography.bodyMedium.copyWith(
                            color: AppColor.textBody,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (newsletter.topCircle.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Icon(
                          Icons.stars_rounded,
                          color: AppColor.warning,
                          size: 20,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Top Circle: ${newsletter.topCircle}',
                            style: AppTypography.bodyMedium.copyWith(
                              color: AppColor.textBody,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Content
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16.0),
              decoration: BoxDecoration(
                color: AppColor.cardBackground,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColor.cardBorder),
              ),
              child: Text(
                cleanBody,
                style: AppTypography.body.copyWith(
                  height: 1.6,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
