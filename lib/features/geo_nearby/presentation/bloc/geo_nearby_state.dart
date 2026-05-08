// import 'package:equatable/equatable.dart';
// import 'package:geolocator/geolocator.dart';
// import 'package:unity/features/geo_nearby/domain/entities/geo_peer.dart';

// abstract class GeoNearbyState extends Equatable {
//   const GeoNearbyState();

//   @override
//   List<Object?> get props => [];
// }

// class GeoNearbyInitial extends GeoNearbyState {}

// class GeoNearbyLoading extends GeoNearbyState {}

// class GeoNearbyPermissionDenied extends GeoNearbyState {
//   final String message;
//   const GeoNearbyPermissionDenied(this.message);

//   @override
//   List<Object?> get props => [message];
// }

// class GeoNearbySuccess extends GeoNearbyState {
//   final List<GeoPeer> peers;
//   final Position? userPosition;
//   final GeoPeer? selectedPeer;
//   final bool isVisible;
//   final String? errorMessage;

//   const GeoNearbySuccess({
//     this.peers = const [],
//     this.userPosition,
//     this.selectedPeer,
//     this.isVisible = true,
//     this.errorMessage,
//   });

//   GeoNearbySuccess copyWith({
//     List<GeoPeer>? peers,
//     Position? userPosition,
//     GeoPeer? selectedPeer,
//     bool? isVisible,
//     String? errorMessage,
//   }) {
//     return GeoNearbySuccess(
//       peers: peers ?? this.peers,
//       userPosition: userPosition ?? this.userPosition,
//       selectedPeer: selectedPeer == null && this.selectedPeer != null ? this.selectedPeer : selectedPeer ?? this.selectedPeer,
//       isVisible: isVisible ?? this.isVisible,
//       errorMessage: errorMessage,
//     );
//   }
  
//   // Custom copyWith to allow setting selectedPeer to null
//   GeoNearbySuccess clearSelection() {
//     return GeoNearbySuccess(
//       peers: peers,
//       userPosition: userPosition,
//       selectedPeer: null,
//       isVisible: isVisible,
//       errorMessage: errorMessage,
//     );
//   }

//   @override
//   List<Object?> get props => [peers, userPosition, selectedPeer, isVisible, errorMessage];
// }

// class GeoNearbyError extends GeoNearbyState {
//   final String message;
//   const GeoNearbyError(this.message);

//   @override
//   List<Object?> get props => [message];
// }
