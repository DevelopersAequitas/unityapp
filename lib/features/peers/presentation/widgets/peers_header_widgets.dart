import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:unity/features/geo_nearby/presentation/screens/geo_nearby_screen.dart';
import 'package:unity/features/peers/presentation/bloc/peers_bloc.dart';
import 'package:unity/features/peers/presentation/bloc/peers_state.dart';
import 'package:unity/features/peers/presentation/screens/matches_screen.dart';
import 'package:unity/features/peers/presentation/screens/peers_list_screen.dart';

import 'package:unity/services/access_control_service.dart';
import 'package:unity/widgets/subscription_bottom_sheet.dart';

// ─────────────────────────────────────────────────────────────────────────────

/// Model for each stat card (Near Me, Connections, Matches, Requests).
class _StatItem {
  final String label;
  final int? count;
  final bool hasBadge;
  final VoidCallback? onTap;

  const _StatItem({
    required this.label,
    this.count,
    this.hasBadge = false,
    this.onTap,
  });
}

/// A horizontal row of 4 stat cards.
class PeersStatsRow extends StatelessWidget {
  final PeersLoaded state;

  const PeersStatsRow({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    final stats = _buildStats(context);

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
      child: Row(
        children: List.generate(stats.length, (i) {
          final s = stats[i];
          return Expanded(
            child: GestureDetector(
              onTap: s.onTap,
              child: Container(
                margin: EdgeInsets.only(right: i < stats.length - 1 ? 8 : 0),
                padding: const EdgeInsets.symmetric(
                  vertical: 10,
                  horizontal: 4,
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: const Color(0xFFE2E8F0),
                    width: 1,
                  ),
                ),
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Text(
                            s.count != null ? '${s.count}' : '—',
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                              color: s.hasBadge
                                  ? const Color(0xFF3B82F6)
                                  : const Color(0xFF0F172A),
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 1),
                          Text(
                            s.label,
                            style: const TextStyle(
                              fontSize: 10.5,
                              color: Color(0xFF64748B),
                              fontWeight: FontWeight.w500,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                    if (s.hasBadge)
                      Positioned(
                        top: -4,
                        right: 4,
                        child: Container(
                          width: 8,
                          height: 8,
                          decoration: const BoxDecoration(
                            color: Color(0xFFEF4444),
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          );
        }),
      ),
    );
  }

  List<_StatItem> _buildStats(BuildContext context) => [
    _StatItem(
      label: 'Near Me',
      count: state.nearbyPeersCount,
      onTap: () async {
        await AccessControlService.refreshFromServerIfPossible();
        if (AccessControlService.isFreePeer) {
          if (context.mounted) await showSubscriptionBottomSheet(context);
          return;
        }
        if (!context.mounted) return;
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const GeoNearbyScreen()),
        );
      },
    ),
    _StatItem(
      label: 'Connections',
      count: state.connections.length,
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (newContext) => BlocProvider.value(
              value: context.read<PeersBloc>(),
              child: PeersListScreen(
                title: 'My Connections',
                items: state.connections,
              ),
            ),
          ),
        );
      },
    ),
    _StatItem(
      label: 'Matches',
      count: state.matches.length,
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (newContext) => BlocProvider.value(
              value: context.read<PeersBloc>(),
              child: const MatchesScreen(),
            ),
          ),
        );
      },
    ),
    _StatItem(
      label: 'Requests',
      count: state.incomingRequests.length,
      hasBadge: state.incomingRequests.isNotEmpty,
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (newContext) => BlocProvider.value(
              value: context.read<PeersBloc>(),
              child: PeersListScreen(
                title: 'Incoming Requests',
                items: state.incomingRequests,
              ),
            ),
          ),
        );
      },
    ),
  ];
}

// ─────────────────────────────────────────────────────────────────────────────

/// "SUGGESTED FOR YOU" section header with Relevance sort label.
class PeersSectionHeader extends StatelessWidget {
  const PeersSectionHeader({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: const [
          Text(
            'SUGGESTED FOR YOU',
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: Color(0xFF94A3B8),
              letterSpacing: 1.1,
            ),
          ),
          Row(
            children: [
              Icon(Icons.swap_vert_rounded, size: 14, color: Color(0xFF64748B)),
              SizedBox(width: 3),
              Text(
                'Relevance',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF64748B),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
