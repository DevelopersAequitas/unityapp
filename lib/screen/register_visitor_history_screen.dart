import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/widgets/bottom_nav_bar.dart';
import 'package:unity/services/api_service.dart';
import 'package:unity/services/register_visitor_history_storage.dart';
import 'package:unity/features/home/presentation/screens/home_screen.dart';
import 'package:unity/screen/my_connections_screen.dart';
import 'package:unity/screen/my_activity_screen.dart';
import 'package:unity/features/highlights/presentation/screens/highlights_screen.dart';
import 'package:unity/widgets/activities_bottom_sheet.dart';
import 'package:intl/intl.dart';
import 'package:unity/shared_widgets/shared_app_bar.dart';

/// Displays past Register A Visitor form submissions (from API or local history).
class RegisterVisitorHistoryScreen extends StatefulWidget {
  const RegisterVisitorHistoryScreen({super.key});

  @override
  State<RegisterVisitorHistoryScreen> createState() =>
      _RegisterVisitorHistoryScreenState();
}

class _RegisterVisitorHistoryScreenState
    extends State<RegisterVisitorHistoryScreen> {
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
      final response = await _apiService.get('/forms/register-visitor/my');
      if (!mounted) return;
      if (response.statusCode >= 200 && response.statusCode < 300) {
        final body = jsonDecode(response.body) as Map<String, dynamic>?;
        final data = body?['data'] as Map<String, dynamic>?;
        final items = data?['items'] as List<dynamic>?;
        final list = <Map<String, dynamic>>[];
        if (items != null) {
          for (final e in items) {
            final map = Map<String, dynamic>.from(e as Map);
            if (map['created_at'] != null && map['submitted_at'] == null) {
              map['submitted_at'] = map['created_at'];
            }
            list.add(map);
          }
        }
        setState(() {
          _submissions = list;
          _loading = false;
        });
        return;
      }
    } catch (_) {}
    if (!mounted) return;
    final list = await RegisterVisitorHistoryStorage.getSubmissions();
    if (mounted) {
      setState(() {
        _submissions = list;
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

  String _formatEventDate(String? iso) {
    if (iso == null || iso.isEmpty) return '—';
    try {
      final dt = DateTime.parse(iso);
      return DateFormat('MMM d, y').format(dt);
    } catch (_) {
      return iso;
    }
  }

  String _summary(Map<String, dynamic> s) {
    final eventName = s['event_name']?.toString() ?? '—';
    final visitorName = s['visitor_full_name']?.toString() ?? '—';
    return '$eventName • $visitorName';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColor.backgroundLight,
      appBar: SharedAppBar(title: Text('Past visitor registrations')),
      body: SafeArea(
        child: _loading
            ? Center(
                child: CircularProgressIndicator(
                  color: AppColor.primary,
                  strokeWidth: 2.5,
                ),
              )
            : _submissions.isEmpty
            ? _buildEmpty()
            : RefreshIndicator(
                onRefresh: _loadHistory,
                color: AppColor.primary,
                child: ListView.builder(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                  itemCount: _submissions.length,
                  itemBuilder: (context, index) {
                    final s = _submissions[index];
                    return _buildSubmissionCard(s);
                  },
                ),
              ),
      ),
      // bottomNavigationBar: BottomNavBar(
      //   currentIndex: 0,
      //   onTap: (index) {
      //     switch (index) {
      //       case 0:
      //         Navigator.pushReplacement(
      //           context,
      //           MaterialPageRoute(builder: (context) => const HomeScreen()),
      //         );
      //         break;
      //       case 1:
      //         Navigator.pushReplacement(
      //           context,
      //           MaterialPageRoute(
      //             builder: (context) => const MyConnectionsScreen(),
      //           ),
      //         );
      //         break;
      //       case 2:
      //         showActivitiesBottomSheet(context);
      //         break;
      //       case 3:
      //         Navigator.pushReplacement(
      //           context,
      //           MaterialPageRoute(
      //             builder: (context) => const MyActivityScreen(),
      //           ),
      //         );
      //         break;
      //       case 4:
      //         Navigator.pushReplacement(
      //           context,
      //           MaterialPageRoute(
      //             builder: (context) => const HighlightsScreen(),
      //           ),
      //         );
      //         break;
      //     }
      //   },
      // ),
    );
  }

  Widget _buildEmpty() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 48),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppColor.primaryUltraLight.withValues(alpha: 0.6),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.event_rounded,
                size: 48,
                color: AppColor.primary.withValues(alpha: 0.8),
              ),
            ),
            const SizedBox(height: 24),
            Text('No past registrations', style: AppTypography.emptyStateTitle),
            const SizedBox(height: 10),
            Text(
              'Visitor registrations you submit from the Register A Visitor screen will appear here.',
              textAlign: TextAlign.center,
              style: AppTypography.emptyStateBody,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSubmissionCard(Map<String, dynamic> s) {
    final submittedAt =
        s['submitted_at']?.toString() ?? s['created_at']?.toString();

    return Card(
      margin: const EdgeInsets.only(bottom: 14),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: AppColor.borderLight, width: 1),
      ),
      elevation: 0,
      color: AppColor.background,
      clipBehavior: Clip.antiAlias,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => _showDetail(s),
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColor.primaryUltraLight,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    Icons.person_pin_circle_rounded,
                    color: AppColor.primary,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _summary(s),
                        style: AppTypography.cardTitle,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        _formatDate(submittedAt),
                        style: AppTypography.caption,
                      ),
                    ],
                  ),
                ),
                Icon(
                  Icons.chevron_right_rounded,
                  color: AppColor.textTertiary,
                  size: 24,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showDetail(Map<String, dynamic> s) {
    final submittedAt =
        s['submitted_at']?.toString() ?? s['created_at']?.toString();
    final eventType = s['event_type']?.toString() ?? '—';
    final eventTypeLabel = eventType == 'physical'
        ? 'Physical'
        : (eventType == 'online' ? 'Online' : eventType);
    final status = s['status']?.toString() ?? '—';
    final statusLabel = status == 'approved'
        ? 'Approved'
        : (status == 'pending' ? 'Pending' : status);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.7,
        minChildSize: 0.35,
        maxChildSize: 0.95,
        builder: (context, scrollController) => Container(
          decoration: const BoxDecoration(
            color: AppColor.background,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: SafeArea(
            top: false,
            child: Column(
              children: [
                const SizedBox(height: 12),
                Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColor.borderLight,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 8, 12),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Registration details',
                        style: AppTypography.headingMedium,
                      ),
                      IconButton(
                        icon: Icon(
                          Icons.close_rounded,
                          color: AppColor.textSecondary,
                        ),
                        onPressed: () => Navigator.pop(context),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: ListView(
                    controller: scrollController,
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
                    children: [
                      _detailSectionLabel('Overview'),
                      _detailRow('Submitted', _formatDate(submittedAt)),
                      _detailRow('Status', statusLabel),
                      _detailSectionLabel('Event'),
                      _detailRow('Event type', eventTypeLabel),
                      _detailRow(
                        'Event name',
                        s['event_name']?.toString() ?? '—',
                      ),
                      _detailRow(
                        'Event date',
                        _formatEventDate(s['event_date']?.toString()),
                      ),
                      _detailSectionLabel('Visitor'),
                      _detailRow(
                        'Full name',
                        s['visitor_full_name']?.toString() ?? '—',
                      ),
                      _detailRow(
                        'Mobile',
                        s['visitor_mobile']?.toString() ?? '—',
                      ),
                      _detailRow('City', s['visitor_city']?.toString() ?? '—'),
                      _detailRow(
                        'Business / Profession',
                        s['visitor_business']?.toString() ?? '—',
                      ),
                      _detailRow(
                        'Email',
                        s['visitor_email']?.toString() ?? '—',
                      ),
                      _detailRow('How known', () {
                        final raw = s['how_known']?.toString() ?? '';
                        switch (raw) {
                          case 'friend':
                            return 'Friend';
                          case 'family':
                            return 'Family';
                          case 'colleague':
                            return 'Colleague / Business contact';
                          case 'social_media':
                            return 'Social media';
                          case 'other':
                            return 'Other';
                          default:
                            return raw.isEmpty ? '—' : raw;
                        }
                      }()),
                      _detailRow(
                        'Note',
                        s['note']?.toString() ?? '—',
                        isMessage: true,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _detailSectionLabel(String label) {
    return Padding(
      padding: const EdgeInsets.only(top: 16, bottom: 8),
      child: Text(
        label,
        style: AppTypography.label.withColor(AppColor.primary),
      ),
    );
  }

  Widget _detailRow(String label, String value, {bool isMessage = false}) {
    final isEmpty = value == '—' || value.isEmpty;
    return Padding(
      padding: EdgeInsets.only(bottom: isMessage ? 4 : 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (label.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Text(
                label,
                style: AppTypography.labelMedium
                    .withColor(AppColor.textSecondary)
                    .semiBold,
              ),
            ),
          Text(
            value.isEmpty ? '—' : value,
            style: isMessage
                ? AppTypography.cardTitle.withColor(
                    isEmpty && !isMessage
                        ? AppColor.textTertiary
                        : AppColor.textPrimary,
                  )
                : AppTypography.body.withColor(
                    isEmpty && !isMessage
                        ? AppColor.textTertiary
                        : AppColor.textPrimary,
                  ),
          ),
        ],
      ),
    );
  }
}
