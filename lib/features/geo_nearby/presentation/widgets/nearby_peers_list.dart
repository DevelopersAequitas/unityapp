import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/features/geo_nearby/presentation/bloc/geo_nearby_bloc.dart';
import 'package:unity/features/geo_nearby/presentation/bloc/geo_nearby_event.dart';
import 'package:unity/features/geo_nearby/presentation/bloc/geo_nearby_state.dart';
import 'package:unity/widgets/peer_details_tile.dart';
import 'package:unity/features/profile/presentation/screens/member_profile_screen.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/features/geo_nearby/domain/entities/geo_peer.dart';
import 'package:unity/shared_widgets/primary_pill_button.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:url_launcher/url_launcher.dart';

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
          BlocBuilder<GeoNearbyBloc, GeoNearbyState>(
            builder: (context, state) {
              return Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 8,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Nearby Peers',
                          style: AppTypography.title.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        if (state is GeoNearbySuccess)
                          Text(
                            '${state.peers.length} found',
                            style: AppTypography.labelSmall.copyWith(
                              color: AppColor.textSecondary,
                            ),
                          ),
                      ],
                    ),
                  ),
                  const Divider(),
                ],
              );
            },
          ),
          Expanded(
            child: BlocBuilder<GeoNearbyBloc, GeoNearbyState>(
              builder: (context, state) {
                if (state is GeoNearbyLoading) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (state is GeoNearbySuccess) {
                  // State 1: Peer Selected (Show Preview)
                  if (state.selectedPeer != null) {
                    return _buildPeerPreview(
                      context,
                      state,
                      state.selectedPeer!,
                    );
                  }

                  // State 3: Standard List
                  if (state.peers.isEmpty) {
                    return Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.people_outline,
                            size: 64,
                            color: AppColor.textTertiary.withValues(alpha: 0.5),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'No peers found within 10 KM',
                            style: AppTypography.body.copyWith(
                              color: AppColor.textSecondary,
                            ),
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
                        action: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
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
                          context.read<GeoNearbyBloc>().add(
                            SelectPeerEvent(peer),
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
                        style: AppTypography.body.copyWith(
                          color: AppColor.error,
                        ),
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

  Widget _buildPeerPreview(
    BuildContext context,
    GeoNearbySuccess state,
    GeoPeer peer,
  ) {
    return SingleChildScrollView(
      controller: scrollController,
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(35),
                child: CachedNetworkImage(
                  imageUrl: peer.profilePhotoUrl ?? '',
                  width: 70,
                  height: 70,
                  fit: BoxFit.cover,
                  errorWidget: (context, url, error) => Container(
                    color: AppColor.primaryUltraLight,
                    child: const Icon(
                      Icons.person,
                      size: 35,
                      color: AppColor.primary,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(peer.displayName, style: AppTypography.h3.bold),
                    Text(
                      peer.companyName ?? 'Independent Professional',
                      style: AppTypography.bodyMedium.secondary,
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        const Icon(
                          Icons.location_on,
                          size: 16,
                          color: AppColor.primary,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '${peer.distanceKm.toStringAsFixed(1)} KM away',
                          style: AppTypography.labelSmall.copyWith(
                            color: AppColor.primary,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: () {
                  context.read<GeoNearbyBloc>().add(
                    const SelectPeerEvent(null),
                  );
                },
                icon: const Icon(Icons.close, color: AppColor.textTertiary),
              ),
            ],
          ),
          const SizedBox(height: 24),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) =>
                            MemberProfileScreen(memberId: peer.id),
                      ),
                    );
                  },
                  icon: const Icon(Icons.person_outline, size: 20),
                  label: const Text('View Profile'),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: PrimaryPillButton(
                  onPressed: () async {
                    if (state.userPosition == null) return;

                    final url =
                        'https://www.google.com/maps/dir/?api=1'
                        '&origin=${state.userPosition!.latitude},${state.userPosition!.longitude}'
                        '&destination=${peer.latitude},${peer.longitude}'
                        '&travelmode=driving';

                    if (await canLaunchUrl(Uri.parse(url))) {
                      await launchUrl(
                        Uri.parse(url),
                        mode: LaunchMode.externalApplication,
                      );
                    }
                  },
                  label: 'Get Directions',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
