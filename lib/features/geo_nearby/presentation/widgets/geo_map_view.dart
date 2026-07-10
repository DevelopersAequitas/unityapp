import 'dart:async';
import 'dart:ui' as ui;
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:unity/features/profile/presentation/screens/member_profile_screen.dart';
import 'package:unity/features/profile/presentation/screens/profile_screen.dart';
import 'package:unity/features/peers/presentation/bloc/peers_bloc.dart';
import 'package:unity/features/peers/presentation/bloc/peers_state.dart';
import 'package:unity/features/profile/presentation/bloc/profile_bloc.dart';
import 'package:unity/features/profile/presentation/bloc/profile_state.dart';
import 'package:unity/features/geo_nearby/presentation/bloc/geo_nearby_bloc.dart';
import 'package:unity/features/geo_nearby/presentation/bloc/geo_nearby_event.dart';
import 'package:unity/features/geo_nearby/presentation/bloc/geo_nearby_state.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:http/http.dart' as http;

class GeoMapView extends StatefulWidget {
  const GeoMapView({super.key});

  @override
  State<GeoMapView> createState() => _GeoMapViewState();
}

class _GeoMapViewState extends State<GeoMapView> {
  final Completer<GoogleMapController> _controller =
      Completer<GoogleMapController>();
  final Map<String, BitmapDescriptor> _customMarkers = {};
  bool _isGeneratingMarkers = false;
  LatLng? _lastCenteredPosition;
  String? _lastSelectedPeerId;

  Future<void> _generateMarkers(List<dynamic> peers) async {
    if (_isGeneratingMarkers) return;
    _isGeneratingMarkers = true;

    final List<dynamic> missingPeers = peers
        .where((peer) => !_customMarkers.containsKey(peer.id))
        .toList();

    if (missingPeers.isEmpty) {
      _isGeneratingMarkers = false;
      return;
    }

    try {
      final List<MapEntry<String, BitmapDescriptor>> results = await Future.wait(
        missingPeers.map((peer) async {
          try {
            final icon = await _createCircularMarker(
              peer.profilePhotoUrl,
              peer.displayName,
            ).timeout(const Duration(seconds: 3));
            return MapEntry(peer.id, icon);
          } catch (e) {
            debugPrint('Error loading marker image for ${peer.displayName}: $e');
            // Return default fallback marker icon on failure
            final fallbackIcon = BitmapDescriptor.defaultMarkerWithHue(
              BitmapDescriptor.hueAzure,
            );
            return MapEntry(peer.id, fallbackIcon);
          }
        }),
      );

      if (mounted) {
        setState(() {
          for (var entry in results) {
            _customMarkers[entry.key] = entry.value;
          }
        });
      }
    } catch (e) {
      debugPrint('Error generating markers batch: $e');
    } finally {
      _isGeneratingMarkers = false;
    }
  }

