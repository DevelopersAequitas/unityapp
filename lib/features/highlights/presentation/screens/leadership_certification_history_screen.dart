import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/services/api_service.dart';
import 'package:unity/services/auth_storage.dart';
import 'package:unity/shared_widgets/shared_app_bar.dart';
import 'package:unity/features/highlights/presentation/widgets/certificate_viewer_dialog.dart';
import 'package:unity/utils/media_url_utils.dart';
import 'package:iconsax/iconsax.dart';

class LeadershipCertificationHistoryScreen extends StatefulWidget {
  const LeadershipCertificationHistoryScreen({super.key});

  @override
  State<LeadershipCertificationHistoryScreen> createState() =>
      _LeadershipCertificationHistoryScreenState();
}

class _LeadershipCertificationHistoryScreenState
    extends State<LeadershipCertificationHistoryScreen> {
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
      final authStorage = AuthStorage();
      final token = await authStorage.getToken();
      if (token == null || token.isEmpty) {
        setState(() => _isLoading = false);
        return;
      }
      final currentUserId = await authStorage.getUserId();
      final currentUserEmail = await authStorage.getUserEmail();

      final response = await _apiService.get(
        '/leadership-certification',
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

          // Filter submissions to show only the current logged-in user's requests
          final filteredList = list.where((item) {
            final itemUserId = item['user_id']?.toString() ??
                item['userId']?.toString() ??
                (item['user'] is Map ? item['user']['id']?.toString() : null);
            final itemEmail = item['email']?.toString().trim().toLowerCase() ??
                item['user_email']?.toString().trim().toLowerCase() ??
                (item['user'] is Map ? item['user']['email']?.toString().trim().toLowerCase() : null);

            final hasUserField = itemUserId != null || itemEmail != null;
            if (!hasUserField) return true;

            final matchesId = currentUserId != null &&
                currentUserId.isNotEmpty &&
                itemUserId == currentUserId;
            final matchesEmail = currentUserEmail != null &&
                currentUserEmail.isNotEmpty &&
                itemEmail == currentUserEmail.trim().toLowerCase();

            return matchesId || matchesEmail;
          }).toList();

          setState(() => _submissions = filteredList);
        }
      } else {
        final body = jsonDecode(response.body);
        setState(
          () => _errorMessage = body['message'] ?? 'Failed to load history.',
        );
      }
    } catch (e) {
      debugPrint('Error loading leadership certification history: $e');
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

  Color _levelColor(String? level) {
    if (level == null) return AppColor.textSecondary;
    final l = level.toLowerCase();
    if (l.contains('established')) return const Color(0xFF1B7A45);
    if (l.contains('growing')) return const Color(0xFF1565C0);
    if (l.contains('emerging')) return const Color(0xFFE65100);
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
              Icons.verified_outlined,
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
              'You have not submitted any leadership certification applications yet.',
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
    final level = s['certification_level'] as String?;
    final score = s['total_score']?.toString() ?? '—';
    final percentage = s['percentage']?.toString() ?? '—';
    final rawStatus = (s['status'] ?? 'submitted').toString().toLowerCase();
    final dateStr = _formatDate(s['created_at']);
    final levelColor = _levelColor(level);

    final certificateUrl = _extractCertificateUrl(s);

    final isApproved = rawStatus == 'approved' ||
        rawStatus == 'passed' ||
        rawStatus == 'completed' ||
        rawStatus == 'active' ||
        (certificateUrl != null && certificateUrl.isNotEmpty);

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
              if (level != null) ...[
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: levelColor.withAlpha(26),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: levelColor.withAlpha(77)),
                  ),
                  child: Text(
                    level,
                    style:
                        AppTypography.caption.semiBold.withColor(levelColor),
                  ),
                ),
              ],
            ],
          ),
          subtitle: Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 4,
            children: [
              Text(
                'Submitted: $dateStr',
                style: AppTypography.caption.withColor(AppColor.textSecondary),
              ),
              _buildStatusBadge(rawStatus, isApproved),
            ],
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
                      _scoreBadge('Percentage', '$percentage%', levelColor),
                    ],
                  ),
                  const SizedBox(height: 16),

                  _sectionHeader('Applicant Details'),
                  _infoRow('Full Name', fullName),
                  _infoRow('Email', s['email'] ?? '—'),
                  _infoRow('Contact', s['contact_no'] ?? '—'),

                  if (isApproved) ...[
                    const SizedBox(height: 16),
                    if (certificateUrl != null && certificateUrl.isNotEmpty)
                      ElevatedButton.icon(
                        onPressed: () {
                          CertificateViewerDialog.show(
                            context,
                            certificateUrl: certificateUrl,
                            title: 'Leadership Certificate',
                            subtitle: 'Awarded to $fullName ($level)',
                          );
                        },
                        icon: const Icon(Iconsax.award, size: 18, color: Colors.white),
                        label: Text(
                          'View & Download Certificate',
                          style: AppTypography.bodySmall.semiBold.withColor(Colors.white),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFD4AF37), // Metallic gold accent
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          elevation: 1,
                        ),
                      )
                    else
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: const Color(0xFFD4AF37).withAlpha(15),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: const Color(0xFFD4AF37).withAlpha(50)),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.info_outline, color: Color(0xFFB8860B), size: 20),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Certificate is being generated by the administrator. It will be available here shortly.',
                                style: AppTypography.caption.medium.withColor(const Color(0xFFB8860B)),
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusBadge(String status, bool isApproved) {
    Color badgeColor;
    String label;

    if (isApproved) {
      badgeColor = const Color(0xFF1B7A45);
      label = 'Approved';
    } else if (status.contains('reject')) {
      badgeColor = AppColor.error;
      label = 'Rejected';
    } else if (status.contains('review')) {
      badgeColor = const Color(0xFF1565C0);
      label = 'Under Review';
    } else {
      badgeColor = const Color(0xFFE65100);
      label = 'Pending';
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: badgeColor.withAlpha(26),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: badgeColor.withAlpha(80)),
      ),
      child: Text(
        label,
        style: AppTypography.captionSmall.semiBold.withColor(badgeColor),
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

  String? _extractCertificateUrl(dynamic data) {
    if (data == null) return null;
    if (data is Map) {
      final directKeys = ['certificate_url', 'certificate_path', 'certificate_file', 'pdf_url', 'certificate'];
      for (final key in directKeys) {
        final value = data[key];
        if (value is String && value.isNotEmpty) {
          return _normalizeUrl(value);
        }
        if (value is Map) {
          final nestedUrl = _extractCertificateUrl(value);
          if (nestedUrl != null && nestedUrl.isNotEmpty) {
            return nestedUrl;
          }
        }
      }
    } else if (data is String && data.isNotEmpty) {
      return _normalizeUrl(data);
    }
    return null;
  }

  String _normalizeUrl(String url) {
    var raw = url.trim();
    if (raw.isEmpty) return '';
    if (raw.startsWith('http://')) {
      raw = raw.replaceFirst('http://', 'https://');
    }
    if (raw.startsWith('https://')) {
      return raw;
    }
    final isLocalPath = raw.startsWith('file://') ||
        raw.startsWith('/data/') ||
        raw.startsWith('/var/') ||
        raw.startsWith('/private/') ||
        raw.startsWith('/storage/emulated/') ||
        raw.startsWith('/storage/self/');
    if (isLocalPath) {
      return raw;
    }
    final baseUrl = MediaUrlUtils.baseUrl;
    if (raw.startsWith('/')) {
      return '$baseUrl$raw';
    }
    return '$baseUrl/$raw';
  }
}
