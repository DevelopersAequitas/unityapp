import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/utils/label_extension.dart';
import '../bloc/my_impacts_bloc.dart';
import '../bloc/my_impacts_event.dart';
import '../bloc/my_impacts_state.dart';

class PeersImpactedTab extends StatefulWidget {
  const PeersImpactedTab({super.key});

  @override
  State<PeersImpactedTab> createState() => _PeersImpactedTabState();
}

class _PeersImpactedTabState extends State<PeersImpactedTab>
    with WidgetsBindingObserver {
  Timer? _refreshTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _startTimer();
  }

  @override
  void dispose() {
    _stopTimer();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      context.read<MyImpactsBloc>().add(const FetchMyImpactsEvent(silent: true));
      _startTimer();
    } else {
      _stopTimer();
    }
  }

  void _startTimer() {
    _refreshTimer?.cancel();
    _refreshTimer = Timer.periodic(const Duration(seconds: 15), (_) {
      if (mounted) {
        context.read<MyImpactsBloc>().add(const FetchMyImpactsEvent(silent: true));
      }
    });
  }

  void _stopTimer() {
    _refreshTimer?.cancel();
    _refreshTimer = null;
  }

  Future<void> _onRefresh() async {
    context.read<MyImpactsBloc>().add(const FetchMyImpactsEvent());
    // Wait for the state to stop loading
    await context.read<MyImpactsBloc>().stream.firstWhere((state) => !state.isLoadingImpacts);
  }

  String _formatApiDateToUi(DateTime? date) {
    if (date == null) return '';
    final d = date.day.toString().padLeft(2, '0');
    final m = date.month.toString().padLeft(2, '0');
    final y = date.year.toString().padLeft(4, '0');
    return '$d/$m/$y';
  }

  String _initialsFor(String name) {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.trim().isNotEmpty)
        .toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first.characters.take(1).toString();
    return (parts[0].characters.take(1).toString() +
            parts[1].characters.take(1).toString())
        .toUpperCase();
  }

  Color _statusBg(String status) {
    switch (status.toLowerCase()) {
      case 'approved':
        return const Color(0xFFE6F9F0);
      case 'rejected':
        return const Color(0xFFFEE2E2);
      case 'pending':
      default:
        return const Color(0xFFF3F4F6);
    }
  }

  Color _statusText(String status) {
    switch (status.toLowerCase()) {
      case 'approved':
        return Colors.green.shade800;
      case 'rejected':
        return Colors.red.shade800;
      case 'pending':
      default:
        return AppColor.textSecondary;
    }
  }

  IconData _statusIcon(String status) {
    switch (status.toLowerCase()) {
      case 'approved':
        return Icons.check_circle;
      case 'rejected':
        return Icons.cancel_rounded;
      case 'pending':
      default:
        return Icons.timelapse_rounded;
    }
  }

  Widget _buildStatusPill(String status) {
    final bg = _statusBg(status);
    final fg = _statusText(status);
    final icon = _statusIcon(status);
    final label = status.trim().isEmpty ? 'Pending' : status;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: bg.withValues(alpha: 0.9)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: fg),
          const SizedBox(width: 6),
          Text(label, style: AppTypography.captionSmall.copyWith(color: fg)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return RefreshIndicator(
      onRefresh: _onRefresh,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isWide = constraints.maxWidth >= 700;
          final maxContentW = isWide ? 640.0 : constraints.maxWidth;
          final horizontal = isWide ? 24.0 : 16.0;

          return Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: maxContentW),
              child: BlocBuilder<MyImpactsBloc, MyImpactsState>(
                builder: (context, state) {
                  return ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: EdgeInsets.fromLTRB(
                      horizontal,
                      12,
                      horizontal,
                      16 + bottomInset,
                    ),
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: AppColor.cardBorder),
                          boxShadow: [
                            BoxShadow(
                              color: AppColor.shadowLight,
                              blurRadius: 10,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                'total_peers_impacted'.trWithFallback('Total Peers Impacted'),
                                style: AppTypography.bodyMedium.copyWith(
                                  color: AppColor.textHeading,
                                ),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFEFF6FF),
                                borderRadius: BorderRadius.circular(999),
                                border: Border.all(color: const Color(0xFFDBEAFE)),
                              ),
                              child: Text(
                                '${state.totalLifeImpacted}',
                                style: AppTypography.captionSmall.copyWith(
                                  color: AppColor.primary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 10),
                      if (state.isLoadingImpacts && state.myImpacts.isEmpty)
                        const Center(
                          child: Padding(
                            padding: EdgeInsets.only(top: 16),
                            child: CircularProgressIndicator(),
                          ),
                        )
                      else if (state.impactsError != null)
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: AppColor.cardBorder),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'could_not_load_impacts'.trWithFallback('Could Not Load Impacts'),
                                style: AppTypography.titleSmall.copyWith(
                                  color: AppColor.textHeading,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                state.impactsError!,
                                style: AppTypography.bodySmall.copyWith(
                                  color: AppColor.textSecondary,
                                ),
                              ),
                              const SizedBox(height: 12),
                              ElevatedButton.icon(
                                onPressed: () {
                                  context.read<MyImpactsBloc>().add(
                                        const FetchMyImpactsEvent(),
                                      );
                                },
                                icon: const Icon(
                                  Icons.refresh,
                                  color: Colors.white,
                                  size: 18,
                                ),
                                label: Text(
                                  'retry'.trWithFallback('Retry'),
                                  style: AppTypography.bodySmall.copyWith(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColor.buttonbackgroundcolor,
                                  foregroundColor: Colors.white,
                                ),
                              ),
                            ],
                          ),
                        )
                      else if (state.myImpacts.isEmpty)
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: AppColor.cardBorder),
                          ),
                          child: Column(
                            children: [
                              Icon(
                                Icons.inbox_outlined,
                                size: 54,
                                color: Colors.grey.shade400,
                              ),
                              const SizedBox(height: 10),
                              Text(
                                'no_impacts_yet'.trWithFallback('No Impacts Submitted Yet'),
                                style: AppTypography.titleSmall.copyWith(
                                  color: AppColor.textHeading,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'submit_an_impact_from_the_activities_tab'.trWithFallback(
                                  'Submit an impact from the Activities tab to see it here.',
                                ),
                                style: AppTypography.bodySmall.copyWith(
                                  color: AppColor.textSecondary,
                                ),
                                textAlign: TextAlign.center,
                              ),
                            ],
                          ),
                        )
                      else
                        ...state.myImpacts.map((item) {
                          return Container(
                            margin: const EdgeInsets.only(bottom: 10),
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: AppColor.cardBorder),
                              boxShadow: [
                                BoxShadow(
                                  color: AppColor.shadowLight,
                                  blurRadius: 12,
                                  offset: const Offset(0, 6),
                                ),
                              ],
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                CircleAvatar(
                                  radius: 22,
                                  backgroundColor: Colors.grey.shade100,
                                  backgroundImage: item.impactedPeerPhoto.isNotEmpty
                                      ? NetworkImage(item.impactedPeerPhoto)
                                      : null,
                                  child: item.impactedPeerPhoto.isEmpty
                                      ? Text(
                                          _initialsFor(item.impactedPeerName),
                                          style: AppTypography.labelMedium.copyWith(
                                            color: AppColor.textSecondary,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        )
                                      : null,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Expanded(
                                            child: Text(
                                              item.impactedPeerName,
                                              style: AppTypography.titleSmall
                                                  .copyWith(color: AppColor.textHeading),
                                              maxLines: 2,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          Flexible(
                                            fit: FlexFit.loose,
                                            child: FittedBox(
                                              fit: BoxFit.scaleDown,
                                              alignment: Alignment.centerRight,
                                              child: _buildStatusPill(item.status),
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 6),
                                      if (item.action.isNotEmpty)
                                        Text(
                                          item.action,
                                          style: AppTypography.bodySmall.copyWith(
                                            color: AppColor.textPrimary,
                                          ),
                                        ),
                                      if (item.storyToShare.isNotEmpty) ...[
                                        const SizedBox(height: 6),
                                        Text(
                                          item.storyToShare,
                                          style: AppTypography.bodySmall.copyWith(
                                            color: AppColor.textSecondary,
                                            height: 1.25,
                                          ),
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ],
                                      if (item.date != null) ...[
                                        const SizedBox(height: 6),
                                        Text(
                                          _formatApiDateToUi(item.date),
                                          style: AppTypography.captionSmall
                                              .copyWith(color: AppColor.textSecondary),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          );
                        }),
                    ],
                  );
                },
              ),
            ),
          );
        },
      ),
    );
  }
}
