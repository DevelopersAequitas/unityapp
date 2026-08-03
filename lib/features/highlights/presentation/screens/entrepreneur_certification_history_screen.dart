import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/services/api_service.dart';
import 'package:unity/services/auth_storage.dart';
import 'package:unity/shared_widgets/shared_app_bar.dart';

class EntrepreneurCertificationHistoryScreen extends StatefulWidget {
  const EntrepreneurCertificationHistoryScreen({super.key});

  @override
  State<EntrepreneurCertificationHistoryScreen> createState() =>
      _EntrepreneurCertificationHistoryScreenState();
}

class _EntrepreneurCertificationHistoryScreenState
    extends State<EntrepreneurCertificationHistoryScreen> {
  final ApiService _apiService = ApiService();
  List<Map<String, dynamic>> _submissions = [];
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadHistory();
  }

  Future<void> _loadHistory() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      final token = await AuthStorage().getToken();
      if (token == null || token.isEmpty) {
        setState(() => _isLoading = false);
        return;
      }

      final response = await _apiService.get(
        '/entrepreneur-certification',
        requiresAuth: true,
      );

      if (!mounted) return;

      if (response.statusCode == 200 || response.statusCode == 201) {
        final body = jsonDecode(response.body);
        if ((body['status'] == true || body['success'] == true) &&
            body['data'] != null) {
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
          setState(() => _submissions = list);
        }
      } else {
        final body = jsonDecode(response.body);
        setState(
          () => _errorMessage = body['message'] ?? 'Failed to load history.',
        );
      }
    } catch (e) {
      debugPrint('Error loading entrepreneur certification history: $e');
      setState(() => _errorMessage = 'Error: ${e.toString()}');
    } finally {
      if (mounted) setState(() => _isLoading = false);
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

  Color _tierColor(String? tier) {
    if (tier == null) return AppColor.textSecondary;
    final t = tier.toLowerCase();
    if (t.contains('established')) return const Color(0xFF1B7A45);
    if (t.contains('growing')) return const Color(0xFF1565C0);
    if (t.contains('emerging')) return const Color(0xFFE65100);
    return AppColor.primary;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColor.backgroundLight,
      appBar: SharedAppBar(
        title: const Text('Certification History'),
      ),
      body: SafeArea(
        child: _isLoading
            ? Center(
                child: CircularProgressIndicator(
                  color: AppColor.primary,
                  strokeWidth: 2.5,
                ),
              )
            : _errorMessage != null
                ? _buildErrorState()
                : _submissions.isEmpty
                    ? _buildEmptyState()
                    : RefreshIndicator(
                        onRefresh: _loadHistory,
                        color: AppColor.primary,
                        child: ListView.builder(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding:
                              const EdgeInsets.fromLTRB(16, 12, 16, 24),
                          itemCount: _submissions.length,
                          itemBuilder: (context, index) {
                            return _buildSubmissionCard(_submissions[index]);
                          },
                        ),
                      ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.emoji_events_outlined,
              size: 64,
              color: AppColor.textTertiary,
            ),
            const SizedBox(height: 16),
            Text(
              'No Submissions Yet',
              style: AppTypography.body.semiBold
                  .withColor(AppColor.textHeading),
            ),
            const SizedBox(height: 8),
            Text(
              'You have not submitted any entrepreneur certification applications yet.',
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
                style: AppTypography.bodySmall.medium
                    .withColor(AppColor.primary),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error_outline_rounded,
                size: 48, color: AppColor.error),
            const SizedBox(height: 12),
            Text(
              _errorMessage!,
              style: AppTypography.body.withColor(AppColor.textPrimary),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            OutlinedButton(
              onPressed: _loadHistory,
              style: OutlinedButton.styleFrom(
                side: BorderSide(color: AppColor.primary),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: Text(
                'Try Again',
                style: AppTypography.bodySmall.medium
                    .withColor(AppColor.primary),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSubmissionCard(Map<String, dynamic> s) {
    final fullName = s['full_name'] ?? '—';
    final businessName = s['business_name'] ?? '—';
    final tier = s['certification_tier'] as String?;
    final score = s['total_score']?.toString() ?? '—';
    final percentage = s['percentage']?.toString() ?? '—';
    final status = s['status'] ?? '—';
    final dateStr = _formatDate(s['created_at']);
    final tierColor = _tierColor(tier);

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
          title: Row(
            children: [
              Expanded(
                child: Text(
                  businessName,
                  style: AppTypography.body.semiBold
                      .withColor(AppColor.textHeading),
                ),
              ),
              if (tier != null) ...[
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: tierColor.withAlpha(26),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: tierColor.withAlpha(77)),
                  ),
                  child: Text(
                    tier,
                    style:
                        AppTypography.caption.semiBold.withColor(tierColor),
                  ),
                ),
              ],
            ],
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

                  // Score summary row
                  Row(
                    children: [
                      _scoreBadge('Score', '$score / 100', AppColor.primary),
                      const SizedBox(width: 12),
                      _scoreBadge('Percentage', '$percentage%', tierColor),
                      const SizedBox(width: 12),
                      _scoreBadge(
                        'Status',
                        _capitalize(status),
                        AppColor.textSecondary,
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  _sectionHeader('Applicant Details'),
                  _infoRow('Full Name', fullName),
                  _infoRow('Email', s['email'] ?? '—'),
                  _infoRow('Contact', s['contact_no'] ?? '—'),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _scoreBadge(String label, String value, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
        decoration: BoxDecoration(
          color: color.withAlpha(20),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: color.withAlpha(60)),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: AppTypography.bodySmall.semiBold.withColor(color),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: AppTypography.caption.withColor(AppColor.textSecondary),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  String _capitalize(String s) {
    if (s.isEmpty) return s;
    return s[0].toUpperCase() + s.substring(1);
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
            width: 90,
            child: Text(
              label,
              style: AppTypography.caption.withColor(AppColor.textSecondary),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: AppTypography.caption.medium
                  .withColor(AppColor.textPrimary),
            ),
          ),
        ],
      ),
    );
  }
}
