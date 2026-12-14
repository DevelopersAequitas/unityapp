import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../../../../core/router/app_router.dart';
import '../../../../core/services/living_app_config_service.dart';
import '../../../../core/theme/app_color.dart';
import '../../../../core/widgets/app_common_bar.dart';
import '../../../../core/widgets/app_error_view.dart';
import '../../../../core/widgets/app_snack_bar.dart';
import '../../../../core/widgets/living_rotating_banner.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../p2p_meetings/presentation/widgets/scheduled/schedule_p2p_meeting_sheet.dart';
import '../../domain/entities/geo_peer_entity.dart';
import '../bloc/near_me_bloc.dart';
import '../bloc/near_me_event.dart';
import '../bloc/near_me_state.dart';
import '../widgets/near_me_directions_sheet.dart';
import '../widgets/near_me_peer_card.dart';
import '../utils/avatar_marker_builder.dart';
import '../widgets/near_me_radius_selector.dart';
import '../widgets/peers_skeleton_loader.dart';

class NearMeScreen extends StatefulWidget {
  final bool isTab;
  const NearMeScreen({super.key, this.isTab = false});

  @override
  State<NearMeScreen> createState() => _NearMeScreenState();
}

class _NearMeScreenState extends State<NearMeScreen> {
  final Completer<GoogleMapController> _mapController =
      Completer<GoogleMapController>();
  bool _showRadiusSelector = false;
  LatLng? _lastCenteredPosition;

  /// Marker icons that finished drawing, keyed by AvatarMarkerBuilder key.
  final Map<String, BitmapDescriptor> _avatarIcons = {};
  final Set<String> _pendingIcons = {};

  /// Kick off drawing of any avatar pins we don't have yet; rebuilds once
  /// each one is ready (until then the default pin is shown).
  void _ensureAvatarIcon({
    required String key,
    required String name,
    String? imageUrl,
    bool isCurrentUser = false,
  }) {
    if (_avatarIcons.containsKey(key) || _pendingIcons.contains(key)) return;
    final cached = AvatarMarkerBuilder.cached(key);
    if (cached != null) {
      _avatarIcons[key] = cached;
      return;
    }
    _pendingIcons.add(key);
    AvatarMarkerBuilder.build(
      key: key,
      name: name,
      imageUrl: imageUrl,
      isCurrentUser: isCurrentUser,
      devicePixelRatio: MediaQuery.of(context).devicePixelRatio,
    ).then((icon) {
      _pendingIcons.remove(key);
      if (mounted) setState(() => _avatarIcons[key] = icon);
    }).catchError((Object e) {
      // Keep the default pin for this marker.
      debugPrint('Near Me avatar marker failed for $key: $e');
      _pendingIcons.remove(key);
    });
  }

  // Default coordinate center (Ahmedabad / user city fallback)
  static const LatLng _defaultCenter = LatLng(23.0225, 72.5714);

  @override
  void initState() {
    super.initState();
    if (!widget.isTab) {
      final bloc = context.read<NearMeBloc>();
      if (bloc.state.status == NearMeStatus.initial) {
        bloc.add(const NearMeFetchRequested());
      }
    }
  }

