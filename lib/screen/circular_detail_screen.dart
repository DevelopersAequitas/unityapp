import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:unity/shared_widgets/shared_app_bar.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/services/api_service.dart';

class CircularDetailScreen extends StatefulWidget {
  final String circularId;

  const CircularDetailScreen({super.key, required this.circularId});

  @override
  State<CircularDetailScreen> createState() => _CircularDetailScreenState();
}

class _CircularDetailScreenState extends State<CircularDetailScreen> {
  final ApiService _apiService = ApiService();

  bool _isLoading = false;
  String? _error;
  Map<String, dynamic>? _circular;

  @override
  void initState() {
    super.initState();
    _fetchCircularDetail();
  }

  Future<void> _fetchCircularDetail() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final response = await _apiService.get(
        '/circulars/${widget.circularId}',
        requiresAuth: true,
      );

      if (response.statusCode == 200) {
        final body = jsonDecode(response.body) as Map<String, dynamic>;
        final success = body['success'] == true;
        if (!success) {
          setState(() {
            _isLoading = false;
            _error = body['message']?.toString() ?? 'Failed to load circular.';
          });
          return;
        }

        final data = body['data'] as Map<String, dynamic>?;
        setState(() {
          _circular = data != null ? Map<String, dynamic>.from(data) : null;
          _isLoading = false;
        });
      } else {
        setState(() {
          _isLoading = false;
          _error = 'Server error (${response.statusCode}). Please try again.';
        });
      }
    } catch (_) {
      setState(() {
        _isLoading = false;
        _error = 'Something went wrong. Please check your connection.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: SharedAppBar(
        backgroundColor: AppColor.primary,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            color: Colors.white,
          ),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Official Circular',
          style: AppTypography.headingMedium.copyWith(color: Colors.white),
        ),
        centerTitle: false,
      ),
      body: RefreshIndicator(
        onRefresh: _fetchCircularDetail,
        color: AppColor.primary,
        child: _buildBody(mq),
      ),
    );
  }

  Widget _buildBody(MediaQueryData mq) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_error != null) {
      return ListView(
        padding: const EdgeInsets.all(24),
        children: [
          const SizedBox(height: 80),
          Icon(Icons.error_outline, size: 56, color: AppColor.error),
          const SizedBox(height: 16),
          Text(
            'Unable to load circular',
            textAlign: TextAlign.center,
            style: AppTypography.headingMedium,
          ),
          const SizedBox(height: 8),
          Text(
            _error!,
            textAlign: TextAlign.center,
            style: AppTypography.body.withColor(AppColor.textSecondary),
          ),
        ],
      );
    }

    if (_circular == null) {
      return ListView(
        padding: const EdgeInsets.all(24),
        children: [
          const SizedBox(height: 80),
          Icon(
            Icons.description_outlined,
            size: 56,
            color: AppColor.iconSecondary,
          ),
          const SizedBox(height: 16),
          Text(
            'Circular not found',
            textAlign: TextAlign.center,
            style: AppTypography.headingMedium,
          ),
        ],
      );
    }

    final title = (_circular!['title'] ?? '').toString();
    final summary = (_circular!['summary'] ?? '').toString();
    final category = (_circular!['category'] ?? '').toString();
    final priority = (_circular!['priority'] ?? '').toString();
    final contentHtml = (_circular!['content'] ?? '').toString();
    final isImportant = priority.toLowerCase() == 'important';

    final contentText = _stripSimpleHtml(contentHtml);

    return Column(
      children: [
        // App-colored Header Accent
        Container(width: double.infinity, height: 12, color: AppColor.primary),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
            children: [
              if (isImportant)
                Container(
                  margin: const EdgeInsets.only(bottom: 20),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: AppColor.error.withValues(alpha: 0.05),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: AppColor.error.withValues(alpha: 0.2),
                    ),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.campaign_rounded,
                        color: AppColor.error,
                        size: 20,
                      ),
                      const SizedBox(width: 12),
                      Text(
                        'URGENT ANNOUNCEMENT',
                        style: AppTypography.labelSmall.copyWith(
                          color: AppColor.error,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ],
                  ),
                ),

              Text(
                title.isEmpty ? 'Official Announcement' : title,
                style: AppTypography.headingLarge.copyWith(
                  height: 1.3,
                  color: AppColor.textHeading,
                  fontSize: 26,
                ),
              ),
              const SizedBox(height: 16),

              Row(
                children: [
                  _buildInfoTag(
                    icon: Icons.folder_open_rounded,
                    label: category.isEmpty ? 'General' : category,
                    color: AppColor.primary,
                  ),
                  const SizedBox(width: 12),
                  _buildInfoTag(
                    icon: Icons.calendar_today_rounded,
                    label: 'UPDATED',
                    color: AppColor.textSecondary,
                  ),
                ],
              ),

              const SizedBox(height: 32),

              // Summary / Lead Paragraph
              if (summary.isNotEmpty)
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: AppColor.backgroundLight,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: AppColor.divider.withValues(alpha: 0.5),
                    ),
                  ),
                  child: Text(
                    summary,
                    style: AppTypography.body.copyWith(
                      fontWeight: FontWeight.w600,
                      color: AppColor.textPrimary,
                      height: 1.5,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ),

              if (summary.isNotEmpty && contentText.isNotEmpty)
                const SizedBox(height: 32),

              // Main Content (Document Detail Type)
              if (contentText.isNotEmpty)
                Container(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Text(
                    contentText,
                    style: AppTypography.body.copyWith(
                      color: AppColor.textBody,
                      fontSize: 16,
                      height: 1.7,
                      letterSpacing: 0.2,
                    ),
                  ),
                )
              else if (summary.isEmpty)
                Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 60),
                    child: Column(
                      children: [
                        Icon(
                          Icons.description_outlined,
                          size: 64,
                          color: AppColor.divider,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'No detailed content available.',
                          style: AppTypography.bodySmall.copyWith(
                            color: AppColor.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

              const SizedBox(height: 60),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildInfoTag({
    required IconData icon,
    required String label,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 6),
          Text(
            label.toUpperCase(),
            style: AppTypography.captionSmall.copyWith(
              color: color,
              fontWeight: FontWeight.bold,
              letterSpacing: 0.5,
              fontSize: 10,
            ),
          ),
        ],
      ),
    );
  }

  String _stripSimpleHtml(String html) {
    if (html.isEmpty) return '';
    final withoutTags = html.replaceAll(RegExp(r'<[^>]*>'), ' ');
    return withoutTags.replaceAll(RegExp(r'\s+'), ' ').trim();
  }
}
