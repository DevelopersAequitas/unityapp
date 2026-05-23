import 'package:equatable/equatable.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:unity/features/geo_nearby/domain/entities/geo_peer.dart';

abstract class GeoNearbyState extends Equatable {
  const GeoNearbyState();

  @override
  List<Object?> get props => [];
}

class GeoNearbyInitial extends GeoNearbyState {}

class GeoNearbyLoading extends GeoNearbyState {}

class GeoNearbyPermissionDenied extends GeoNearbyState {
  final String message;
  final bool isServiceDisabled;
  const GeoNearbyPermissionDenied(this.message, {this.isServiceDisabled = false});

  @override
  List<Object?> get props => [message, isServiceDisabled];
}

class GeoNearbySuccess extends GeoNearbyState {
  final List<GeoPeer> peers;
  final Position? userPosition;
  final GeoPeer? selectedPeer;
  final bool isVisible;
  final String? errorMessage;
  final List<LatLng> polylinePoints;
  final bool isShowingDirections;
  final bool isNavigating;
  final bool isRefreshing;

  const GeoNearbySuccess({
    this.peers = const [],
    this.userPosition,
    this.selectedPeer,
    this.isVisible = true,
    this.errorMessage,
    this.polylinePoints = const [],
    this.isShowingDirections = false,
    this.isNavigating = false,
    this.isRefreshing = false,
  });

  GeoNearbySuccess copyWith({
    List<GeoPeer>? peers,
    Position? userPosition,
    GeoPeer? selectedPeer,
    bool? isVisible,
    String? errorMessage,
    List<LatLng>? polylinePoints,
    bool? isShowingDirections,
    bool? isNavigating,
    bool? isRefreshing,
  }) {
    return GeoNearbySuccess(
      peers: peers ?? this.peers,
      userPosition: userPosition ?? this.userPosition,
      selectedPeer: selectedPeer == null && this.selectedPeer != null
          ? this.selectedPeer
          : selectedPeer ?? this.selectedPeer,
      isVisible: isVisible ?? this.isVisible,
      errorMessage: errorMessage,
      polylinePoints: polylinePoints ?? this.polylinePoints,
      isShowingDirections: isShowingDirections ?? this.isShowingDirections,
      isNavigating: isNavigating ?? this.isNavigating,
      isRefreshing: isRefreshing ?? this.isRefreshing,
    );
  }

  // Custom copyWith to allow setting selectedPeer to null
  GeoNearbySuccess clearSelection() {
    return GeoNearbySuccess(
      peers: peers,
      userPosition: userPosition,
      selectedPeer: null,
      isVisible: isVisible,
      errorMessage: errorMessage,
      polylinePoints: const [],
      isShowingDirections: false,
      isNavigating: false,
      isRefreshing: false,
    );
  }

  @override
  List<Object?> get props => [
        peers,
        userPosition,
        selectedPeer,
        isVisible,
        errorMessage,
        polylinePoints,
        isShowingDirections,
        isNavigating,
        isRefreshing,
      ];
}

class GeoNearbyError extends GeoNearbyState {
  final String message;
  const GeoNearbyError(this.message);

  @override
  List<Object?> get props => [message];
}
