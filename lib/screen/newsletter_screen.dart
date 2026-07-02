import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:unity/core/constants/api_endpoints.dart';
import 'package:unity/services/api_service.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';

class NewsletterScreen extends StatefulWidget {
  const NewsletterScreen({super.key});

  @override
  State<NewsletterScreen> createState() => _NewsletterScreenState();
}

class _NewsletterScreenState extends State<NewsletterScreen> {
  final ApiService _apiService = ApiService();
  bool _isLoading = true;
  String? _errorMessage;
  Map<String, dynamic>? _newsletterData;

  @override
  void initState() {
    super.initState();
    _fetchNewsletter();
  }

  Future<void> _fetchNewsletter() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final response = await _apiService.get(ApiEndpoints.newsletter, requiresAuth: true);
      debugPrint('[API-Log] Newsletter Response: Status=${response.statusCode}, Body=${response.body}');
      if (response.statusCode == 200) {
        final body = jsonDecode(response.body);
        if (body['success'] == true && body['data'] != null) {
          setState(() {
            _newsletterData = body['data'];
            _isLoading = false;
          });
        } else {
          setState(() {
            _errorMessage = body['message'] ?? 'Failed to parse newsletter.';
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
        _errorMessage = 'An error occurred. Please check your internet connection.';
        _isLoading = false;
      });
    }
  }

  // A simple HTML-to-Widget parser for basic tags: <h1>, <p>, etc.
  List<Widget> _parseHtmlToWidgets(String html) {
    final List<Widget> widgets = [];
    
    // Quick regex based parsing for safe text extraction
    final regExp = RegExp(r'<h1[^>]*>(.*?)<\/h1>|<p[^>]*>(.*?)<\/p>', caseSensitive: false, multiLine: true);
    final matches = regExp.allMatches(html);

    if (matches.isEmpty) {
      // Fallback: clean all tags and display raw text
      final cleanText = html.replaceAll(RegExp(r'<[^>]*>'), '');
      widgets.add(Text(cleanText, style: AppTypography.body));
      return widgets;
    }

    for (final match in matches) {
      if (match.group(1) != null) {
        // H1 header
        final text = match.group(1)!.replaceAll(RegExp(r'<[^>]*>'), '');
        widgets.add(Padding(
          padding: const EdgeInsets.only(top: 16.0, bottom: 8.0),
          child: Text(text, style: AppTypography.title),
        ));
      } else if (match.group(2) != null) {
        // Paragraph
        final text = match.group(2)!.replaceAll(RegExp(r'<[^>]*>'), '');
        widgets.add(Padding(
          padding: const EdgeInsets.only(bottom: 12.0),
          child: Text(text, style: AppTypography.body.withHeight(1.5)),
        ));
      }
    }

    return widgets;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: AppBar(
        title: Text('Weekly Newsletter', style: AppTypography.headingLarge),
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppColor.textPrimary),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: RefreshIndicator(
        onRefresh: _fetchNewsletter,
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
                const Icon(Icons.error_outline_rounded, color: AppColor.error, size: 64),
                const SizedBox(height: 16),
                Text(
                  _errorMessage!,
                  style: AppTypography.body,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 24),
                ElevatedButton.icon(
                  onPressed: _fetchNewsletter,
                  icon: const Icon(Icons.refresh, color: Colors.white),
                  label: const Text('Try Again'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColor.primary,
                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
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

    if (_newsletterData == null) {
      return const Center(
        child: Text('No newsletter available.'),
      );
    }

    final String title = _newsletterData!['title'] ?? 'Weekly Digest';
    final String date = _newsletterData!['published_date'] ?? '';
    final String contentHtml = _newsletterData!['content_html'] ?? '';
    final Map<String, dynamic>? highlights = _newsletterData!['highlights'];
    
    final int newMembers = highlights?['new_members_count'] ?? 0;
    final String topCircle = highlights?['top_circle'] ?? '';

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16.0),
      children: [
        // Newsletter Title & Date Card
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColor.borderLight),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (date.isNotEmpty)
                Text(
                  date,
                  style: AppTypography.caption.bold.withColor(AppColor.primary),
                ),
              const SizedBox(height: 6),
              Text(title, style: AppTypography.headingMedium),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Highlights Dashboard Row
        if (highlights != null) ...[
          Row(
            children: [
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColor.primaryUltraLight,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColor.primary.withValues(alpha: 0.1)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.person_add_alt_1_rounded, color: AppColor.primary, size: 24),
                      const SizedBox(height: 8),
                      Text('$newMembers', style: AppTypography.title.bold),
                      const SizedBox(height: 2),
                      Text('New Members', style: AppTypography.captionSmall),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFFECFDF5),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFF10B981).withValues(alpha: 0.1)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.stars_rounded, color: Color(0xFF10B981), size: 24),
                      const SizedBox(height: 8),
                      Text(
                        topCircle,
                        style: AppTypography.titleSmall.bold.withColor(const Color(0xFF047857)),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      Text('Top Circle', style: AppTypography.captionSmall),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
        ],

        // Content Card
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColor.borderLight),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.02),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: _parseHtmlToWidgets(contentHtml),
          ),
        ),
      ],
    );
  }
}
