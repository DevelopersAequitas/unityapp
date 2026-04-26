import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/widgets/bottom_nav_bar.dart';
import 'package:unity/services/api_service.dart';
import 'package:unity/services/leader_form_history_storage.dart';
import 'package:unity/screen/home_screen.dart';
import 'package:unity/screen/my_connections_screen.dart';
import 'package:unity/screen/my_activity_screen.dart';
import 'package:unity/screen/latest_updates_screen.dart';
import 'package:unity/widgets/activities_bottom_sheet.dart';
import 'package:intl/intl.dart';
import 'package:unity/widgets/shared_app_bar.dart';

/// Displays past Leadership Interest form submissions (from API or local history).
class LeadershipFormHistoryScreen extends StatefulWidget {
  const LeadershipFormHistoryScreen({super.key});

  @override
  State<LeadershipFormHistoryScreen> createState() =>
      _LeadershipFormHistoryScreenState();
}

class _LeadershipFormHistoryScreenState
    extends State<LeadershipFormHistoryScreen> {
  List<Map<String, dynamic>> _submissions = [];
  bool _loading = true;
  String? _loadError;

  final ApiService _apiService = ApiService();

  @override
  void initState() {
    super.initState();
    _loadHistory();
  }

  /// Fetches history from API first; falls back to local storage on failure.
  Future<void> _loadHistory() async {
    setState(() {
      _loading = true;
      _loadError = null;
    });
    try {
      final response = await _apiService.get('/forms/leader-interest/my');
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
    final list = await LeaderFormHistoryStorage.getSubmissions();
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
    final applying = s['applying_for']?.toString() ?? '';
    if (applying == 'referring_friend') {
      final name = s['referred_name']?.toString() ?? '—';
      return 'Referring: $name';
    }
    final roles = s['leadership_roles'];
    final roleCode = roles is List && roles.isNotEmpty
        ? roles.first.toString()
        : s['leadership_roles']?.toString();
    final roleLabel = roleCode != null && roleCode.isNotEmpty
        ? (_roleLabels[roleCode] ?? roleCode)
        : '—';
    final city = s['contribute_city']?.toString() ?? '';
    if (city.isNotEmpty) return '$roleLabel • $city';
    return roleLabel;
  }

  static final Map<String, String> _roleLabels = {
    'DED': 'District Executive Director (DED)',
    'ID': 'Industry Director (ID)',
    'CF': 'Circle Founder (CF)',
    'CD': 'Circle Director (CD)',
    'CC': 'Circle Chair / Vice Chair / Secretary',
    'RSL': 'Regional / State Leadership',
    'GLT': 'Global Leadership Team',
  };

  static final Map<String, String> _excitementLabels = {
    'building_people': 'Building people & community',
    'business_collaboration': 'Business collaboration',
    'leadership_growth': 'Leadership growth',
    'visibility_recognition': 'Visibility & recognition',
  };

  static final Map<String, String> _ownershipLabels = {
    'yes': 'Yes',
    'yes_with_guidance': 'Yes, with guidance',
    'not_sure': 'Not sure yet',
  };

  static final Map<String, String> _timeCommitmentLabels = {
    '4_6_hours': '4–6 hours',
    '6_10_hours': '6–10 hours',
    '10_plus_hours': '10+ hours',
  };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColor.backgroundLight,
      appBar: SharedAppBar(
        
        title: Text(
          'Past leadership forms',
        ),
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
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(builder: (context) => const HomeScreen()),
              );
              break;
            case 1:
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(
                  builder: (context) => const MyConnectionsScreen(),
                ),
              );
              break;
            case 2:
              showActivitiesBottomSheet(context);
              break;
            case 3:
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(
                  builder: (context) => const MyActivityScreen(),
                ),
              );
              break;
            case 4:
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(
                  builder: (context) => const LatestUpdatesScreen(),
                ),
              );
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
                Icons.history_rounded,
                size: 48,
                color: AppColor.primary.withValues(alpha: 0.8),
              ),
            ),
            const SizedBox(height: 24),
            Text(
              'No past submissions',
              style: AppTypography.title.withColor(AppColor.textHeading),
            ),
            const SizedBox(height: 10),
            Text(
              'Forms you submit from the Leadership Interest screen will appear here.',
              textAlign: TextAlign.center,
              style: AppTypography.body.withColor(AppColor.textSecondary),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSubmissionCard(Map<String, dynamic> s) {
    final applied = s['applying_for']?.toString() ?? '';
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
                    applied == 'referring_friend'
                        ? Icons.person_add_rounded
                        : Icons.leaderboard_rounded,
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
                        style: AppTypography.cardTitle.withColor(
                          AppColor.textHeading,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        _formatDate(submittedAt),
                        style: AppTypography.caption.withColor(
                          AppColor.textSecondary,
                        ),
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
    final applied = s['applying_for']?.toString() ?? '';
    final submittedAt =
        s['submitted_at']?.toString() ?? s['created_at']?.toString();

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
                        'Form details',
                        style: AppTypography.headingMedium.withColor(
                          AppColor.textHeading,
                        ),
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
                      _detailRow(
                        'Applying for',
                        applied == 'referring_friend'
                            ? 'Referring a friend'
                            : 'Myself',
                      ),
                      if (applied == 'referring_friend') ...[
                        _detailRow(
                          'Referred name',
                          s['referred_name']?.toString() ?? '—',
                        ),
                        _detailRow(
                          'Referred mobile',
                          s['referred_mobile']?.toString() ?? '—',
                        ),
                      ] else ...[
                        _detailSectionLabel('Your response'),
                        _detailRow(
                          'Leadership roles',
                          _formatLeadershipRoles(s['leadership_roles']),
                        ),
                        _detailRow(
                          'City / region',
                          s['contribute_city']?.toString() ?? '—',
                        ),
                        _detailRow(
                          'Primary domain',
                          s['primary_domain']?.toString() ?? '—',
                        ),
                        _detailRow(
                          'Why interested',
                          s['why_interested']?.toString() ?? '—',
                        ),
                        _detailRow(
                          'Excitement',
                          _excitementLabels[s['excitement']?.toString()] ??
                              s['excitement']?.toString() ??
                              '—',
                        ),
                        _detailRow(
                          'Ownership',
                          _ownershipLabels[s['ownership']?.toString()] ??
                              s['ownership']?.toString() ??
                              '—',
                        ),
                        _detailRow(
                          'Time commitment',
                          _timeCommitmentLabels[s['time_commitment']
                                  ?.toString()] ??
                              s['time_commitment']?.toString() ??
                              '—',
                        ),
                        _detailRow(
                          'Has led before',
                          _formatBool(s['has_led_before']),
                        ),
                        if ((s['message']?.toString() ?? '').isNotEmpty) ...[
                          _detailSectionLabel('Message'),
                          _detailRow(
                            '',
                            s['message']!.toString(),
                            isMessage: true,
                          ),
                        ],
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
        style: AppTypography.label.withColor(AppColor.primary),
      ),
    );
  }

  String _formatLeadershipRoles(dynamic roles) {
    if (roles == null) return '—';
    if (roles is List) {
      if (roles.isEmpty) return '—';
      return roles
          .map((r) => _roleLabels[r?.toString()] ?? r?.toString() ?? '')
          .where((s) => s.isNotEmpty)
          .join(', ');
    }
    return _roleLabels[roles.toString()] ?? roles.toString();
  }

  String _formatBool(dynamic value) {
    if (value == null) return '—';
    if (value is bool) return value ? 'Yes' : 'No';
    final s = value.toString().toLowerCase();
    if (s == 'true' || s == '1') return 'Yes';
    if (s == 'false' || s == '0') return 'No';
    return value.toString();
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
                style: AppTypography.labelMedium.withColor(
                  AppColor.textSecondary,
                ),
              ),
            ),
          Text(
            value.isEmpty ? '—' : value,
            style: isMessage
                ? AppTypography.cardTitle.withColor(AppColor.textPrimary)
                : (isEmpty
                      ? AppTypography.body.withColor(AppColor.textTertiary)
                      : AppTypography.body.withColor(AppColor.textPrimary)),
          ),
        ],
      ),
    );
  }
}