  Future<BitmapDescriptor> _createCircularMarker(
    String? imageUrl,
    String displayName,
  ) async {
    const double size = 40.0;
    const double borderSize = 3.0;
    final ui.PictureRecorder pictureRecorder = ui.PictureRecorder();
    final Canvas canvas = Canvas(pictureRecorder);
    final Paint paint = Paint()..isAntiAlias = true;

    // Draw White Border Circle
    paint.color = Colors.white;
    canvas.drawCircle(const Offset(size / 2, size / 2), size / 2, paint);

    // Draw Inner Primary Circle
    paint.color = AppColor.primary;
    canvas.drawCircle(const Offset(size / 2, size / 2), (size / 2) - 2, paint);

    // Clip for Image or Initial
    final Path path = Path()
      ..addOval(
        Rect.fromLTWH(
          borderSize,
          borderSize,
          size - (borderSize * 2),
          size - (borderSize * 2),
        ),
      );
    canvas.clipPath(path);

    // Try Load Image
    ui.Image? image;
    if (imageUrl != null && imageUrl.isNotEmpty) {
      try {
        final http.Response response = await http.get(Uri.parse(imageUrl))
            .timeout(const Duration(seconds: 3));
        if (response.statusCode == 200) {
          final Uint8List bytes = response.bodyBytes;
          final Completer<ui.Image> completer = Completer();
          ui.decodeImageFromList(
            bytes,
            (ui.Image img) => completer.complete(img),
          );
          image = await completer.future;
        }
      } catch (e) {
        debugPrint('Error loading marker image: $e');
      }
    }

    if (image != null) {
      final Size imageSize = Size(
        image.width.toDouble(),
        image.height.toDouble(),
      );
      final Rect src = Offset.zero & imageSize;
      final Rect dst = Rect.fromLTWH(
        borderSize,
        borderSize,
        size - (borderSize * 2),
        size - (borderSize * 2),
      );
      canvas.drawImageRect(image, src, dst, paint);
    } else {
      // Fallback: Initial of name
      paint.color = AppColor.primaryUltraLight;
      canvas.drawRect(Rect.fromLTWH(0, 0, size, size), paint);

      final String initial = displayName.isNotEmpty
          ? displayName[0].toUpperCase()
          : '?';
      final TextPainter textPainter = TextPainter(
        text: TextSpan(
          text: initial,
          style: const TextStyle(
            color: AppColor.primary,
            fontSize: 40,
            fontWeight: FontWeight.bold,
          ),
        ),
        textDirection: TextDirection.ltr,
      );
      textPainter.layout();
      textPainter.paint(
        canvas,
        Offset(
          (size / 2) - (textPainter.width / 2),
          (size / 2) - (textPainter.height / 2),
        ),
      );
    }

    final ui.Image markerImage = await pictureRecorder.endRecording().toImage(
      size.toInt(),
      size.toInt(),
    );
    final ByteData? byteData = await markerImage.toByteData(
      format: ui.ImageByteFormat.png,
    );
    return BitmapDescriptor.bytes(byteData!.buffer.asUint8List());
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<GeoNearbyBloc, GeoNearbyState>(
      listener: (context, state) {
        if (state is GeoNearbySuccess) {
          // Center on selected peer if selected peer changed
          if (state.selectedPeer != null) {
            if (_lastSelectedPeerId != state.selectedPeer!.id) {
              _lastSelectedPeerId = state.selectedPeer!.id;
              _moveCamera(
                state.selectedPeer!.latitude,
                state.selectedPeer!.longitude,
                zoom: 16,
              );
            }
          } else {
            // Selected peer became null
            if (_lastSelectedPeerId != null) {
              _lastSelectedPeerId = null;
              if (state.userPosition != null) {
                _moveCamera(
                  state.userPosition!.latitude,
                  state.userPosition!.longitude,
                  zoom: 14,
                );
              }
            }

            // Center on user position on first load
            if (state.userPosition != null && _lastCenteredPosition == null) {
              _lastCenteredPosition = LatLng(
                state.userPosition!.latitude,
                state.userPosition!.longitude,
              );
              _moveCamera(
                state.userPosition!.latitude,
                state.userPosition!.longitude,
                zoom: 14,
              );
            }
          }

          // Trigger marker generation for new peers (non-blocking)
          _generateMarkers(state.peers);
        }
      },
      builder: (context, state) {
        Set<Marker> markers = {};
        Set<Circle> circles = {};
        Set<Polyline> polylines = {};

        if (state is GeoNearbySuccess) {
          // Polylines for Directions
          if (state.isShowingDirections && state.polylinePoints.isNotEmpty) {
            polylines.add(
              Polyline(
                polylineId: const PolylineId('directions'),
                points: state.polylinePoints,
                color: AppColor.primary,
                width: 5,
                jointType: JointType.round,
                startCap: Cap.roundCap,
                endCap: Cap.roundCap,
              ),
            );
          }

          // User Marker
          if (state.userPosition != null) {
            markers.add(
              Marker(
                markerId: const MarkerId('current_user'),
                position: LatLng(
                  state.userPosition!.latitude,
                  state.userPosition!.longitude,
                ),
                icon: BitmapDescriptor.defaultMarkerWithHue(
                  BitmapDescriptor.hueGreen,
                ),
                infoWindow: const InfoWindow(title: 'You (Online)'),
              ),
            );


          }

          // Peer Markers and circles
          for (var peer in state.peers) {
            // Circle overlay removed – profile image marker provides visual focus


            markers.add(
              Marker(
                markerId: MarkerId(peer.id),
                position: LatLng(peer.latitude, peer.longitude),
                icon: _customMarkers[peer.id] ??
                    BitmapDescriptor.defaultMarkerWithHue(
                      state.selectedPeer?.id == peer.id
                          ? BitmapDescriptor.hueYellow
                          : BitmapDescriptor.hueAzure,
                    ),
                onTap: () {
                  context.read<GeoNearbyBloc>().add(SelectPeerEvent(peer));
                },
                infoWindow: InfoWindow(
                  title: '${peer.displayName.toUpperCase()} (${peer.lifeImpactedCount ?? 0})',
                  snippet: '${peer.companyName != null && peer.companyName!.isNotEmpty ? peer.companyName! : ''}${peer.city != null && peer.city!.isNotEmpty ? (peer.companyName != null && peer.companyName!.isNotEmpty ? ' • ' : '') + peer.city! : ''}',
                  onTap: () {
                    String? currentUserId;
                    try {
                      final peersState = context.read<PeersBloc>().state;
                      if (peersState is PeersLoaded) {
                        currentUserId = peersState.currentUserId;
                      }
                    } catch (_) {}
                    try {
                      if (currentUserId == null) {
                        final profileState = context.read<ProfileBloc>().state;
                        if (profileState is ProfileSuccess) {
                          currentUserId = profileState.profile.id;
                        }
                      }
                    } catch (_) {}

                    if (currentUserId != null && peer.id == currentUserId) {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const ProfileScreen(isOwnProfile: true),
                        ),
                      );
                      return;
                    }

                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) =>
                            MemberProfileScreen(memberId: peer.id),
                      ),
                    );
                  },
                ),
              ),
            );
          }
        }

        return GoogleMap(
          mapType: MapType.normal,
          initialCameraPosition: const CameraPosition(
            target: LatLng(23.0225, 72.5714), // Default fallback (Ahmedabad)
            zoom: 12,
          ),
          markers: markers,
          circles: circles,
          polylines: const {},
          myLocationEnabled: false, // We use our own marker
          myLocationButtonEnabled: false,
          zoomControlsEnabled: false,
          onMapCreated: (GoogleMapController controller) {
            _controller.complete(controller);
          },
          onTap: (_) {
            context.read<GeoNearbyBloc>().add(const SelectPeerEvent(null));
          },
        );
      },
    );
  }

  Future<void> _moveCamera(double lat, double lng,
      {double zoom = 14, double tilt = 0, double bearing = 0}) async {
    final GoogleMapController controller = await _controller.future;
    controller.animateCamera(
      CameraUpdate.newCameraPosition(
        CameraPosition(
            target: LatLng(lat, lng), zoom: zoom, tilt: tilt, bearing: bearing),
      ),
    );
  }
}
