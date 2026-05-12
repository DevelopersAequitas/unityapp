import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:geolocator/geolocator.dart';
import 'package:unity/features/geo_nearby/domain/usecases/get_nearby_peers_usecase.dart';
import 'package:unity/features/geo_nearby/domain/usecases/toggle_geo_visibility_usecase.dart';
import 'package:unity/features/geo_nearby/domain/usecases/update_location_usecase.dart';
import 'package:unity/features/geo_nearby/presentation/bloc/geo_nearby_event.dart';
import 'package:unity/features/geo_nearby/presentation/bloc/geo_nearby_state.dart';
import 'package:unity/services/location_service.dart';

class GeoNearbyBloc extends Bloc<GeoNearbyEvent, GeoNearbyState> {
  final GetNearbyPeersUseCase getNearbyPeersUseCase;
  final UpdateLocationUseCase updateLocationUseCase;
  final ToggleGeoVisibilityUseCase toggleGeoVisibilityUseCase;
  final LocationService locationService;

  StreamSubscription<Position>? _locationSubscription;

  GeoNearbyBloc({
    required this.getNearbyPeersUseCase,
    required this.updateLocationUseCase,
    required this.toggleGeoVisibilityUseCase,
    required this.locationService,
  }) : super(GeoNearbyInitial()) {
    on<InitializeGeoNearbyEvent>(_onInitialize);
    on<FetchNearbyPeersEvent>(_onFetchNearbyPeers);
    on<UpdateUserLocationEvent>(_onUpdateUserLocation);
    on<ToggleVisibilityEvent>(_onToggleVisibility);
    on<SelectPeerEvent>(_onSelectPeer);
    on<OpenSettingsEvent>(_onOpenSettings);
    on<OpenLocationSettingsEvent>(_onOpenLocationSettings);
  }

  Future<void> _onInitialize(
    InitializeGeoNearbyEvent event,
    Emitter<GeoNearbyState> emit,
  ) async {
    emit(GeoNearbyLoading());

    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      emit(const GeoNearbyPermissionDenied('Location services are disabled. Please enable them to see nearby peers.', isServiceDisabled: true));
      return;
    }

    final hasPermission = await locationService.handlePermission();
    if (!hasPermission) {
      emit(const GeoNearbyPermissionDenied('Location permission is required to see nearby peers.'));
      return;
    }

    final position = await locationService.getCurrentLocation();
    if (position != null) {
      add(UpdateUserLocationEvent(position));
      
      // Start listening to location updates
      _locationSubscription?.cancel();
      _locationSubscription = locationService.getLocationStream().listen((pos) {
        add(UpdateUserLocationEvent(pos));
      });
      
      // Initial fetch
      add(const FetchNearbyPeersEvent());
    } else {
      emit(const GeoNearbyError('Could not fetch current location. Make sure your GPS is on.'));
    }
  }

  Future<void> _onFetchNearbyPeers(
    FetchNearbyPeersEvent event,
    Emitter<GeoNearbyState> emit,
  ) async {
    try {
      final peers = await getNearbyPeersUseCase(radiusKm: event.radiusKm);
      
      if (state is GeoNearbySuccess) {
        emit((state as GeoNearbySuccess).copyWith(peers: peers));
      } else if (state is GeoNearbyLoading || state is GeoNearbyInitial) {
        // This might happen if location was updated but first fetch hadn't completed
        // But usually we transition to Success after getting location
      }
    } catch (e) {
      if (state is GeoNearbySuccess) {
        emit((state as GeoNearbySuccess).copyWith(errorMessage: e.toString()));
      } else {
        emit(GeoNearbyError(e.toString()));
      }
    }
  }

  Future<void> _onUpdateUserLocation(
    UpdateUserLocationEvent event,
    Emitter<GeoNearbyState> emit,
  ) async {
    try {
      // Update backend
      await updateLocationUseCase(event.position.latitude, event.position.longitude);
      
      if (state is GeoNearbySuccess) {
        emit((state as GeoNearbySuccess).copyWith(userPosition: event.position));
      } else {
        emit(GeoNearbySuccess(userPosition: event.position));
      }
    } catch (e) {
      // Even if update backend fails, we still want to show user location on map if possible
      if (state is GeoNearbySuccess) {
         emit((state as GeoNearbySuccess).copyWith(userPosition: event.position));
      } else {
         emit(GeoNearbySuccess(userPosition: event.position));
      }
    }
  }

  Future<void> _onToggleVisibility(
    ToggleVisibilityEvent event,
    Emitter<GeoNearbyState> emit,
  ) async {
    if (state is! GeoNearbySuccess) return;
    final currentState = state as GeoNearbySuccess;

    try {
      await toggleGeoVisibilityUseCase(event.isVisible);
      emit(currentState.copyWith(isVisible: event.isVisible));
    } catch (e) {
      emit(currentState.copyWith(errorMessage: e.toString()));
    }
  }

  void _onSelectPeer(
    SelectPeerEvent event,
    Emitter<GeoNearbyState> emit,
  ) {
    if (state is! GeoNearbySuccess) return;
    final currentState = state as GeoNearbySuccess;
    
    if (event.peer == null) {
      emit(currentState.clearSelection());
    } else {
      emit(currentState.copyWith(selectedPeer: event.peer));
    }
  }

  Future<void> _onOpenSettings(
    OpenSettingsEvent event,
    Emitter<GeoNearbyState> emit,
  ) async {
    await locationService.openSettings();
  }

  Future<void> _onOpenLocationSettings(
    OpenLocationSettingsEvent event,
    Emitter<GeoNearbyState> emit,
  ) async {
    await locationService.openLocationSettings();
  }

  @override
  Future<void> close() {
    _locationSubscription?.cancel();
    return super.close();
  }
}
