import 'package:equatable/equatable.dart';
import 'package:geolocator/geolocator.dart';
import 'package:unity/features/geo_nearby/domain/entities/geo_peer.dart';

abstract class GeoNearbyEvent extends Equatable {
  const GeoNearbyEvent();

  @override
  List<Object?> get props => [];
}

class InitializeGeoNearbyEvent extends GeoNearbyEvent {}

class FetchNearbyPeersEvent extends GeoNearbyEvent {
  final double radiusKm;
  const FetchNearbyPeersEvent({this.radiusKm = 100.0});

  @override
  List<Object?> get props => [radiusKm];
}

class UpdateUserLocationEvent extends GeoNearbyEvent {
  final Position position;
  const UpdateUserLocationEvent(this.position);

  @override
  List<Object?> get props => [position];
}

class ToggleVisibilityEvent extends GeoNearbyEvent {
  final bool isVisible;
  const ToggleVisibilityEvent(this.isVisible);

  @override
  List<Object?> get props => [isVisible];
}

class SelectPeerEvent extends GeoNearbyEvent {
  final GeoPeer? peer;
  const SelectPeerEvent(this.peer);

  @override
  List<Object?> get props => [peer];
}

class GetDirectionsEvent extends GeoNearbyEvent {
  final GeoPeer peer;
  const GetDirectionsEvent(this.peer);

  @override
  List<Object?> get props => [peer];
}

class ClearDirectionsEvent extends GeoNearbyEvent {}

class StartNavigationEvent extends GeoNearbyEvent {}

class OpenSettingsEvent extends GeoNearbyEvent {}

class OpenLocationSettingsEvent extends GeoNearbyEvent {}
