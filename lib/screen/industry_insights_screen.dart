import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:unity/core/constants/api_endpoints.dart';
import 'package:unity/services/api_service.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';

class IndustryInsightsScreen extends StatefulWidget {
  const IndustryInsightsScreen({super.key});

  @override
  State<IndustryInsightsScreen> createState() => _IndustryInsightsScreenState();
}

class _IndustryInsightsScreenState extends State<IndustryInsightsScreen> {
  final ApiService _apiService = ApiService();
  bool _isLoading = true;
  String? _errorMessage;
  Map<String, dynamic>? _insightsData;

  @override
  void initState() {
    super.initState();
    _fetchInsights();
  }

  Future<void> _fetchInsights() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final response = await _apiService.get(
        ApiEndpoints.industryInsights,
        requiresAuth: true,
      );
      debugPrint(
        '[API-Log] Industry Insights Response: Status=${response.statusCode}, Body=${response.body}',
      );
      if (response.statusCode == 200) {
        final body = jsonDecode(response.body);
        if (body['success'] == true && body['data'] != null) {
          setState(() {
            _insightsData = body['data'];
            _isLoading = false;
          });
        } else {
          setState(() {
            _errorMessage =
                body['message'] ?? 'Failed to parse industry insights.';
            _isLoading = false;
          });
        }
      } else {
        setState(() {
          _errorMessage = _apiService.extractErrorMessage(response);
          _isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        _errorMessage =
            'An error occurred. Please check your internet connection.';
        _isLoading = false;
      });
    }
  }

  Future<void> _launchUrl(String urlString) async {
    final uri = Uri.tryParse(urlString);
    if (uri != null) {
      try {
        final launched = await launchUrl(
          uri,
          mode: LaunchMode.externalApplication,
        );
        if (!launched) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Could not launch the insights link.'),
              ),
            );
          }
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Invalid insights link.')),
          );
        }
      }
    }
  }

  List<Widget> _parseMarkdownToWidgets(String markdown) {
    final List<Widget> widgets = [];
    final lines = markdown.split('\n');
    for (var line in lines) {
      final trimmed = line.trim();
      if (trimmed.isEmpty) {
        widgets.add(const SizedBox(height: 8));
        continue;
      }
      if (trimmed.startsWith('###')) {
        widgets.add(
          Padding(
            padding: const EdgeInsets.only(top: 12.0, bottom: 6.0),
            child: Text(
              trimmed.replaceFirst('###', '').trim(),
              style: AppTypography.titleSmall.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        );
      } else if (trimmed.startsWith('##')) {
        widgets.add(
          Padding(
            padding: const EdgeInsets.only(top: 14.0, bottom: 8.0),
            child: Text(
              trimmed.replaceFirst('##', '').trim(),
              style: AppTypography.title.copyWith(fontWeight: FontWeight.bold),
            ),
          ),
        );
      } else if (trimmed.startsWith('#')) {
        widgets.add(
          Padding(
            padding: const EdgeInsets.only(top: 16.0, bottom: 10.0),
            child: Text(
              trimmed.replaceFirst('#', '').trim(),
              style: AppTypography.headingLarge.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        );
      } else {
        final cleanText = trimmed.replaceAll('**', '');
        widgets.add(
          Padding(
            padding: const EdgeInsets.only(bottom: 8.0),
            child: Text(
              cleanText,
              style: AppTypography.body.copyWith(height: 1.5),
            ),
          ),
        );
      }
    }
    return widgets;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: AppBar(
        title: Text('Industry Insights', style: AppTypography.headingLarge),
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppColor.textPrimary),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: RefreshIndicator(
        onRefresh: _fetchInsights,
        color: AppColor.primary,
        child: _buildBody(),
      ),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: AppColor.primary),
      );
    }

    if (_errorMessage != null) {
      return Center(
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(
                  Icons.error_outline_rounded,
                  color: AppColor.error,
                  size: 64,
                ),
                const SizedBox(height: 16),
                Text(
                  _errorMessage!,
                  style: AppTypography.body,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 24),
                ElevatedButton.icon(
                  onPressed: _fetchInsights,
                  icon: const Icon(Icons.refresh, color: Colors.white),
                  label: const Text('Try Again'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColor.primary,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 12,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    if (_insightsData == null) {
      return const Center(child: Text('No industry insights available.'));
    }

    final String industry =
        _insightsData!['target_industry'] ??
        _insightsData!['industry'] ??
        'General';
    final String title = _insightsData!['title'] ?? 'Industry Insight';
    final String tipOfTheDay = _insightsData!['tip_of_the_day'] ?? '';
    final String snippet =
        _insightsData!['snippet'] ?? _insightsData!['insight_snippet'] ?? '';
    final String contentMarkdown = _insightsData!['content_markdown'] ?? '';
    final String? readMoreUrl = _insightsData!['read_more_url'];
    final String publishedAt = _insightsData!['published_at'] ?? '';

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(20.0),
      children: [
        // Top Industry Badge
        Center(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: AppColor.primaryUltraLight,
              borderRadius: BorderRadius.circular(30),
              border: Border.all(
                color: AppColor.primary.withValues(alpha: 0.1),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.work_outline_rounded,
                  color: AppColor.primary,
                  size: 16,
                ),
                const SizedBox(width: 8),
                Text(
                  industry,
                  style: AppTypography.labelSmall.bold.withColor(
                    AppColor.primary,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 20),

        // Title text
        Text(
          title,
          style: AppTypography.headingLarge.copyWith(
            fontWeight: FontWeight.bold,
            color: const Color(0xFF0F172A),
          ),
          textAlign: TextAlign.center,
        ),
        if (publishedAt.isNotEmpty) ...[
          const SizedBox(height: 8),
          Text(
            'Published: ${publishedAt.split('T').first}',
            style: AppTypography.caption.copyWith(
              color: const Color(0xFF64748B),
            ),
            textAlign: TextAlign.center,
          ),
        ],
        const SizedBox(height: 24),

        // Tip of the day Card
        if (tipOfTheDay.isNotEmpty) ...[
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColor.borderLight),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.03),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: const BoxDecoration(
                        color: Color(0xFFFEF3C7),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.lightbulb_outline_rounded,
                        color: Colors.amber,
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Text('Tip of the Day', style: AppTypography.titleSmall),
                  ],
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFBFBFC),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColor.dividerLight),
                  ),
                  child: Text(
                    '"$tipOfTheDay"',
                    style: AppTypography.body
                        .copyWith(fontStyle: FontStyle.italic)
                        .withHeight(1.4),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
        ],

        // Snippet Card
        if (snippet.isNotEmpty) ...[
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColor.borderLight),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.03),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: AppColor.primaryUltraLight,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.trending_up_rounded,
                        color: AppColor.primary,
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Text('Executive Summary', style: AppTypography.titleSmall),
                  ],
                ),
                const SizedBox(height: 16),
                Text(snippet, style: AppTypography.body.withHeight(1.5)),
              ],
            ),
          ),
          const SizedBox(height: 20),
        ],

        // Detailed Content Briefing Card
        if (contentMarkdown.isNotEmpty) ...[
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColor.borderLight),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.03),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: const BoxDecoration(
                        color: Color(0xFFE0F2FE),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.description_outlined,
                        color: Colors.lightBlue,
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Text('Detailed Briefing', style: AppTypography.titleSmall),
                  ],
                ),
                const SizedBox(height: 16),
                ..._parseMarkdownToWidgets(contentMarkdown),
              ],
            ),
          ),
          const SizedBox(height: 20),
        ],

        // Read More Action Button
        if (readMoreUrl != null && readMoreUrl.isNotEmpty) ...[
          const SizedBox(height: 12),
          ElevatedButton.icon(
            onPressed: () => _launchUrl(readMoreUrl),
            icon: const Icon(
              Icons.open_in_new_rounded,
              color: Colors.white,
              size: 20,
            ),
            label: const Text('Read Full Article'),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColor.primary,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              elevation: 2,
            ),
          ),
        ],
      ],
    );
  }
}
