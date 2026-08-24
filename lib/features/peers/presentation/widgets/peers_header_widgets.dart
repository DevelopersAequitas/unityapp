import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:unity/core/constants/app_environment.dart';
import 'package:unity/features/geo_nearby/presentation/screens/geo_nearby_screen.dart';
import 'package:unity/features/peers/presentation/bloc/peers_bloc.dart';
import 'package:unity/features/peers/presentation/bloc/peers_state.dart';
import 'package:unity/features/peers/presentation/screens/matches_screen.dart';
import 'package:unity/features/peers/presentation/screens/peers_list_screen.dart';

import 'package:unity/theme/color/app_color.dart';
import 'package:unity/services/app_config_service.dart';

// ─────────────────────────────────────────────────────────────────────────────

/// Model for each stat card (Near Me, Connections, Matches, Requests).
class _StatItem {
  final String label;
  final IconData icon;
  final bool hasBadge;
  final VoidCallback? onTap;

  const _StatItem({
    required this.label,
    required this.icon,
    this.hasBadge = false,
    this.onTap,
  });
}

/// A horizontal row of stat cards (Near Me, Connections, Matches, Requests).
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
                    color: s.hasBadge
                        ? AppColor.primary.withValues(alpha: 0.35)
                        : const Color(0xFFE2E8F0),
                    width: 1,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.03),
                      blurRadius: 6,
                      offset: const Offset(0, 2),
                    ),
                  ],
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
                          Icon(
                            s.icon,
                            size: 22,
                            color: s.hasBadge
                                ? AppColor.primary
                                : AppColor.primary.withValues(alpha: 0.8),
                          ),
                          const SizedBox(height: 5),
                          Text(
                            s.label,
                            style: const TextStyle(
                              fontSize: 10.5,
                              color: Color(0xFF64748B),
                              fontWeight: FontWeight.w600,
                            ),
                            textAlign: TextAlign.center,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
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

  List<_StatItem> _buildStats(BuildContext context) {
    final bool isFem = AppEnvironment.product == Product.fampreneur;
    final bool isGreen = AppEnvironment.product == Product.greenpreneur;
    final bool isPeers = AppEnvironment.product == Product.peers;

    final String connectionsLabel = AppConfigService.instance.translate(
      'connections',
      isFem ? 'My Sisters' : (isGreen ? 'My Greenpreneurs' : 'Connections'),
    );

    return [
      if (isPeers || AppConfigService.instance.isFeatureEnabled('geo_nearby'))
        _StatItem(
          label: AppConfigService.instance.translate('near_me', 'Near Me'),
          icon: Icons.location_on_outlined,
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const GeoNearbyScreen()),
            );
          },
        ),
      _StatItem(
        label: connectionsLabel,
        icon: Icons.people_outline_rounded,
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (newContext) => BlocProvider.value(
                value: context.read<PeersBloc>(),
                child: PeersListScreen(
                  title: AppConfigService.instance.translate('my_connections', 'My Connections'),
                  items: state.connections,
                ),
              ),
            ),
          );
        },
      ),
      _StatItem(
        label: AppConfigService.instance.translate('matches', 'Matches'),
        icon: Icons.handshake_outlined,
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
        label: AppConfigService.instance.translate('requests', 'Requests'),
        icon: Icons.person_add_outlined,
        hasBadge: state.incomingRequests.isNotEmpty,
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (newContext) => BlocProvider.value(
                value: context.read<PeersBloc>(),
                child: PeersListScreen(
                  title: AppConfigService.instance.translate('incoming_requests', 'Connection Requests'),
                  items: state.incomingRequests,
                ),
              ),
            ),
          );
        },
      ),
    ];
  }
}

// ─────────────────────────────────────────────────────────────────────────────

/// "SUGGESTED FOR YOU" section header with Relevance sort label.
class PeersSectionHeader extends StatelessWidget {
  const PeersSectionHeader({super.key});

  @override
  Widget build(BuildContext context) {
    final String suggestedHeader = AppConfigService.instance.translate(
      'suggested_for_you',
      'SUGGESTED FOR YOU',
    );
    final String relevanceLabel = AppConfigService.instance.translate(
      'relevance',
      'Relevance',
    );

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            suggestedHeader.toUpperCase(),
            style: const TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: Color(0xFF94A3B8),
              letterSpacing: 1.1,
            ),
          ),
          Row(
            children: [
              Icon(Icons.swap_vert_rounded, size: 14, color: AppColor.primary),
              const SizedBox(width: 3),
              Text(
                relevanceLabel,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColor.primary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
