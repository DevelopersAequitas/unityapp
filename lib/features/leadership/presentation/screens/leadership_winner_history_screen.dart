import 'package:flutter/material.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/theme/app_color.dart';
import '../../../../core/widgets/app_common_bar.dart';
import '../../../../core/widgets/app_error_view.dart';
import '../../data/models/leadership_models.dart';
import '../../data/repositories/leadership_repository.dart';

class LeadershipWinnerHistoryScreen extends StatefulWidget {
  const LeadershipWinnerHistoryScreen({super.key});

  @override
  State<LeadershipWinnerHistoryScreen> createState() =>
      _LeadershipWinnerHistoryScreenState();
}

class _LeadershipWinnerHistoryScreenState
    extends State<LeadershipWinnerHistoryScreen> {
  final _repo = LeadershipRepository();
  bool _loading = true;
  String? _error;
  List<LeadershipWinnerHistoryItem> _items = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final list = await _repo.fetchWinnersHistory();
      if (mounted) setState(() => _items = list);
    } catch (e) {
      if (mounted) setState(() => _error = 'Unable to load leadership history.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  String _formatDate(String raw) {
    final dt = DateTime.tryParse(raw)?.toLocal();
    if (dt == null) return raw;
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    final day = dt.day.toString().padLeft(2, '0');
    return '$day ${months[dt.month - 1]} ${dt.year}';
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final titleColor = isDark ? AppColor.darkTextPrimary : AppColor.lightTextPrimary;
    final bodyColor = isDark ? AppColor.darkTextSecondary : AppColor.lightTextSecondary;

    return Scaffold(
      appBar: const AppCommonBar(title: 'Leadership History', showBack: true),
      body: SafeArea(
        top: false,
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : _error != null
                ? AppErrorView(
                    title: 'History Unavailable',
                    message: _error!,
                    onRetry: _load,
                  )
                : _items.isEmpty
                    ? Center(
                        child: Text(
                          'No leadership history found.',
                          style: TextStyle(fontSize: 14, color: bodyColor),
                        ),
                      )
                    : RefreshIndicator(
                        onRefresh: _load,
                        child: ListView.builder(
                          padding: EdgeInsets.fromLTRB(
                            16,
                            12,
                            16,
                            MediaQuery.paddingOf(context).bottom + 20,
                          ),
                          itemCount: _items.length,
                          itemBuilder: (_, i) {
                            final w = _items[i];
                            final isRejected = w.status.toLowerCase() == 'rejected';
                            final statusColor = isRejected ? Colors.red : Colors.green;
                            return InkWell(
                              onTap: w.nominationId.isNotEmpty
                                  ? () => Navigator.of(context).pushNamed(
                                        AppRoutes.leadershipTracker,
                                        arguments: {'nominationId': w.nominationId},
                                      )
                                  : null,
                              borderRadius: BorderRadius.circular(16),
                              child: Container(
                                margin: const EdgeInsets.only(bottom: 12),
                                padding: const EdgeInsets.all(14),
                                decoration: BoxDecoration(
                                  color: isDark ? AppColor.darkSurface : Colors.white,
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(
                                    color: isDark ? AppColor.darkBorder : AppColor.lightBorder,
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    GestureDetector(
                                      onTap: w.userId.isNotEmpty
                                          ? () => Navigator.of(context).pushNamed(
                                                AppRoutes.peerProfile,
                                                arguments: w.userId,
                                              )
                                          : null,
                                      child: CircleAvatar(
                                        radius: 24,
                                        backgroundImage: w.profilePhotoUrl.isNotEmpty
                                            ? NetworkImage(w.profilePhotoUrl)
                                            : null,
                                        child: w.profilePhotoUrl.isEmpty
                                            ? Text(
                                                w.candidateName.isNotEmpty
                                                    ? w.candidateName[0].toUpperCase()
                                                    : 'L',
                                              )
                                            : null,
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            w.candidateName,
                                            style: TextStyle(
                                              fontSize: 15,
                                              fontWeight: FontWeight.w700,
                                              color: titleColor,
                                            ),
                                          ),
                                          if (w.appliedRoleName.isNotEmpty)
                                            Text(
                                              w.appliedRoleName,
                                              style: const TextStyle(
                                                fontSize: 12.5,
                                                fontWeight: FontWeight.w600,
                                                color: AppColor.primaryBlue,
                                              ),
                                            ),
                                          if (w.designation.isNotEmpty || w.businessName.isNotEmpty)
                                            Text(
                                              [w.designation, w.businessName]
                                                  .where((s) => s.isNotEmpty)
                                                  .join(' • '),
                                              style: TextStyle(
                                                fontSize: 12,
                                                color: bodyColor,
                                              ),
                                            ),
                                          if (w.scopeName.isNotEmpty)
                                            Text(
                                              w.scopeName,
                                              style: TextStyle(
                                                fontSize: 12,
                                                color: bodyColor,
                                              ),
                                            ),
                                          if (w.remarks.isNotEmpty)
                                            Container(
                                              margin: const EdgeInsets.only(top: 6),
                                              padding: const EdgeInsets.symmetric(
                                                horizontal: 8,
                                                vertical: 5,
                                              ),
                                              decoration: BoxDecoration(
                                                color: statusColor.withValues(alpha: 0.08),
                                                borderRadius: BorderRadius.circular(8),
                                              ),
                                              child: Text(
                                                'Reason: ${w.remarks}',
                                                style: TextStyle(
                                                  fontSize: 12,
                                                  fontWeight: FontWeight.w500,
                                                  color: titleColor,
                                                ),
                                              ),
                                            ),
                                        ],
                                      ),
                                    ),
                                    Column(
                                      crossAxisAlignment: CrossAxisAlignment.end,
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 3,
                                          ),
                                          decoration: BoxDecoration(
                                            color: statusColor.withValues(alpha: 0.14),
                                            borderRadius: BorderRadius.circular(20),
                                          ),
                                          child: Text(
                                            w.status.toUpperCase(),
                                            style: TextStyle(
                                              fontSize: 10.5,
                                              fontWeight: FontWeight.w700,
                                              color: statusColor,
                                            ),
                                          ),
                                        ),
                                        if (w.declaredAt.isNotEmpty) ...[
                                          const SizedBox(height: 6),
                                          Text(
                                            _formatDate(w.declaredAt),
                                            style: TextStyle(
                                              fontSize: 11.5,
                                              fontWeight: FontWeight.w500,
                                              color: bodyColor,
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                      ),
      ),
    );
  }
}
