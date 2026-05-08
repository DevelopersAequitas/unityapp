// import 'dart:async';
// import 'package:flutter/material.dart';
// import 'package:flutter_bloc/flutter_bloc.dart';
// import 'package:google_maps_flutter/google_maps_flutter.dart';
// import 'package:unity/features/geo_nearby/domain/entities/geo_peer.dart';
// import 'package:unity/features/geo_nearby/presentation/bloc/geo_nearby_bloc.dart';
// import 'package:unity/features/geo_nearby/presentation/bloc/geo_nearby_event.dart';
// import 'package:unity/features/geo_nearby/presentation/bloc/geo_nearby_state.dart';
// import 'package:unity/theme/color/app_color.dart';

// class GeoMapView extends StatefulWidget {
//   const GeoMapView({super.key});

//   @override
//   State<GeoMapView> createState() => _GeoMapViewState();
// }

// class _GeoMapViewState extends State<GeoMapView> {
//   final Completer<GoogleMapController> _controller = Completer<GoogleMapController>();
//   bool _isInitialCameraSet = false;

//   @override
//   Widget build(BuildContext context) {
//     return BlocConsumer<GeoNearbyBloc, GeoNearbyState>(
//       listener: (context, state) {
//         if (state is GeoNearbySuccess) {
//           if (!_isInitialCameraSet && state.userPosition != null) {
//             _moveCamera(state.userPosition!.latitude, state.userPosition!.longitude);
//             _isInitialCameraSet = true;
//           }

//           if (state.selectedPeer != null) {
//             _moveCamera(state.selectedPeer!.latitude, state.selectedPeer!.longitude, zoom: 16);
//           }
//         }
//       },
//       builder: (context, state) {
//         Set<Marker> markers = {};
//         Set<Circle> circles = {};

//         if (state is GeoNearbySuccess) {
//           // User Marker
//           if (state.userPosition != null) {
//             markers.add(
//               Marker(
//                 markerId: const MarkerId('current_user'),
//                 position: LatLng(state.userPosition!.latitude, state.userPosition!.longitude),
//                 icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueAzure),
//                 infoWindow: const InfoWindow(title: 'You are here'),
//               ),
//             );

//             // 10 KM Radius Circle
//             circles.add(
//               Circle(
//                 circleId: const CircleId('radius_10km'),
//                 center: LatLng(state.userPosition!.latitude, state.userPosition!.longitude),
//                 radius: 10000, // 10 KM in meters
//                 fillColor: AppColor.primary.withValues(alpha: 0.1),
//                 strokeColor: AppColor.primary.withValues(alpha: 0.5),
//                 strokeWidth: 2,
//               ),
//             );
//           }

//           // Peer Markers
//           for (var peer in state.peers) {
//             markers.add(
//               Marker(
//                 markerId: MarkerId(peer.id),
//                 position: LatLng(peer.latitude, peer.longitude),
//                 icon: BitmapDescriptor.defaultMarkerWithHue(
//                   state.selectedPeer?.id == peer.id ? BitmapDescriptor.hueYellow : BitmapDescriptor.hueRed,
//                 ),
//                 onTap: () {
//                   context.read<GeoNearbyBloc>().add(SelectPeerEvent(peer));
//                 },
//                 infoWindow: InfoWindow(
//                   title: peer.displayName,
//                   snippet: '${peer.distanceKm.toStringAsFixed(1)} KM away',
//                 ),
//               ),
//             );
//           }
//         }

//         return GoogleMap(
//           mapType: MapType.normal,
//           initialCameraPosition: const CameraPosition(
//             target: LatLng(23.0225, 72.5714), // Default fallback (Ahmedabad)
//             zoom: 12,
//           ),
//           markers: markers,
//           circles: circles,
//           myLocationEnabled: false, // We use our own marker
//           myLocationButtonEnabled: false,
//           zoomControlsEnabled: false,
//           onMapCreated: (GoogleMapController controller) {
//             _controller.complete(controller);
//           },
//           onTap: (_) {
//             context.read<GeoNearbyBloc>().add(const SelectPeerEvent(null));
//           },
//         );
//       },
//     );
//   }

//   Future<void> _moveCamera(double lat, double lng, {double zoom = 14}) async {
//     final GoogleMapController controller = await _controller.future;
//     controller.animateCamera(
//       CameraUpdate.newCameraPosition(
//         CameraPosition(
//           target: LatLng(lat, lng),
//           zoom: zoom,
//         ),
//       ),
//     );
//   }
// }
