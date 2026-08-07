import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/services/api_service.dart';
import 'package:intl/intl.dart';
import 'package:unity/shared_widgets/shared_app_bar.dart';

/// Displays past Become a Speaker submissions from GET /api/v1/become-a-speaker
class BecomeASpeakerHistoryScreen extends StatefulWidget {
  const BecomeASpeakerHistoryScreen({super.key});

  @override
  State<BecomeASpeakerHistoryScreen> createState() =>
      _BecomeASpeakerHistoryScreenState();
}

class _BecomeASpeakerHistoryScreenState
    extends State<BecomeASpeakerHistoryScreen> {
  List<Map<String, dynamic>> _submissions = [];
  bool _loading = true;
  final ApiService _apiService = ApiService();

  @override
  void initState() {
    super.initState();
    _loadHistory();
  }

  Future<void> _loadHistory() async {
    setState(() => _loading = true);
    try {
      final response = await _apiService.get('/become-a-speaker');
      if (!mounted) return;
      debugPrint('DEBUG GET /become-a-speaker body: ${response.body}');
      if (response.statusCode >= 200 && response.statusCode < 300) {
        final body = jsonDecode(response.body) as Map<String, dynamic>?;
        final data = body?['data'];
        final list = <Map<String, dynamic>>[];

        if (data is List) {
          for (final item in data) {
            if (item is Map) {
              list.add(Map<String, dynamic>.from(item));
            }
          }
        } else if (data is Map && data['items'] is List) {
          for (final item in data['items']) {
            if (item is Map) {
              list.add(Map<String, dynamic>.from(item));
            }
          }
        } else if (data is Map) {
          list.add(Map<String, dynamic>.from(data));
        }

        setState(() {
          _submissions = list;
          _loading = false;
        });
        return;
      }
    } catch (_) {}

    if (mounted) {
      setState(() {
        _loading = false;
      });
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

  Color _getStatusColor(String? status) {
    switch (status?.toLowerCase()) {
      case 'approved':
      case 'accepted':
        return AppColor.success;
      case 'rejected':
        return AppColor.error;
      case 'new':
      case 'pending':
      default:
        return const Color(0xFFF59E0B);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColor.backgroundLight,
      appBar: const SharedAppBar(
        titleText: 'Speaker Submissions',
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _submissions.isEmpty
              ? _buildEmptyState()
              : RefreshIndicator(
                  onRefresh: _loadHistory,
                  child: ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: _submissions.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      final item = _submissions[index];
                      return _buildSubmissionCard(item);
                    },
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
              Icons.mic_none_outlined,
              size: 64,
              color: AppColor.textSecondary.withValues(alpha: 0.5),
            ),
            const SizedBox(height: 16),
            Text(
              'No Speaker Submissions Yet',
              style: AppTypography.headingMedium.withColor(AppColor.textPrimary),
            ),
            const SizedBox(height: 8),
            Text(
              'Your submitted speaker applications will appear here.',
              textAlign: TextAlign.center,
              style: AppTypography.body.withColor(AppColor.textSecondary),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSubmissionCard(Map<String, dynamic> item) {
    final firstName = item['first_name']?.toString() ?? '';
    final lastName = item['last_name']?.toString() ?? '';
    final fullName = '$firstName $lastName'.trim();
    final email = item['email']?.toString() ?? '—';
    final phone = item['phone']?.toString() ?? '—';
    final city = item['city']?.toString() ?? '—';
    final topicExpertise = (item['topics_to_speak_on'] ??
            item['topic_expertise'] ??
            item['topics'] ??
            '')
        .toString()
        .trim();
    final status = item['status']?.toString();
    final createdAt = item['created_at']?.toString();

    final statusColor = _getStatusColor(status);
    final workRow = _buildWorkRow(item);

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColor.borderLight),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (item['image_url'] != null &&
                  item['image_url'].toString().trim().isNotEmpty) ...[
                ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: Image.network(
                    item['image_url'].toString(),
                    width: 40,
                    height: 40,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => const SizedBox.shrink(),
                  ),
                ),
                const SizedBox(width: 12),
              ],
              Expanded(
                child: Text(
                  fullName.isNotEmpty ? fullName : 'Speaker Application',
                  style: AppTypography.headingMedium.withColor(AppColor.textPrimary),
                ),
              ),
              if (status != null && status.trim().isNotEmpty) ...[
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    status.toUpperCase(),
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: statusColor,
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 12),
          const Divider(height: 1, color: AppColor.borderLight),
          const SizedBox(height: 12),
          if (workRow != null) ...[
            workRow,
            const SizedBox(height: 6),
          ],
          if (topicExpertise.isNotEmpty && topicExpertise != '—') ...[
            _detailRow(Icons.record_voice_over_outlined, 'Topic: $topicExpertise'),
            const SizedBox(height: 6),
          ],
          _detailRow(Icons.location_on_outlined, city),
          const SizedBox(height: 6),
          _detailRow(Icons.email_outlined, email),
          if (phone.isNotEmpty && phone != '—') ...[
            const SizedBox(height: 6),
            _detailRow(Icons.phone_outlined, phone),
          ],
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              Text(
                _formatDate(createdAt),
                style: AppTypography.caption.withColor(AppColor.textSecondary),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget? _buildWorkRow(Map<String, dynamic> item) {
    String? searchInObj(dynamic obj, List<String> keys) {
      if (obj is Map) {
        for (final k in keys) {
          if (obj.containsKey(k) && obj[k] != null) {
            final val = obj[k].toString().trim();
            if (val.isNotEmpty && val != 'null' && val != '—' && val != '-') return val;
          }
        }
        for (final entry in obj.entries) {
          if (entry.value is Map) {
            final found = searchInObj(entry.value, keys);
            if (found != null) return found;
          }
        }
      }
      return null;
    }

    final designation = searchInObj(item, [
      'designation',
      'title',
      'role',
      'position',
      'job_title',
      'designation_name',
    ]) ?? '';

    final company = searchInObj(item, [
      'company_name',
      'company',
      'organization',
      'company_title',
      'workplace',
      'business_name',
    ]) ?? '';

    String text;
    if (designation.isNotEmpty && company.isNotEmpty) {
      text = '$designation at $company';
    } else if (designation.isNotEmpty) {
      text = designation;
    } else if (company.isNotEmpty) {
      text = company;
    } else {
      return null;
    }

    return _detailRow(Icons.work_outline, text);
  }

  Widget _detailRow(IconData icon, String text) {
    return Row(
      children: [
        Icon(icon, size: 16, color: AppColor.textSecondary),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: AppTypography.bodySmall.withColor(AppColor.textPrimary),
          ),
        ),
      ],
    );
  }
}