  Future<void> _moveCamera(LatLng target, {double zoom = 13.0}) async {
    if (_mapController.isCompleted) {
      try {
        final controller = await _mapController.future;
        await controller.animateCamera(
          CameraUpdate.newCameraPosition(
            CameraPosition(target: target, zoom: zoom),
          ),
        );
      } catch (_) {}
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final iconColor = isDark
        ? AppColor.darkTextPrimary
        : AppColor.lightTextPrimary;

    return Scaffold(
      backgroundColor: isDark ? AppColor.darkBackground : AppColor.lightSurface,
      appBar: widget.isTab
          ? null
          : AppCommonBar(
              title: 'Nearby Peers',
              showBack: true,
              showSearch: false,
              showNotifications: false,
              showProfile: false,
              onBackTap: () => Navigator.pop(context),
              actions: [
                // Eye / Filter Radius button
                IconButton(
                  icon: Icon(
                    _showRadiusSelector
                        ? Icons.visibility_rounded
                        : Icons.visibility_outlined,
                    size: 22,
                    color: _showRadiusSelector ? AppColor.primaryBlue : iconColor,
                  ),
                  tooltip: 'Toggle Radius Filter',
                  onPressed: () {
                    setState(() => _showRadiusSelector = !_showRadiusSelector);
                  },
                ),
                // Refresh button
                IconButton(
                  icon: Icon(Icons.refresh_rounded, size: 24, color: iconColor),
                  tooltip: 'Refresh Nearby',
                  onPressed: () {
                    context.read<NearMeBloc>().add(
                          const NearMeFetchRequested(refresh: true),
                        );
                  },
                ),
                const SizedBox(width: 4),
              ],
            ),
      body: BlocConsumer<NearMeBloc, NearMeState>(
        listener: (context, state) {
          if (state.userLatitude != null &&
              state.userLongitude != null &&
              state.userLatitude != 0) {
            final userPos = LatLng(state.userLatitude!, state.userLongitude!);
            if (_lastCenteredPosition == null) {
              _lastCenteredPosition = userPos;
              _moveCamera(userPos, zoom: 13.5);
            }
          }
        },
        builder: (context, state) {
          final userCenter = (state.userLatitude != null &&
                  state.userLongitude != null &&
                  state.userLatitude != 0)
              ? LatLng(state.userLatitude!, state.userLongitude!)
              : _defaultCenter;

          // The nearby API can include the logged-in user; never show
          // your own card or pin in "Near Me".
          final authUser = context.read<AuthBloc>().state.user;
          final authUserId = authUser?.id ?? '';
          final nearbyPeers = authUserId.isEmpty
              ? state.nearbyPeers
              : state.nearbyPeers.where((p) => p.id != authUserId).toList();

          final hasRealLocation = state.userLatitude != null &&
              state.userLongitude != null &&
              state.userLatitude != 0;
          final userName = (authUser?.displayName?.trim().isNotEmpty ?? false)
              ? authUser!.displayName!.trim()
              : '${authUser?.firstName ?? ''} ${authUser?.lastName ?? ''}'
                  .trim();

          final markers = _buildGoogleMarkers(
            state,
            nearbyPeers,
            userCenter,
            showCurrentUser: hasRealLocation,
            currentUserId: authUserId.isEmpty ? 'me' : authUserId,
            currentUserName: userName.isEmpty ? 'You' : userName,
            currentUserPhoto: authUser?.avatarUrl,
          );
          final circles = _buildGoogleCircles(state, userCenter);

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Top Half: Google Map View with Pins & Controls
              SizedBox(
                height: 270,
                child: Stack(
                  children: [
                    GoogleMap(
                      initialCameraPosition: CameraPosition(
                        target: userCenter,
                        zoom: 13.0,
                      ),
                      markers: markers,
                      circles: circles,
                      myLocationEnabled: true,
                      myLocationButtonEnabled: false,
                      zoomControlsEnabled: false,
                      mapToolbarEnabled: false,
                      onMapCreated: (controller) {
                        if (!_mapController.isCompleted) {
                          _mapController.complete(controller);
                        }
                      },
                    ),

                    // Top Right Re-center button
                    Positioned(
                      top: 14,
                      right: 14,
                      child: Material(
                        color: Colors.transparent,
                        child: InkWell(
                          onTap: () => _moveCamera(userCenter, zoom: 14.0),
                          borderRadius: BorderRadius.circular(20),
                          child: Container(
                            width: 38,
                            height: 38,
                            decoration: BoxDecoration(
                              color: AppColor.white,
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.15),
                                  blurRadius: 8,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            child: const Center(
                              child: Icon(
                                Icons.my_location_rounded,
                                size: 20,
                                color: AppColor.primaryBlue,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // Expandable Radius Selector (when eye/filter icon is active)
              AnimatedCrossFade(
                firstChild: Container(
                  color: AppColor.lightSurfaceMuted,
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: NearMeRadiusSelector(
                    selectedRadius: state.selectedRadiusKm,
                    onRadiusChanged: (r) {
                      context.read<NearMeBloc>().add(NearMeRadiusChanged(r));
                    },
                  ),
                ),
                secondChild: const SizedBox.shrink(),
                crossFadeState: _showRadiusSelector
                    ? CrossFadeState.showFirst
                    : CrossFadeState.showSecond,
                duration: const Duration(milliseconds: 200),
              ),

              // Section Header: Nearby Peers
              Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
                decoration: const BoxDecoration(
                  color: AppColor.lightSurface,
                  border: Border(
                    bottom: BorderSide(color: AppColor.lightBorder, width: 1),
                  ),
                ),
                child: Row(
                  children: [
                    const Text(
                      'Nearby Peers',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                        color: AppColor.lightTextPrimary,
                        letterSpacing: -0.2,
                      ),
                    ),
                    const Spacer(),
                    if (nearbyPeers.isNotEmpty)
                      Text(
                        '${nearbyPeers.length} Peers found',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppColor.lightTextSecondary,
                        ),
                      ),
                    const SizedBox(width: 4),
                    IconButton(
                      tooltip: 'Expand map',
                      visualDensity: VisualDensity.compact,
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          fullscreenDialog: true,
                          builder: (_) => _FullScreenNearMeMap(
                            center: userCenter,
                            markers: markers,
                            circles: circles,
                          ),
                        ),
                      ),
                      icon: const Icon(
                        Icons.fullscreen_rounded,
                        color: AppColor.primaryBlue,
                      ),
                    ),
                  ],
                ),
              ),

              Builder(
                builder: (context) {
                  String city = '';
                  for (final p in nearbyPeers) {
                    final c = p.city?.trim() ?? '';
                    if (c.isNotEmpty) {
                      city = c;
                      break;
                    }
                  }
                  return LivingRotatingBanner(
                    placementKey: LivingPlacementKey.nearMeNudge,
                    tokens: {
                      'count': '${nearbyPeers.length}',
                      'city': city.isNotEmpty ? city : 'your area',
                    },
                    margin: const EdgeInsets.fromLTRB(14, 8, 14, 2),
                  );
                },
              ),

              // Bottom Half: Scrollable List of Peers
              Expanded(
                child: RefreshIndicator(
                  color: AppColor.primaryBlue,
                  onRefresh: () async {
                    context.read<NearMeBloc>().add(
                          const NearMeFetchRequested(refresh: true),
                        );
                  },
                  child: state.status == NearMeStatus.loading &&
                          nearbyPeers.isEmpty
                      ? const PeersSkeletonLoader()
                      : state.status == NearMeStatus.failure &&
                              nearbyPeers.isEmpty
                          ? AppErrorView(
                              title: 'Unable to Load Nearby Peers',
                              message: state.errorMessage,
                              onRetry: () => context.read<NearMeBloc>().add(
                                    const NearMeFetchRequested(refresh: true),
                                  ),
                              screenName: 'Near Me',
                            )
                          : nearbyPeers.isEmpty
                              ? _buildEmptyState()
                              : NotificationListener<ScrollNotification>(
                                  onNotification: (notification) {
                                    if (notification is ScrollUpdateNotification) {
                                      if (notification.metrics.pixels >=
                                          notification.metrics.maxScrollExtent - 200) {
                                        context.read<NearMeBloc>().add(
                                              const NearMeLoadMoreRequested(),
                                            );
                                      }
                                    }
                                    return false;
                                  },
                                  child: ListView.builder(
                                    physics: const AlwaysScrollableScrollPhysics(),
                                    itemCount: nearbyPeers.length +
                                        (state.isLoadingMore ? 1 : 0),
                                    itemBuilder: (context, index) {
                                      if (index >= nearbyPeers.length) {
                                        return const Padding(
                                          padding: EdgeInsets.symmetric(vertical: 20),
                                          child: Center(
                                            child: SizedBox(
                                              width: 24,
                                              height: 24,
                                              child: CircularProgressIndicator(
                                                strokeWidth: 2,
                                                color: AppColor.primaryBlue,
                                              ),
                                            ),
                                          ),
                                        );
                                      }
                                      final peer = nearbyPeers[index];
                                      return NearMePeerCard(
                                        key: ValueKey(
                                            '${peer.id}_${peer.isFollowing}_${peer.isBookmarked}_${peer.connectionStatus}'),
                                        peer: peer,
                                        onConnect: () {
                                          context.read<NearMeBloc>().add(
                                                NearMeConnectRequested(peer.id),
                                              );
                                        },
                                        onFollow: () {
                                          context.read<NearMeBloc>().add(
                                                NearMeFollowToggled(
                                                  peerId: peer.id,
                                                  isCurrentlyFollowing:
                                                      peer.isFollowing,
                                                ),
                                              );
                                        },
                                        onScheduleP2P: () {
                                          ScheduleP2pMeetingSheet.show(
                                            context,
                                            initialPeer: peer,
                                            onSuccess: () {
                                              AppSnackBar.showSuccess(
                                                context,
                                                'Meeting invitation sent successfully',
                                              );
                                            },
                                          );
                                        },
                                        onBookmark: () {
                                          context.read<NearMeBloc>().add(
                                                NearMeBookmarkToggled(
                                                  peerId: peer.id,
                                                  isCurrentlyBookmarked:
                                                      peer.isBookmarked,
                                                ),
                                              );
                                        },
                                        onMessage: () {
                                          Navigator.pushNamed(
                                            context,
                                            AppRoutes.directChat,
                                            arguments: {
                                              'peer_id': peer.id,
                                              'peer_name': peer.displayName,
                                              'peer_avatar': peer.profilePhotoUrl,
                                            },
                                          );
                                        },
                                        onTap: () {
                                          // Move camera to peer on map
                                          final pLat = peer.latitude != 0
                                              ? peer.latitude
                                              : userCenter.latitude;
                                          final pLng = peer.longitude != 0
                                              ? peer.longitude
                                              : userCenter.longitude;
                                          _moveCamera(LatLng(pLat, pLng), zoom: 15.0);

                                          NearMeDirectionsSheet.show(
                                            context,
                                            peer: peer,
                                            userLatitude: state.userLatitude,
                                            userLongitude: state.userLongitude,
                                          );
                                        },
                                      );
                                    },
                                  ),
                                ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  /// Peers often share the exact same coordinates (same office, or the same
  /// spot as the current user), which stacks their pins into one. Spread
  /// every group of overlapping points (~11 m) evenly on a ring around the
  /// shared spot, sized to the current zoom, so each photo pin stays
  /// visible and tappable. When
  /// [occupied] (the current user's pin) is in a group, the centre is left
  /// for it.
  void _fanOutOverlapping(List<LatLng> points, {LatLng? occupied}) {
    String cell(LatLng p) =>
        '${p.latitude.toStringAsFixed(4)},${p.longitude.toStringAsFixed(4)}';

    final groups = <String, List<int>>{};
    for (int i = 0; i < points.length; i++) {
      groups.putIfAbsent(cell(points[i]), () => []).add(i);
    }
    final occupiedCell = occupied == null ? null : cell(occupied);

    for (final entry in groups.entries) {
      final idx = entry.value;
      final centreTaken = entry.key == occupiedCell;
      if (idx.length < 2 && !centreTaken) continue;

      final origin = points[idx.first];
      // Longitude degrees shrink with latitude; keep the ring round.
      final lngScale =
          1 / math.max(0.2, math.cos(origin.latitude * math.pi / 180));
      // Fixed street-level spread (~70m per ring) so overlapping pins stay
      // pinned to their exact geographic position at every zoom level.
      final degPerDp = 360 / (256 * math.pow(2, 17.0));
      const perRing = 8;
      for (int k = 0; k < idx.length; k++) {
        final ring = k ~/ perRing;
        final inRing = math.min(perRing, idx.length - ring * perRing);
        final angle = (2 * math.pi * (k % perRing) / inRing) - math.pi / 2;
        // About one pin width apart: ~64 dp per ring at the current zoom.
        // degPerDp is in longitude degrees; convert to latitude degrees so
        // lngScale below turns it back into a round ring on screen.
        final radius = degPerDp * 64 * (ring + 1) / lngScale;
        points[idx[k]] = LatLng(
          origin.latitude + radius * math.sin(angle),
          origin.longitude + radius * math.cos(angle) * lngScale,
        );
      }
    }
  }

  Set<Marker> _buildGoogleMarkers(
    NearMeState state,
    List<GeoPeerEntity> nearbyPeers,
    LatLng center, {
    required bool showCurrentUser,
    required String currentUserId,
    required String currentUserName,
    String? currentUserPhoto,
  }) {
    final markers = <Marker>{};

    // Current user: own photo pin with a "YOU" label, only once we have a
    // real location (never on the default fallback centre).
    if (showCurrentUser) {
      final meKey = AvatarMarkerBuilder.cacheKey(
        id: currentUserId,
        imageUrl: currentUserPhoto,
        isCurrentUser: true,
      );
      _ensureAvatarIcon(
        key: meKey,
        name: currentUserName,
        imageUrl: currentUserPhoto,
        isCurrentUser: true,
      );
      markers.add(
        Marker(
          markerId: const MarkerId('current_user'),
          position: center,
          anchor: const Offset(0.5, 1.0),
          zIndexInt: 2,
          icon: _avatarIcons[meKey] ??
              BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueRose),
          infoWindow: InfoWindow(
            title: 'You',
            snippet: currentUserName == 'You' ? null : currentUserName,
          ),
        ),
      );
    }

    // Nearby Peers Markers
    final positions = <LatLng>[];
    for (int i = 0; i < nearbyPeers.length; i++) {
      final peer = nearbyPeers[i];
      if (peer.latitude != 0 && peer.longitude != 0) {
        positions.add(LatLng(peer.latitude, peer.longitude));
      } else {
        // Disperse within distance
        final angle = (i * 2.39996) + (i * 0.4);
        final dist = 0.015 + ((i % 5) * 0.018);
        positions.add(LatLng(
          center.latitude + (dist * math.cos(angle)),
          center.longitude + (dist * math.sin(angle)),
        ));
      }
    }
    _fanOutOverlapping(
      positions,
      occupied: showCurrentUser ? center : null,
    );

    for (int i = 0; i < nearbyPeers.length; i++) {
      final peer = nearbyPeers[i];
      final point = positions[i];

      final peerKey = AvatarMarkerBuilder.cacheKey(
        id: peer.id,
        imageUrl: peer.profilePhotoUrl,
      );
      _ensureAvatarIcon(
        key: peerKey,
        name: peer.displayName,
        imageUrl: peer.profilePhotoUrl,
      );

      markers.add(
        Marker(
          markerId: MarkerId(peer.id),
          position: point,
          anchor: const Offset(0.5, 1.0),
          zIndexInt: 1,
          icon: _avatarIcons[peerKey] ??
              BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueAzure),
          infoWindow: InfoWindow(
            title: peer.displayName,
            snippet: peer.companyName != null && peer.companyName!.isNotEmpty
                ? '${peer.companyName} • ${peer.distanceKm.toStringAsFixed(1)} km'
                : '${peer.distanceKm.toStringAsFixed(1)} km away',
            onTap: () {
              NearMeDirectionsSheet.show(
                context,
                peer: peer,
                userLatitude: state.userLatitude,
                userLongitude: state.userLongitude,
              );
            },
          ),
          onTap: () {
            NearMeDirectionsSheet.show(
              context,
              peer: peer,
              userLatitude: state.userLatitude,
              userLongitude: state.userLongitude,
            );
          },
        ),
      );
    }

    return markers;
  }

  Set<Circle> _buildGoogleCircles(NearMeState state, LatLng center) {
    final circles = <Circle>{};
    final radiusKm = state.selectedRadiusKm ?? 50;
    final radiusMeters = (radiusKm * 1000).toDouble();

    circles.add(
      Circle(
        circleId: const CircleId('search_radius'),
        center: center,
        radius: radiusMeters,
        fillColor: AppColor.primaryBlue.withValues(alpha: 0.08),
        strokeColor: AppColor.primaryBlue.withValues(alpha: 0.35),
        strokeWidth: 2,
      ),
    );

    return circles;
  }

  Widget _buildEmptyState() {
    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 60, horizontal: 20),
        alignment: Alignment.center,
        child: const Column(
          children: [
            Icon(
              Icons.location_off_outlined,
              size: 48,
              color: AppColor.lightTextDisabled,
            ),
            SizedBox(height: 12),
            Text(
              'No peers found nearby',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: AppColor.lightTextPrimary,
              ),
            ),
            SizedBox(height: 4),
            Text(
              'Try increasing the search radius to discover more peers.',
              style: TextStyle(
                fontSize: 13,
                color: AppColor.lightTextSecondary,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

class _FullScreenNearMeMap extends StatelessWidget {
  final LatLng center;
  final Set<Marker> markers;
  final Set<Circle> circles;

  const _FullScreenNearMeMap({
    required this.center,
    required this.markers,
    required this.circles,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Nearby Peers Map'),
        leading: IconButton(
          tooltip: 'Close map',
          onPressed: () => Navigator.pop(context),
          icon: const Icon(Icons.close_rounded),
        ),
      ),
      body: GoogleMap(
        initialCameraPosition: CameraPosition(target: center, zoom: 13.5),
        markers: markers,
        circles: circles,
        myLocationEnabled: true,
        myLocationButtonEnabled: true,
        zoomControlsEnabled: true,
        mapToolbarEnabled: false,
        compassEnabled: true,
      ),
    );
  }
}
