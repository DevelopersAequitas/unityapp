import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/services/api_service.dart';
import 'package:unity/services/auth_storage.dart';
import 'package:unity/shared_widgets/shared_app_bar.dart';

class PartnerWithUsHistoryScreen extends StatefulWidget {
  const PartnerWithUsHistoryScreen({super.key});

  @override
  State<PartnerWithUsHistoryScreen> createState() => _PartnerWithUsHistoryScreenState();
}

class _PartnerWithUsHistoryScreenState extends State<PartnerWithUsHistoryScreen> {
  final ApiService _apiService = ApiService();
  List<Map<String, dynamic>> _submissions = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadHistory();
  }

  Future<void> _loadHistory() async {
    setState(() => _isLoading = true);
    try {
      final token = await AuthStorage().getToken();
      if (token == null || token.isEmpty) {
        setState(() => _isLoading = false);
        return;
      }

      final response = await _apiService.get('/partner-with-us', requiresAuth: true);

      if (!mounted) return;

      if (response.statusCode == 200 || response.statusCode == 201) {
        final body = jsonDecode(response.body);
        if ((body['status'] == true || body['success'] == true) && body['data'] != null) {
          final data = body['data'];
          final list = <Map<String, dynamic>>[];
          if (data is List) {
            for (final item in data) {
              if (item is Map) {
                list.add(Map<String, dynamic>.from(item));
              }
            }
          } else if (data is Map) {
            list.add(Map<String, dynamic>.from(data));
          }
          
          setState(() {
            _submissions = list;
          });
        }
      }
    } catch (e) {
      debugPrint('Error loading partnership history: $e');
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  String _formatDate(String? iso) {
    if (iso == null || iso.isEmpty) return '—';
    try {
      final dt = DateTime.parse(iso);
      return DateFormat('MMM d, y • h:mm a').format(dt);
    } catch (_) {
      return iso;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColor.backgroundLight,
      appBar: SharedAppBar(
        title: const Text('Partnership History'),
      ),
      body: SafeArea(
        child: _isLoading
            ? Center(
                child: CircularProgressIndicator(
                  color: AppColor.primary,
                  strokeWidth: 2.5,
                ),
              )
            : _submissions.isEmpty
                ? _buildEmptyState()
                : RefreshIndicator(
                    onRefresh: _loadHistory,
                    color: AppColor.primary,
                    child: ListView.builder(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                      itemCount: _submissions.length,
                      itemBuilder: (context, index) {
                        final s = _submissions[index];
                        return _buildSubmissionCard(s);
                      },
                    ),
                  ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.handshake_outlined,
              size: 64,
              color: AppColor.textTertiary,
            ),
            const SizedBox(height: 16),
            Text(
              'No Submissions Found',
              style: AppTypography.body.semiBold.withColor(AppColor.textHeading),
            ),
            const SizedBox(height: 8),
            Text(
              'You have not submitted any partnership applications yet.',
              style: AppTypography.caption.withColor(AppColor.textSecondary),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            OutlinedButton(
              onPressed: _loadHistory,
              style: OutlinedButton.styleFrom(
                side: BorderSide(color: AppColor.primary),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: Text(
                'Refresh',
                style: AppTypography.bodySmall.medium.withColor(AppColor.primary),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSubmissionCard(Map<String, dynamic> s) {
    final fullName = '${s['first_name'] ?? ''} ${s['last_name'] ?? ''}'.trim();
    final company = s['brand_or_company_name'] ?? '—';
    final dateStr = _formatDate(s['created_at']);

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      color: AppColor.background,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: AppColor.borderLight, width: 1),
      ),
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          iconColor: AppColor.primary,
          collapsedIconColor: AppColor.textSecondary,
          title: Text(
            company,
            style: AppTypography.body.semiBold.withColor(AppColor.textHeading),
          ),
          subtitle: Text(
            'Submitted: $dateStr',
            style: AppTypography.caption.withColor(AppColor.textSecondary),
          ),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Divider(height: 16),
                  _sectionHeader('Contact Information'),
                  _infoRow('Contact Person', fullName),
                  _infoRow('Email ID', s['email_id'] ?? '—'),
                  _infoRow('Mobile Number', s['mobile_number'] ?? '—'),
                  _infoRow('City', s['city'] ?? '—'),
                  
                  const SizedBox(height: 16),
                  _sectionHeader('Business Information'),
                  _infoRow('Website Link', s['website_or_social_media_link'] ?? '—'),
                  _infoRow('Industry', s['industry'] ?? '—'),

                  const SizedBox(height: 16),
                  _sectionHeader('Partnership Proposal'),
                  _textBlock('About Your Business', s['about_your_business'] ?? '—'),
                  _textBlock('Partnership Goal', s['partnership_goal'] ?? '—'),
                  _textBlock('Why Partner with Peers Global?', s['why_partner_with_peers_global'] ?? '—'),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _sectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        title,
        style: AppTypography.bodySmall.semiBold.withColor(AppColor.primary),
      ),
    );
  }

  Widget _infoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: AppTypography.caption.withColor(AppColor.textSecondary),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: AppTypography.caption.medium.withColor(AppColor.textPrimary),
            ),
          ),
        ],
      ),
    );
  }

  Widget _textBlock(String label, String content) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: AppTypography.caption.semiBold.withColor(AppColor.textSecondary),
          ),
          const SizedBox(height: 2),
          Text(
            content,
            style: AppTypography.caption.withColor(AppColor.textPrimary),
          ),
        ],
      ),
    );
  }
}
