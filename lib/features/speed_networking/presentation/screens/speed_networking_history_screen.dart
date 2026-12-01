import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../../../../core/di/app_dependencies.dart';
import '../../../../core/theme/app_color.dart';
import '../../../../core/utils/app_date_formatter.dart';
import '../../../../core/widgets/app_common_bar.dart';
import '../../../../core/widgets/app_error_view.dart';
import '../../../../core/widgets/app_gradient_background.dart';
import '../../../../core/widgets/responsive_container.dart';
import '../../domain/entities/peer_profile_entity.dart';
import '../widgets/speed_networking_completed_view.dart';
import '../bloc/speed_networking_history_cubit.dart';
import '../bloc/speed_networking_history_state.dart';
import '../utils/speed_networking_history_metrics.dart';

class SpeedNetworkingHistoryScreen extends StatefulWidget {
  const SpeedNetworkingHistoryScreen({super.key});

  @override
  State<SpeedNetworkingHistoryScreen> createState() =>
      _SpeedNetworkingHistoryScreenState();
}

class _SpeedNetworkingHistoryScreenState
    extends State<SpeedNetworkingHistoryScreen> {
  late final SpeedNetworkingHistoryCubit _cubit;

  @override
  void initState() {
    super.initState();
    _cubit = SpeedNetworkingHistoryCubit(
      getHistory: AppDependencies.instance.getSpeedNetworkingHistoryUseCase,
      getSummary: AppDependencies.instance.getSpeedNetworkingSummaryUseCase,
    )..load();
  }

  @override
  void dispose() {
    _cubit.close();
    super.dispose();
  }

  /// Loads the next page when the list is scrolled near its end, or when the
  /// loaded sessions do not fill the screen yet.
  bool _onScroll(ScrollMetrics metrics) {
    if (metrics.axis == Axis.vertical && metrics.extentAfter < 400) {
      _cubit.loadMore();
    }
    return false;
  }

  int _parseInt(dynamic value) {
    if (value == null) return 0;
    if (value is num) return value.toInt();
    return int.tryParse(value.toString()) ?? 0;
  }

  String _formatNumber(int number) {
    return number.toString().replaceAllMapped(
      RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
      (Match m) => '${m[1]},',
    );
  }

  int _extractMeetsCount(Map<String, dynamic> item) =>
      SpeedNetworkingHistoryMetrics.meetsCount(item);

  int _extractCoins(Map<String, dynamic> item) =>
      SpeedNetworkingHistoryMetrics.coins(item);

  int _extractImpact(Map<String, dynamic> item) =>
      SpeedNetworkingHistoryMetrics.impact(item);

  String _formatDate(String iso) {
    final dt =
        AppDateFormatter.parseEventDateTime(iso) ??
        AppDateFormatter.parseUtc(iso);
    if (dt == null) return '';
    final months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    final month = months[dt.month - 1];
    final hour = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
    final minute = dt.minute.toString().padLeft(2, '0');
    final ampm = dt.hour >= 12 ? 'PM' : 'AM';
    return '$month ${dt.day}, ${dt.year} • $hour:$minute $ampm';
  }

  Future<void> _openEventSummary(Map<String, dynamic> item) async {
    final summary = item['summary'] is Map<String, dynamic>
        ? item['summary'] as Map<String, dynamic>
        : (item['summary'] is Map
              ? Map<String, dynamic>.from(item['summary'] as Map)
              : <String, dynamic>{});
    final eventMap = item['event'] is Map
        ? Map<String, dynamic>.from(item['event'] as Map)
        : null;

    final rawPeers =
        summary['interacted_peers'] ??
        summary['peers_met'] ??
        summary['peers'] ??
        item['interacted_peers'] ??
        item['peers_met'] ??
        item['peers'];

    final List<PeerProfileEntity> peers = [];
    const skippedStatuses = {
      'skip',
      'skipped',
      'declined',
      'rejected',
      'blocked',
      'cancelled',
      'preview',
      'waiting',
      'timeout',
      'expired',
    };
    if (rawPeers is List) {
      for (final p in rawPeers) {
        if (p is Map) {
          final pMap = Map<String, dynamic>.from(p);
          final statusVals = [
            pMap['status'],
            pMap['match_status'],
            pMap['action'],
            pMap['my_decision'],
            pMap['peer_decision'],
          ].map((v) => (v ?? '').toString().toLowerCase().trim());
          if (statusVals.any(skippedStatuses.contains) ||
              pMap['both_accepted'] == false ||
              pMap['connected'] == false) {
            continue;
          }
          final rawImpact =
              pMap['life_impacted_count'] ??
              pMap['total_life_impact'] ??
              pMap['impact_score'] ??
              pMap['life_impact_score'] ??
              pMap['life_impact'] ??
              pMap['impact'] ??
              pMap['impact_count'] ??
              pMap['impacts_count'];
          peers.add(
            PeerProfileEntity(
              id: pMap['id']?.toString() ?? '',
              name:
                  pMap['name']?.toString() ??
                  pMap['display_name']?.toString() ??
                  'Peer',
              designation: pMap['designation']?.toString() ?? '',
              company:
                  pMap['company']?.toString() ??
                  pMap['company_name']?.toString() ??
                  '',
              avatarUrl:
                  pMap['avatar_url']?.toString() ??
                  pMap['profile_photo_url']?.toString() ??
                  '',
              city: pMap['city']?.toString() ?? '',
              bio: pMap['bio']?.toString() ?? '',
              industry:
                  pMap['industry']?.toString() ??
                  pMap['category']?.toString() ??
                  '',
              skills: (pMap['skills'] is List)
                  ? (pMap['skills'] as List).map((e) => e.toString()).toList()
                  : const [],
              connectionStatus: pMap['connection_status']?.toString() ?? 'none',
              impactScore: _parseInt(rawImpact),
              creativeUrl: pMap['creative_url']?.toString(),
              p2pMeetingId: pMap['p2p_meeting_id']?.toString(),
              p2pLogged: pMap['p2p_logged'] == true,
              round: (pMap['round'] is num)
                  ? (pMap['round'] as num).toInt()
                  : 1,
              interactionDurationSeconds:
                  (pMap['interaction_duration_seconds'] is num)
                  ? (pMap['interaction_duration_seconds'] as num).toInt()
                  : 0,
              meetingNotes:
                  (pMap['meeting_notes'] ?? pMap['notes'] ?? pMap['remarks'])
                      ?.toString(),
              isFollowing:
                  pMap['is_following'] == true ||
                  pMap['is_following'] == 1 ||
                  pMap['is_following'] == '1' ||
                  pMap['following'] == true,
            ),
          );
        }
      }
    }

    final eventId =
        (item['event_id'] ??
                item['id'] ??
                item['_id'] ??
                eventMap?['id'] ??
                eventMap?['event_id'])
            ?.toString() ??
        '';
    final eventTitle =
        (item['title'] ??
                item['event_title'] ??
                eventMap?['title'] ??
                'Speed Networking')
            .toString();
    int? qualifyingPeersCount;
    int? lifeImpactEarned;
    int? coinsEarned;
    int? peersMetCount;
    String? serverMessage;

    if (eventId.isNotEmpty) {
      try {
        final summaryEntity = await AppDependencies.instance
            .getSpeedNetworkingSummaryUseCase(eventId)
            .timeout(const Duration(seconds: 8));
        if (summaryEntity.interactedPeers.isNotEmpty) {
          final mergedById = <String, PeerProfileEntity>{
            for (final p in peers)
              if (p.id.isNotEmpty) p.id: p,
          };
          for (final sp in summaryEntity.interactedPeers) {
            if (sp.id.isNotEmpty) {
              mergedById[sp.id] = sp;
            }
          }
          peers
            ..clear()
            ..addAll(mergedById.values);
        }
        qualifyingPeersCount = summaryEntity.qualifyingPeersCount;
        lifeImpactEarned = summaryEntity.lifeImpactEarned;
        coinsEarned = summaryEntity.coinsEarned;
        peersMetCount = summaryEntity.peersMetCount;
        if (summaryEntity.message.trim().isNotEmpty) {
          serverMessage = summaryEntity.message;
        }
      } catch (_) {}
    }

    final meetsCount = _extractMeetsCount(item);
    final roundsCompleted = peers.isNotEmpty ? peers.length : meetsCount;

    final message =
        serverMessage ??
        summary['message']?.toString() ??
        item['message']?.toString() ??
        'Past Speed Networking summary and connections made.';

    if (!mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => SpeedNetworkingCompletedView(
          eventId: eventId,
          eventTitle: eventTitle,
          message: message,
          roundsCompleted: roundsCompleted,
          interactedPeers: peers,
          qualifyingPeersCount: qualifyingPeersCount,
          lifeImpactEarned: lifeImpactEarned,
          coinsEarned: coinsEarned,
          peersMetCount: peersMetCount,
          onExit: () => Navigator.of(context).pop(),
        ),
      ),
    );
    if (mounted) {
      _cubit.load();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textPrimary = isDark
        ? AppColor.darkTextPrimary
        : AppColor.lightTextPrimary;
    final textSecondary = isDark
        ? AppColor.darkTextSecondary
        : AppColor.lightTextSecondary;

    return AppGradientBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppCommonBar(
          title: 'Speed Networking History',
          showBack: true,
          onBackTap: () => Navigator.of(context).pop(),
          showSearch: false,
          showFilter: false,
          showChat: false,
          showNotifications: false,
          showProfile: false,
        ),
        body: ResponsiveContainer(
          child:
              BlocBuilder<
                SpeedNetworkingHistoryCubit,
                SpeedNetworkingHistoryState
              >(
                bloc: _cubit,
                builder: (context, state) =>
                    _buildBody(state, isDark, textPrimary, textSecondary),
              ),
        ),
      ),
    );
  }

  Widget _buildBody(
    SpeedNetworkingHistoryState state,
    bool isDark,
    Color textPrimary,
    Color textSecondary,
  ) {
    final historyEvents = state.visibleItems;
    final waitingForMore = state.hasMore || state.isLoadingMore;
    if (state.status == SpeedNetworkingHistoryStatus.initial ||
        state.status == SpeedNetworkingHistoryStatus.loading ||
        (historyEvents.isEmpty && waitingForMore)) {
      return const Center(child: CircularProgressIndicator(strokeWidth: 2));
    }

    if (state.status == SpeedNetworkingHistoryStatus.failure) {
      return AppErrorView(
        title: 'Unable to Load History',
        message: 'Please check your connection and try again.',
        onRetry: _cubit.load,
        screenName: 'SpeedNetworkingHistory',
      );
    }

    if (historyEvents.isEmpty) {
      return Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 36),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColor.primaryBlue.withValues(alpha: 0.1),
                ),
                child: const Center(
                  child: Icon(
                    Icons.history_rounded,
                    color: AppColor.primaryBlue,
                    size: 40,
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Text(
                'No Past Collaborations Yet',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: textPrimary,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Completed Speed Networking events and the peers you met will appear here.',
                style: TextStyle(
                  fontSize: 14,
                  color: textSecondary,
                  height: 1.4,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      );
    }

    int totalPeers = 0;
    int totalImpact = 0;
    int totalCoins = 0;

    final serverTotals = state.totals;
    if (serverTotals != null) {
      totalPeers = serverTotals.peersMet;
      totalImpact = serverTotals.livesImpacted;
      totalCoins = serverTotals.coinsEarned;
    } else {
      // Fallback until the API returns totals: sum the sessions loaded so far.
      for (final item in historyEvents) {
        totalPeers += _extractMeetsCount(item);
        totalImpact += _extractImpact(item);
        totalCoins += _extractCoins(item);
      }
    }
    final sessionCount = serverTotals?.sessionsCount ?? historyEvents.length;

    return RefreshIndicator(
      onRefresh: _cubit.load,
      child: NotificationListener<ScrollMetricsNotification>(
        onNotification: (n) => _onScroll(n.metrics),
        child: NotificationListener<ScrollUpdateNotification>(
          onNotification: (n) => _onScroll(n.metrics),
          child: ListView(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
            children: [
              _buildTotalSummaryCard(
                isDark: isDark,
                textPrimary: textPrimary,
                textSecondary: textSecondary,
                totalPeers: totalPeers,
                totalImpact: totalImpact,
                totalCoins: totalCoins,
                sessionCount: sessionCount,
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Text(
                    'Past Collaborations',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: textPrimary,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: (isDark ? Colors.white : Colors.black).withValues(
                        alpha: 0.08,
                      ),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      '$sessionCount',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: textSecondary,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              ...historyEvents.map((item) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: _buildHistoryCard(
                    item,
                    isDark,
                    textPrimary,
                    textSecondary,
                    isSummaryLoading: state.isSummaryLoading(item),
                  ),
                );
              }),
              if (state.isLoadingMore)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 16),
                  child: Center(
                    child: SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTotalSummaryCard({
    required bool isDark,
    required Color textPrimary,
    required Color textSecondary,
    required int totalPeers,
    required int totalImpact,
    required int totalCoins,
    required int sessionCount,
  }) {
    final surface = isDark ? AppColor.darkSurface : AppColor.lightSurface;
    final border = isDark ? AppColor.darkBorder : AppColor.lightBorder;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.25 : 0.04),
            blurRadius: 12,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: AppColor.primaryBlue.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Center(
                  child: Icon(
                    Icons.history_outlined,
                    size: 18,
                    color: AppColor.primaryBlue,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Total Collaboration Impact',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w500,
                        color: textPrimary,
                      ),
                    ),
                    Text(
                      'All-time summary from past collaborations',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 11, color: textSecondary),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: AppColor.primaryBlue.withValues(
                    alpha: isDark ? 0.15 : 0.08,
                  ),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: AppColor.primaryBlue.withValues(
                      alpha: isDark ? 0.3 : 0.2,
                    ),
                  ),
                ),
                child: Text(
                  '$sessionCount ${sessionCount == 1 ? "Event" : "Events"}',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                    color: AppColor.primaryBlue,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
            decoration: BoxDecoration(
              color: isDark
                  ? Colors.white.withValues(alpha: 0.03)
                  : Colors.grey.withValues(alpha: 0.04),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: border.withValues(alpha: 0.5)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: _buildSummaryMetric(
                    icon: Icons.people_alt_rounded,
                    value: _formatNumber(totalPeers),
                    label: 'Peers Met',
                    color: AppColor.primaryBlue,
                    isDark: isDark,
                  ),
                ),
                Container(
                  width: 1,
                  height: 36,
                  color: border.withValues(alpha: 0.6),
                ),
                Expanded(
                  child: _buildSummaryMetric(
                    icon: Icons.favorite_rounded,
                    imageAsset: 'assets/icons-svg/life_impact_2d.svg',
                    value: '+$totalImpact',
                    label: 'Lives Impacted',
                    color: AppColor.primaryPink,
                    isDark: isDark,
                  ),
                ),
                Container(
                  width: 1,
                  height: 36,
                  color: border.withValues(alpha: 0.6),
                ),
                Expanded(
                  child: _buildSummaryMetric(
                    icon: Icons.monetization_on_rounded,
                    imageAsset: 'assets/images/coin.png',
                    value: '+${_formatNumber(totalCoins)}',
                    label: 'Coins Earned',
                    color: AppColor.warning,
                    isDark: isDark,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryMetric({
    required IconData icon,
    String? imageAsset,
    required String value,
    required String label,
    required Color color,
    required bool isDark,
  }) {
    final textPrimary = isDark
        ? AppColor.darkTextPrimary
        : AppColor.lightTextPrimary;
    final textSecondary = isDark
        ? AppColor.darkTextSecondary
        : AppColor.lightTextSecondary;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (imageAsset != null)
              imageAsset.endsWith('.svg')
                  ? SvgPicture.asset(
                      imageAsset,
                      width: 18,
                      height: 18,
                      fit: BoxFit.contain,
                    )
                  : Image.asset(
                      imageAsset,
                      width: 18,
                      height: 18,
                      fit: BoxFit.contain,
                    )
            else
              Icon(icon, size: 15, color: color),
            const SizedBox(width: 4),
            Text(
              value,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w500,
                color: textPrimary,
              ),
            ),
          ],
        ),
        const SizedBox(height: 3),
        Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w400,
            color: textSecondary,
          ),
        ),
      ],
    );
  }

  Widget _buildHistoryCard(
    Map<String, dynamic> item,
    bool isDark,
    Color textPrimary,
    Color textSecondary, {
    bool isSummaryLoading = false,
  }) {
    final eventMap = item['event'] is Map
        ? Map<String, dynamic>.from(item['event'] as Map)
        : null;
    final title =
        (item['title'] ??
                item['event_title'] ??
                eventMap?['title'] ??
                'Speed Networking')
            .toString();
    String extractDateStr(Map<String, dynamic> source) {
      for (final key in [
        'scheduled_start_time',
        'start_at',
        'actual_start_time',
        'started_at',
        'starts_at',
        'start_time',
        'start_datetime',
        'formatted_start_at',
        'ended_at',
        'created_at',
      ]) {
        final val = source[key]?.toString().trim();
        if (val != null && val.isNotEmpty && val != 'null') {
          return val;
        }
      }
      return '';
    }

    final rawDateStr = extractDateStr(item).isNotEmpty
        ? extractDateStr(item)
        : (eventMap != null ? extractDateStr(eventMap) : '');
    final date = _formatDate(rawDateStr);
    final meetsCount = _extractMeetsCount(item);
    final lifeImpact = _extractImpact(item);
    final formattedCoins = _formatNumber(_extractCoins(item));

    final surface = isDark ? AppColor.darkSurface : AppColor.lightSurface;
    final border = isDark ? AppColor.darkBorder : AppColor.lightBorder;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => _openEventSummary(item),
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: border),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.03),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: AppColor.success.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: const Text(
                      'COMPLETED',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w500,
                        color: AppColor.success,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
                  const Spacer(),
                  if (date.isNotEmpty)
                    Text(
                      date,
                      style: TextStyle(fontSize: 12, color: textSecondary),
                    ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                title,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                  color: textPrimary,
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  if (isSummaryLoading)
                    Expanded(
                      child: Row(
                        children: [
                          const SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(strokeWidth: 1.6),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'Loading summary…',
                            style: TextStyle(
                              fontSize: 12,
                              color: textSecondary,
                            ),
                          ),
                        ],
                      ),
                    )
                  else
                    Expanded(
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          _buildStatBadge(
                            icon: Icons.people_alt_rounded,
                            label:
                                '$meetsCount ${meetsCount == 1 ? "Peer Met" : "Peers Met"}',
                            color: AppColor.primaryBlue,
                            isDark: isDark,
                          ),
                          _buildStatBadge(
                            icon: Icons.favorite_rounded,
                            imageAsset: 'assets/icons-svg/life_impact_2d.svg',
                            label: '+$lifeImpact Lives Impacted',
                            color: AppColor.primaryPink,
                            isDark: isDark,
                          ),
                          _buildStatBadge(
                            icon: Icons.monetization_on_rounded,
                            imageAsset: 'assets/images/coin.png',
                            label: '+$formattedCoins Coins',
                            color: AppColor.warning,
                            isDark: isDark,
                          ),
                        ],
                      ),
                    ),
                  const SizedBox(width: 8),
                  Icon(
                    Icons.arrow_forward_ios_rounded,
                    size: 14,
                    color: textSecondary,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatBadge({
    required IconData icon,
    String? imageAsset,
    required String label,
    required Color color,
    required bool isDark,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: isDark ? 0.15 : 0.08),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (imageAsset != null)
            imageAsset.endsWith('.svg')
                ? SvgPicture.asset(
                    imageAsset,
                    width: 15,
                    height: 15,
                    fit: BoxFit.contain,
                  )
                : Image.asset(
                    imageAsset,
                    width: 15,
                    height: 15,
                    fit: BoxFit.contain,
                  )
          else
            Icon(icon, size: 13, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
