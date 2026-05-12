import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/features/geo_nearby/presentation/bloc/geo_nearby_bloc.dart';
import 'package:unity/features/geo_nearby/presentation/bloc/geo_nearby_event.dart';
import 'package:unity/features/geo_nearby/presentation/bloc/geo_nearby_state.dart';
import 'package:unity/widgets/peer_details_tile.dart';
import 'package:unity/features/profile/presentation/screens/member_profile_screen.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';

class NearbyPeersList extends StatelessWidget {
  final ScrollController scrollController;

  const NearbyPeersList({super.key, required this.scrollController});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColor.background,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 20,
            offset: const Offset(0, -5),
          ),
        ],
      ),
      child: Column(
        children: [
          // Handle bar
          Container(
            margin: const EdgeInsets.symmetric(vertical: 12),
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: AppColor.borderMedium,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Nearby Peers',
                  style: AppTypography.title.copyWith(fontWeight: FontWeight.bold),
                ),
                BlocBuilder<GeoNearbyBloc, GeoNearbyState>(
                  builder: (context, state) {
                    if (state is GeoNearbySuccess) {
                      return Text(
                        '${state.peers.length} found',
                        style: AppTypography.labelSmall.copyWith(color: AppColor.textSecondary),
                      );
                    }
                    return const SizedBox.shrink();
                  },
                ),
              ],
            ),
          ),
          const Divider(),
          Expanded(
            child: BlocBuilder<GeoNearbyBloc, GeoNearbyState>(
              builder: (context, state) {
                if (state is GeoNearbyLoading) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (state is GeoNearbySuccess) {
                  if (state.peers.isEmpty) {
                    return Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.people_outline, size: 64, color: AppColor.textTertiary.withValues(alpha: 0.5)),
                          const SizedBox(height: 16),
                          Text(
                            'No peers found within 10 KM',
                            style: AppTypography.body.copyWith(color: AppColor.textSecondary),
                          ),
                        ],
                      ),
                    );
                  }

                  return ListView.builder(
                    controller: scrollController,
                    padding: const EdgeInsets.only(bottom: 20),
                    itemCount: state.peers.length,
                    itemBuilder: (context, index) {
                      final peer = state.peers[index];
                      return PeerDetailsTile(
                        member: peer,
                        showRank: false,
                        action: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: AppColor.primary.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            '${peer.distanceKm.toStringAsFixed(1)} KM',
                            style: AppTypography.labelSmall.copyWith(
                              color: AppColor.primary,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        onTap: () {
                          context.read<GeoNearbyBloc>().add(SelectPeerEvent(peer));
                          // Navigate to full profile
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => MemberProfileScreen(memberId: peer.id),
                            ),
                          );
                        },
                      );
                    },
                  );
                }

                if (state is GeoNearbyError) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Text(
                        state.message,
                        style: AppTypography.body.copyWith(color: AppColor.error),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  );
                }

                return const SizedBox.shrink();
              },
            ),
          ),
        ],
      ),
    );
  }
}
