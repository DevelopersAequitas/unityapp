import 'dart:io';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../../../../core/network/dio_client.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/theme/app_color.dart';
import '../../../../core/widgets/app_common_bar.dart';
import '../../../../core/widgets/app_error_view.dart';
import '../../data/models/leadership_models.dart';
import '../../data/repositories/leadership_repository.dart';

class LeadershipNominationTrackerScreen extends StatefulWidget {
  final String nominationId;

  const LeadershipNominationTrackerScreen({
    super.key,
    required this.nominationId,
  });

  @override
  State<LeadershipNominationTrackerScreen> createState() =>
      _LeadershipNominationTrackerScreenState();
}

class _LeadershipNominationTrackerScreenState
    extends State<LeadershipNominationTrackerScreen> {
  final _repo = LeadershipRepository();
  bool _loading = true;
  String? _error;
  LeadershipTrackerData? _data;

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
      final res = await _repo.fetchNominationTracker(widget.nominationId);
      if (mounted) setState(() => _data = res);
    } catch (e) {
      if (mounted) {
        setState(() => _error = 'Unable to load nomination tracker.\n($e)');
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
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
      appBar: const AppCommonBar(
        title: 'My Nomination Tracker',
        showBack: true,
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null || _data == null
          ? AppErrorView(
              title: 'Tracker Unavailable',
              message: _error ?? 'Please try again.',
              onRetry: _load,
            )
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                padding: EdgeInsets.fromLTRB(
                  16,
                  16,
                  16,
                  MediaQuery.paddingOf(context).bottom + 24,
                ),
                children: [
                  _buildHeaderCard(_data!, isDark, titleColor, bodyColor),
                  if (_data!.nomination.creativeUrl.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: Image.network(
                        _data!.nomination.creativeUrl,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                      ),
                    ),
                    const SizedBox(height: 10),
                    OutlinedButton.icon(
                      onPressed: () => _shareCreative(_data!.nomination),
                      icon: const Icon(Icons.share_outlined),
                      label: const Text('Share / Download Creative'),
                    ),
                  ],
                  if (!_data!.nomination.form2Submitted) ...[
                    const SizedBox(height: 12),
                    ElevatedButton.icon(
                      onPressed: () async {
                        await Navigator.of(context).pushNamed(
                          AppRoutes.leadershipForm2,
                          arguments: {'nominationId': _data!.nomination.id},
                        );
                        _load();
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColor.primaryBlue,
                        foregroundColor: Colors.white,
                        minimumSize: const Size.fromHeight(46),
                      ),
                      icon: const Icon(Icons.assignment_outlined),
                      label: const Text('Complete Form 2 (Jury Evaluation)'),
                    ),
                  ],
                  const SizedBox(height: 20),
                  Text(
                    'Voters (${_data!.totalVotes})',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: titleColor,
                    ),
                  ),
                  const SizedBox(height: 10),
                  if (_data!.voters.isEmpty)
                    Text(
                      'No votes recorded yet. Share your creative to gather support!',
                      style: TextStyle(fontSize: 13, color: bodyColor),
                    )
                  else
                    ..._data!.voters.map(
                      (v) => Card(
                        margin: const EdgeInsets.only(bottom: 10),
                        child: ListTile(
                          onTap: v.voterUserId.isNotEmpty
                              ? () => Navigator.of(context).pushNamed(
                                  AppRoutes.peerProfile,
                                  arguments: v.voterUserId,
                                )
                              : null,
                          leading: CircleAvatar(
                            radius: 20,
                            backgroundImage: v.voterPhotoUrl.isNotEmpty
                                ? NetworkImage(v.voterPhotoUrl)
                                : null,
                            child: v.voterPhotoUrl.isEmpty
                                ? Text(
                                    v.voterName.isNotEmpty
                                        ? v.voterName[0].toUpperCase()
                                        : 'M',
                                  )
                                : null,
                          ),
                          title: Text(
                            v.voterName,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (v.voterCompany.isNotEmpty ||
                                  v.voterCity.isNotEmpty)
                                Text(
                                  [
                                    v.voterCompany,
                                    v.voterCity,
                                  ].where((s) => s.isNotEmpty).join(' • '),
                                ),
                              if (v.supportReason.isNotEmpty)
                                Padding(
                                  padding: const EdgeInsets.only(top: 4),
                                  child: Text('"${v.supportReason}"'),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
    );
  }

  Future<void> _shareCreative(LeadershipNominationModel nom) async {
    final url = nom.creativeDownloadUrl.isNotEmpty
        ? nom.creativeDownloadUrl
        : nom.creativeUrl;
    final link = nom.votingLink.isNotEmpty ? nom.votingLink : url;
    final roleAndScope = nom.scopeName.isNotEmpty
        ? '${nom.appliedRoleName} – ${nom.scopeName}'
        : nom.appliedRoleName;
    final msg =
        'Namaste,\n\n'
        'I am ${nom.fullName}, shortlisted for $roleAndScope at Peers Global. '
        'I want to lead and impact the lives of entrepreneurs like you.\n\n'
        'This role is earned through Community Voting and Jury evaluation.\n'
        'Kindly submit your vote here:\n'
        '$link\n\n'
        'Thank you for your trust and support.';
    try {
      final dir = await getTemporaryDirectory();
      final filePath = '${dir.path}/leadership_creative_${nom.id}.png';
      await DioClient().dio.download(url, filePath);
      if (File(filePath).existsSync()) {
        await Share.shareXFiles([XFile(filePath)], text: msg);
        return;
      }
    } catch (_) {}
    await Share.share(msg);
  }

  Widget _buildHeaderCard(
    LeadershipTrackerData data,
    bool isDark,
    Color titleColor,
    Color bodyColor,
  ) {
    final n = data.nomination;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? AppColor.darkSurface : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColor.primaryBlue.withValues(alpha: 0.35)),
        boxShadow: [
          BoxShadow(
            color: AppColor.primaryBlue.withValues(alpha: 0.06),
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
              Container(
                padding: const EdgeInsets.all(2),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: AppColor.primaryBlue.withValues(alpha: 0.4),
                    width: 1.5,
                  ),
                ),
                child: CircleAvatar(
                  radius: 28,
                  backgroundImage: n.photoUrl.isNotEmpty
                      ? NetworkImage(n.photoUrl)
                      : null,
                  child: n.photoUrl.isEmpty
                      ? Text(
                          n.fullName.isNotEmpty
                              ? n.fullName[0].toUpperCase()
                              : 'P',
                          style: const TextStyle(fontWeight: FontWeight.w700),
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
                      n.fullName,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: titleColor,
                      ),
                    ),
                    if (n.designation.isNotEmpty || n.company.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        [
                          n.designation,
                          n.company,
                        ].where((s) => s.isNotEmpty).join(' • '),
                        style: TextStyle(fontSize: 12.5, color: bodyColor),
                      ),
                    ],
                    if (n.scopeName.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Row(
                        children: [
                          Icon(
                            Icons.location_on_outlined,
                            size: 13,
                            color: bodyColor,
                          ),
                          const SizedBox(width: 3),
                          Text(
                            n.scopeName,
                            style: TextStyle(fontSize: 12, color: bodyColor),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (n.appliedRoleName.isNotEmpty)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
              decoration: BoxDecoration(
                color: AppColor.primaryBlue.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                '${n.appliedRoleName}${n.scopeName.isNotEmpty ? ' • ${n.scopeName}' : ''}',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColor.primaryBlue,
                ),
              ),
            ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'App No: ${n.applicationNumber}',
                style: TextStyle(fontSize: 12.5, color: bodyColor),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  gradient: AppColor.brandGradient,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '${data.totalVotes} Votes',
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
