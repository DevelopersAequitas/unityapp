import 'dart:async';
import 'dart:ui' as ui;
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:unity/features/profile/presentation/screens/member_profile_screen.dart';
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

  Future<void> _updateInfoCardPosition(LatLng position) async {
    final GoogleMapController controller = await _controller.future;
    await controller.getScreenCoordinate(position);

    if (mounted) {
      setState(() {});
    }
  }

  Future<void> _generateMarkers(List<dynamic> peers) async {
    if (_isGeneratingMarkers) return;
    _isGeneratingMarkers = true;

    for (var peer in peers) {
      if (!_customMarkers.containsKey(peer.id)) {
        final icon = await _createCircularMarker(
          peer.profilePhotoUrl,
          peer.displayName,
        );
        if (mounted) {
          setState(() {
            _customMarkers[peer.id] = icon;
          });
        }
      }
    }
    _isGeneratingMarkers = false;
  }

  Future<BitmapDescriptor> _createCircularMarker(
    String? imageUrl,
    String displayName,
  ) async {
    const double size = 100.0;
    const double borderSize = 6.0;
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
        final http.Response response = await http.get(Uri.parse(imageUrl));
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
    return BitmapDescriptor.fromBytes(byteData!.buffer.asUint8List());
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<GeoNearbyBloc, GeoNearbyState>(
      listener: (context, state) {
        if (state is GeoNearbySuccess) {
          if (state.userPosition != null) {
            _moveCamera(
              state.userPosition!.latitude,
              state.userPosition!.longitude,
            );
          }

          if (state.selectedPeer != null) {
            _moveCamera(
              state.selectedPeer!.latitude,
              state.selectedPeer!.longitude,
              zoom: 16,
            );
            _updateInfoCardPosition(
              LatLng(
                state.selectedPeer!.latitude,
                state.selectedPeer!.longitude,
              ),
            );
          }

          // Trigger marker generation for new peers
          _generateMarkers(state.peers);

          _moveCamera(
            state.userPosition?.latitude ?? 23.0225,
            state.userPosition?.longitude ?? 72.5714,
          );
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

            // 10 KM Radius Circle
            if (!state.isShowingDirections) {
              circles.add(
                Circle(
                  circleId: const CircleId('radius_10km'),
                  center: LatLng(
                    state.userPosition!.latitude,
                    state.userPosition!.longitude,
                  ),
                  radius: 10000, // 10 KM in meters
                  fillColor: AppColor.primary.withValues(alpha: 0.1),
                  strokeColor: AppColor.primary.withValues(alpha: 0.5),
                  strokeWidth: 2,
                ),
              );
            }
          }

          // Peer Markers
          for (var peer in state.peers) {
            _generateMarkers(state.peers);

            markers.add(
              Marker(
                markerId: MarkerId(peer.id),
                position: LatLng(peer.latitude, peer.longitude),
                icon:
                    _customMarkers[peer.id] ??
                    BitmapDescriptor.defaultMarkerWithHue(
                      state.selectedPeer?.id == peer.id
                          ? BitmapDescriptor.hueYellow
                          : BitmapDescriptor.hueAzure,
                    ),
                onTap: () {
                  context.read<GeoNearbyBloc>().add(SelectPeerEvent(peer));
                },
                infoWindow: InfoWindow(
                  title: peer.displayName.toUpperCase(),
                  snippet: peer.companyName ?? '',
                  onTap: () {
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
