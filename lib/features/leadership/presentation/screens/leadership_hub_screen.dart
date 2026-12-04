import 'package:flutter/material.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/theme/app_color.dart';
import '../../../../core/widgets/app_common_bar.dart';
import '../../../../core/widgets/app_error_view.dart';
import '../../data/models/leadership_models.dart';
import '../../data/repositories/leadership_repository.dart';
import '../widgets/leadership_vote_sheet.dart';

class LeadershipHubScreen extends StatefulWidget {
  final String? campaignId;

  const LeadershipHubScreen({super.key, this.campaignId});

  @override
  State<LeadershipHubScreen> createState() => _LeadershipHubScreenState();
}

class _LeadershipHubScreenState extends State<LeadershipHubScreen> {
  final _repo = LeadershipRepository();
  bool _loading = true;
  String? _error;
  LeadershipFeedData _feed = const LeadershipFeedData();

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
      final data = await _repo.fetchAppFeed(campaignId: widget.campaignId);
      if (mounted) setState(() => _feed = data);
    } catch (e) {
      if (mounted)
        setState(() => _error = 'Unable to load Leadership Selection feed.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _onMyNominationTap(LeadershipNominationModel item) {
    if (item.isApproved) {
      Navigator.of(context).pushNamed(
        AppRoutes.leadershipTracker,
        arguments: {'nominationId': item.id},
      );
      return;
    }
    final isRejected = item.status.toLowerCase() == 'rejected';
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(isRejected ? 'Nomination Rejected' : 'Nomination Status'),
        content: Text(
          isRejected
              ? (item.rejectionReason.isNotEmpty
                    ? 'Application ${item.applicationNumber} was rejected.\n\nReason: ${item.rejectionReason}'
                    : 'Application ${item.applicationNumber} was rejected.')
              : 'Application ${item.applicationNumber} is currently "${item.status.toUpperCase()}". '
                    'Once approved by the admin, your creative and live vote tracker will unlock here.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final titleColor = isDark
        ? AppColor.darkTextPrimary
        : AppColor.lightTextPrimary;
    final bodyColor = isDark
        ? AppColor.darkTextSecondary
        : AppColor.lightTextSecondary;

    return Scaffold(
      appBar: AppCommonBar(
        title: 'Leadership Opportunities',
        showBack: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.history_rounded),
            tooltip: 'Leadership History',
            onPressed: () => Navigator.of(
              context,
            ).pushNamed(AppRoutes.leadershipWinnerHistory),
          ),
        ],
      ),
      floatingActionButton:
          _feed.myNominations.any(
            (n) =>
                !const {'winner', 'rejected'}.contains(n.status.toLowerCase()),
          )
          ? null
          : FloatingActionButton.extended(
              onPressed: () async {
                final campaignId = _feed.campaigns.isNotEmpty
                    ? _feed.campaigns.first.id
                    : null;
                final created = await Navigator.of(context).pushNamed(
                  AppRoutes.leadershipNominationForm,
                  arguments: {'campaignId': campaignId},
                );
                if (created == true) _load();
              },
              backgroundColor: AppColor.primaryBlue,
              foregroundColor: Colors.white,
              icon: const Icon(Icons.how_to_vote_outlined),
              label: const Text('Apply / Nominate'),
            ),
      body: SafeArea(
        top: false,
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : _error != null
            ? AppErrorView(
                title: 'Unable to Load',
                message: _error!,
                onRetry: _load,
              )
            : RefreshIndicator(
                onRefresh: _load,
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 90),
                  children: [
                    if (_feed.myNominations.isNotEmpty) ...[
                      Text(
                        'My Nominations',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: titleColor,
                        ),
                      ),
                      const SizedBox(height: 10),
                      ..._feed.myNominations.map(
                        (n) => _buildMyNominationCard(
                          n,
                          isDark,
                          titleColor,
                          bodyColor,
                        ),
                      ),
                      const SizedBox(height: 18),
                    ],
                    Text(
                      'All Nominees',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: titleColor,
                      ),
                    ),
                    const SizedBox(height: 10),
                    if (_feed.approvedNominations.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 28),
                        child: Center(
                          child: Text(
                            'No nominees yet.',
                            style: TextStyle(fontSize: 13.5, color: bodyColor),
                          ),
                        ),
                      )
                    else
                      ..._feed.approvedNominations.map(
                        (c) => _buildCandidateCard(
                          c,
                          isDark,
                          titleColor,
                          bodyColor,
                        ),
                      ),
                  ],
                ),
              ),
      ),
    );
  }

  Widget _buildMyNominationCard(
    LeadershipNominationModel n,
    bool isDark,
    Color titleColor,
    Color bodyColor,
  ) {
    final isRejected = n.status.toLowerCase() == 'rejected';
    final statusColor = n.isApproved
        ? Colors.green
        : (isRejected ? Colors.red : Colors.orange);
    return InkWell(
      onTap: () => _onMyNominationTap(n),
      borderRadius: BorderRadius.circular(14),
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: isDark ? AppColor.darkSurface : Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: AppColor.primaryBlue.withValues(alpha: 0.55),
            width: 1.2,
          ),
          boxShadow: [
            BoxShadow(
              color: AppColor.primaryBlue.withValues(alpha: 0.08),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        n.appliedRoleName.isNotEmpty
                            ? n.appliedRoleName
                            : n.fullName,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: titleColor,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${n.applicationNumber}${n.scopeName.isNotEmpty ? ' • ${n.scopeName}' : ''}',
                        style: TextStyle(fontSize: 12.5, color: bodyColor),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    n.status.toUpperCase(),
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: statusColor,
                    ),
                  ),
                ),
              ],
            ),
            if (n.isApproved) ...[
              const SizedBox(height: 10),
              const Row(
                children: [
                  Icon(
                    Icons.insights_rounded,
                    size: 15,
                    color: AppColor.primaryBlue,
                  ),
                  SizedBox(width: 6),
                  Text(
                    'Tap to view creative & live votes →',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColor.primaryBlue,
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildCandidateCard(
    LeadershipNominationModel c,
    bool isDark,
    Color titleColor,
    Color bodyColor,
  ) {
    return InkWell(
      onTap: c.hasVoted
          ? () {
              showDialog(
                context: context,
                builder: (ctx) => AlertDialog(
                  title: const Text('Vote Already Cast'),
                  content: Text(
                    'You have already voted for ${c.fullName}. 1 peer = 1 Vote per nominee.',
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.of(ctx).pop(),
                      child: const Text('OK'),
                    ),
                  ],
                ),
              );
            }
          : () => LeadershipVoteSheet.show(
              context,
              candidate: c,
              repository: _repo,
              onVoted: () {
                setState(() {
                  final idx = _feed.approvedNominations.indexWhere(
                    (e) => e.id == c.id,
                  );
                  if (idx != -1) {
                    final updated = List<LeadershipNominationModel>.from(
                      _feed.approvedNominations,
                    );
                    updated[idx] = c.copyWith(
                      hasVoted: true,
                      votesCount: c.votesCount + 1,
                    );
                    _feed = LeadershipFeedData(
                      linkMode: _feed.linkMode,
                      myNominations: _feed.myNominations,
                      approvedNominations: updated,
                      campaigns: _feed.campaigns,
                    );
                  }
                });
              },
            ),
      borderRadius: BorderRadius.circular(14),
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: isDark ? AppColor.darkSurface : Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isDark ? AppColor.darkBorder : AppColor.lightBorder,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.18 : 0.04),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Row(
          children: [
            GestureDetector(
              onTap: c.userId.isNotEmpty
                  ? () => Navigator.of(
                      context,
                    ).pushNamed(AppRoutes.peerProfile, arguments: c.userId)
                  : null,
              child: Container(
                padding: const EdgeInsets.all(2),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: AppColor.primaryBlue.withValues(alpha: 0.35),
                    width: 1.5,
                  ),
                ),
                child: CircleAvatar(
                  radius: 20,
                  backgroundImage: c.photoUrl.isNotEmpty
                      ? NetworkImage(c.photoUrl)
                      : null,
                  child: c.photoUrl.isEmpty
                      ? Text(
                          c.fullName.isNotEmpty ? c.fullName[0] : 'P',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        )
                      : null,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    c.fullName,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: titleColor,
                    ),
                  ),
                  if (c.appliedRoleName.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: AppColor.primaryBlue.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        c.appliedRoleName,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: AppColor.primaryBlue,
                        ),
                      ),
                    ),
                  ],
                  if (c.designation.isNotEmpty || c.company.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      [
                        c.designation,
                        c.company,
                      ].where((s) => s.isNotEmpty).join(' • '),
                      style: TextStyle(fontSize: 12, color: bodyColor),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                  if (c.category.isNotEmpty || c.impactScore > 0) ...[
                    const SizedBox(height: 4),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        if (c.category.isNotEmpty)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: isDark
                                  ? AppColor.darkSurfaceSubtle
                                  : const Color(0xFFF1F5F9),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              c.category,
                              style: TextStyle(fontSize: 11, color: bodyColor),
                            ),
                          ),
                        if (c.impactScore > 0)
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.bolt_rounded,
                                size: 13,
                                color: Colors.amber,
                              ),
                              Text(
                                'Impact ${c.impactScore}',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                  color: bodyColor,
                                ),
                              ),
                            ],
                          ),
                      ],
                    ),
                  ],
                  if (c.scopeName.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        Icon(
                          Icons.location_on_outlined,
                          size: 13,
                          color: bodyColor,
                        ),
                        const SizedBox(width: 3),
                        Expanded(
                          child: Text(
                            c.scopeName,
                            style: TextStyle(fontSize: 11.5, color: bodyColor),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
              decoration: BoxDecoration(
                gradient: c.hasVoted ? null : AppColor.brandGradient,
                color: c.hasVoted ? Colors.green.withValues(alpha: 0.14) : null,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                c.hasVoted ? 'Voted ✓' : 'Vote',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: c.hasVoted ? Colors.green : Colors.white,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
