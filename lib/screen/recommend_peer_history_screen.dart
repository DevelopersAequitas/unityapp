import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/widgets/bottom_nav_bar.dart';
import 'package:unity/services/api_service.dart';
import 'package:unity/services/recommend_peer_history_storage.dart';
import 'package:unity/screen/home_screen.dart';
import 'package:unity/screen/my_connections_screen.dart';
import 'package:unity/screen/my_activity_screen.dart';
import 'package:unity/screen/profile_screen.dart';
import 'package:unity/widgets/activities_bottom_sheet.dart';
import 'package:intl/intl.dart';

/// Displays past Recommend A Peer form submissions (from API or local history).
class RecommendPeerHistoryScreen extends StatefulWidget {
  const RecommendPeerHistoryScreen({super.key});

  @override
  State<RecommendPeerHistoryScreen> createState() =>
      _RecommendPeerHistoryScreenState();
}

class _RecommendPeerHistoryScreenState extends State<RecommendPeerHistoryScreen> {
  List<Map<String, dynamic>> _submissions = [];
  bool _loading = true;
  final ApiService _apiService = ApiService();

  static final Map<String, String> _howWellKnownLabels = {
    'close_friend': 'Close friend',
    'business_associate': 'Business associate',
    'client': 'Client',
    'community_contact': 'Community contact',
  };

  @override
  void initState() {
    super.initState();
    _loadHistory();
  }

  Future<void> _loadHistory() async {
    setState(() => _loading = true);
    try {
      final response = await _apiService.get('/forms/recommend-peer/my');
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
    final list = await RecommendPeerHistoryStorage.getSubmissions();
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

  String _summary(Map<String, dynamic> s) {
    final name = s['peer_name']?.toString() ?? '—';
    final mobile = s['peer_mobile']?.toString() ?? '';
    if (mobile.isNotEmpty) return '$name • $mobile';
    return name;
  }

  String _formatBool(dynamic value) {
    if (value == null) return '—';
    if (value is bool) return value ? 'Yes' : 'No';
    final s = value.toString().toLowerCase();
    if (s == 'true' || s == '1') return 'Yes';
    if (s == 'false' || s == '0') return 'No';
    return value.toString();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColor.backgroundLight,
      appBar: AppBar(
        backgroundColor: AppColor.background,
        elevation: 0,
        scrolledUnderElevation: 1,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, size: 20, color: AppColor.textPrimary),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Past peer recommendations',
          style: TextStyle(
            color: AppColor.textHeading,
            fontWeight: FontWeight.w600,
            fontSize: 18,
          ),
        ),
        centerTitle: true,
      ),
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
      bottomNavigationBar: BottomNavBar(
        currentIndex: 0,
        onTap: (index) {
          switch (index) {
            case 0:
              Navigator.pushReplacement(context, MaterialPageRoute(builder: (context) => const HomeScreen()));
              break;
            case 1:
              Navigator.pushReplacement(context, MaterialPageRoute(builder: (context) => const MyConnectionsScreen()));
              break;
            case 2:
              showActivitiesBottomSheet(context);
              break;
            case 3:
              Navigator.pushReplacement(context, MaterialPageRoute(builder: (context) => const MyActivityScreen()));
              break;
            case 4:
              Navigator.pushReplacement(context, MaterialPageRoute(builder: (context) => const ProfileScreen()));
              break;
          }
        },
      ),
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
                Icons.person_add_rounded,
                size: 48,
                color: AppColor.primary.withValues(alpha: 0.8),
              ),
            ),
            const SizedBox(height: 24),
            Text(
              'No past recommendations',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: AppColor.textHeading,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              'Recommendations you submit from the Recommend A Peer screen will appear here.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                height: 1.4,
                color: AppColor.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSubmissionCard(Map<String, dynamic> s) {
    final submittedAt = s['submitted_at']?.toString() ?? s['created_at']?.toString();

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
                    Icons.person_add_rounded,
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
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: AppColor.textHeading,
                          height: 1.3,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        _formatDate(submittedAt),
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColor.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(Icons.chevron_right_rounded, color: AppColor.textTertiary, size: 24),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showDetail(Map<String, dynamic> s) {
    final submittedAt = s['submitted_at']?.toString() ?? s['created_at']?.toString();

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
                        'Recommendation details',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w600,
                          color: AppColor.textHeading,
                        ),
                      ),
                      IconButton(
                        icon: Icon(Icons.close_rounded, color: AppColor.textSecondary),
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
                      _detailSectionLabel('Peer details'),
                      _detailRow('Friend\'s name', s['peer_name']?.toString() ?? '—'),
                      _detailRow('Mobile', s['peer_mobile']?.toString() ?? '—'),
                      _detailRow('Email', s['peer_email']?.toString() ?? '—'),
                      _detailRow('City & Country', s['peer_city_country']?.toString() ?? '—'),
                      _detailRow('Business / Profession', s['peer_business']?.toString() ?? '—'),
                      _detailRow('Industry / Domain', s['peer_industry']?.toString() ?? '—'),
                      _detailSectionLabel('Your response'),
                      _detailRow('Why valuable for them', s['why_valuable']?.toString() ?? '—'),
                      _detailRow('How well you know them', _howWellKnownLabels[s['how_well_known']?.toString()] ?? s['how_well_known']?.toString() ?? '—'),
                      _detailRow('Are they aware?', _formatBool(s['is_aware'])),
                      if ((s['note']?.toString() ?? '').isNotEmpty) ...[
                        _detailSectionLabel('Note'),
                        _detailRow('', s['note']!.toString(), isMessage: true),
                      ],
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
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: AppColor.primary,
          letterSpacing: 0.3,
        ),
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
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColor.textSecondary,
                ),
              ),
            ),
          Text(
            value.isEmpty ? '—' : value,
            style: TextStyle(
              fontSize: isMessage ? 15 : 14,
              height: isMessage ? 1.45 : 1.35,
              color: isEmpty && !isMessage ? AppColor.textTertiary : AppColor.textPrimary,
              fontStyle: isEmpty && !isMessage ? FontStyle.italic : null,
            ),
          ),
        ],
      ),
    );
  }
}
