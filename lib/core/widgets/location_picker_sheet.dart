import 'dart:async';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:permission_handler/permission_handler.dart';

import '../constants/api_endpoints.dart';
import '../theme/app_color.dart';
import '../theme/app_typography.dart';
import 'primary_pill_button.dart';

class LocationPickerResult {
  final String address;
  final double latitude;
  final double longitude;
  final String? pincode;

  /// Short name of the place, without the address when it is known.
  final String? name;
  final String? fullAddress;

  /// Google's ID, only for a place chosen from the search results.
  final String? placeId;

  const LocationPickerResult({
    required this.address,
    required this.latitude,
    required this.longitude,
    this.pincode,
    this.name,
    this.fullAddress,
    this.placeId,
  });
}

class LocationPickerSheet extends StatefulWidget {
  final double? initialLatitude;
  final double? initialLongitude;
  final String? initialAddress;
  final bool autoLocateOnOpen;

  const LocationPickerSheet({
    super.key,
    this.initialLatitude,
    this.initialLongitude,
    this.initialAddress,
    this.autoLocateOnOpen = true,
  });

  static Future<LocationPickerResult?> show(
    BuildContext context, {
    double? initialLatitude,
    double? initialLongitude,
    String? initialAddress,
    bool autoLocateOnOpen = true,
  }) {
    return showModalBottomSheet<LocationPickerResult>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => LocationPickerSheet(
        initialLatitude: initialLatitude,
        initialLongitude: initialLongitude,
        initialAddress: initialAddress,
        autoLocateOnOpen: autoLocateOnOpen,
      ),
    );
  }

  @override
  State<LocationPickerSheet> createState() => _LocationPickerSheetState();
}

class _LocationPickerSheetState extends State<LocationPickerSheet>
    with WidgetsBindingObserver {
  static const String _googleApiKey = ApiEndpoints.googleMapsApiKey;

  final Completer<GoogleMapController> _mapController =
      Completer<GoogleMapController>();
  final TextEditingController _searchController = TextEditingController();
  final Dio _dio = Dio();

  // Default coordinate (New Delhi) until resolved
  LatLng _cameraPosition = const LatLng(28.6139, 77.2090);
  LatLng? _selectedLatLng;

  String _formattedAddress = 'Fetching address...';
  String _placeName = '';
  String? _currentPincode;
  bool _isLoadingAddress = false;
  bool _isLocatingUser = false;
  bool _isUserSelectedPlace = false;
  String? _searchedName;
  String? _searchedPlaceId;

  List<Map<String, dynamic>> _searchResults = [];
  Timer? _debounceTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    if (widget.initialLatitude != null && widget.initialLongitude != null) {
      _cameraPosition = LatLng(
        widget.initialLatitude!,
        widget.initialLongitude!,
      );
      _selectedLatLng = _cameraPosition;
      if (widget.initialAddress != null && widget.initialAddress!.isNotEmpty) {
        _searchController.text = widget.initialAddress!;
        _placeName = widget.initialAddress!;
        _formattedAddress = widget.initialAddress!;
      } else {
        _reverseGeocode(_cameraPosition);
      }
    } else if (widget.autoLocateOnOpen) {
      _getUserCurrentLocation();
    } else {
      _reverseGeocode(_cameraPosition);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _debounceTimer?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _selectedLatLng == null) {
      _checkAndLocateIfPermissionGranted();
    }
  }

  Future<void> _checkAndLocateIfPermissionGranted() async {
    try {
      final status = await Permission.location.status;
      if (status.isGranted || status.isLimited) {
        _getUserCurrentLocation();
      }
    } catch (_) {}
  }

  void _showEnableGpsDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Enable Location (GPS)', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
        content: const Text('Please turn on device location (GPS) to accurately detect your delivery address.', style: TextStyle(fontSize: 14)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              Geolocator.openLocationSettings();
            },
            style: ElevatedButton.styleFrom(backgroundColor: AppColor.primaryBlue, foregroundColor: Colors.white),
            child: const Text('Enable GPS'),
          ),
        ],
      ),
    );
  }

  void _showPermissionSettingsDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Location Permission Required', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
        content: const Text('Location access is required to detect your delivery address. Please allow it in settings.', style: TextStyle(fontSize: 14)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              openAppSettings();
            },
            style: ElevatedButton.styleFrom(backgroundColor: AppColor.primaryBlue, foregroundColor: Colors.white),
            child: const Text('Open Settings'),
          ),
        ],
      ),
    );
  }

  Future<void> _getUserCurrentLocation() async {
    if (!mounted) return;
    setState(() => _isLocatingUser = true);

    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        if (mounted) {
          setState(() => _isLocatingUser = false);
          _showEnableGpsDialog();
          await _reverseGeocode(_cameraPosition);
        }
        return;
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.deniedForever) {
        if (mounted) {
          setState(() => _isLocatingUser = false);
          _showPermissionSettingsDialog();
          await _reverseGeocode(_cameraPosition);
        }
        return;
      }

      if (permission == LocationPermission.denied) {
        if (mounted) {
          setState(() => _isLocatingUser = false);
          await _reverseGeocode(_cameraPosition);
        }
        return;
      }

      // Fast instant last known position check (<100ms)
      try {
        final lastKnown = await Geolocator.getLastKnownPosition();
        if (lastKnown != null && mounted) {
          final target = LatLng(lastKnown.latitude, lastKnown.longitude);
          _cameraPosition = target;
          _selectedLatLng = target;

          if (_mapController.isCompleted && mounted) {
            final controller = await _mapController.future;
            controller.animateCamera(
              CameraUpdate.newCameraPosition(
                CameraPosition(target: target, zoom: 16.5),
              ),
            );
          }
          if (mounted) {
            setState(() => _isLocatingUser = false);
            unawaited(_reverseGeocode(target));
          }
          return;
        }
      } catch (_) {}

      // Fresh GPS fix with timeout
      Position? pos;
      try {
        pos = await Geolocator.getCurrentPosition(
          locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.medium,
            timeLimit: Duration(seconds: 4),
          ),
        );
      } catch (_) {}

      if (pos != null && mounted) {
        final target = LatLng(pos.latitude, pos.longitude);
        _cameraPosition = target;
        _selectedLatLng = target;

        if (_mapController.isCompleted && mounted) {
          final controller = await _mapController.future;
          controller.animateCamera(
            CameraUpdate.newCameraPosition(
              CameraPosition(target: target, zoom: 16.5),
            ),
          );
        }
        if (mounted) {
          setState(() => _isLocatingUser = false);
          await _reverseGeocode(target);
        }
      } else {
        if (mounted) {
          setState(() => _isLocatingUser = false);
          await _reverseGeocode(_cameraPosition);
        }
      }
    } catch (_) {
      if (mounted) {
        setState(() => _isLocatingUser = false);
        await _reverseGeocode(_cameraPosition);
      }
    } finally {
      if (mounted) setState(() => _isLocatingUser = false);
    }
  }

  Future<void> _reverseGeocode(LatLng latLng) async {
    if (!mounted) return;
    setState(() {
      _isLoadingAddress = true;
      _selectedLatLng = latLng;
    });

    // 1. Try Google Maps Geocoding API
    try {
      final res = await _dio.get(
        'https://maps.googleapis.com/maps/api/geocode/json',
        queryParameters: {
          'latlng': '${latLng.latitude},${latLng.longitude}',
          'key': _googleApiKey,
        },
      );

      if (res.statusCode == 200 && res.data is Map) {
        final data = res.data as Map;
        if (data['status'] == 'OK' && (data['results'] as List).isNotEmpty) {
          final results = data['results'] as List;
          final first = results.first as Map;
          final fullAddr = first['formatted_address']?.toString() ?? '';

          String name = '';
          String? pin;
          final components = first['address_components'] as List?;
          if (components != null) {
            String point = '';
            String sublocality = '';
            String locality = '';
            for (final c in components) {
              final types = (c['types'] as List).cast<String>();
              if (types.contains('postal_code')) {
                pin = c['long_name']?.toString();
              } else if (types.contains('point_of_interest') ||
                  types.contains('establishment') ||
                  types.contains('premise')) {
                point = c['long_name'] ?? '';
              } else if (types.contains('sublocality_level_1') ||
                  types.contains('sublocality')) {
                sublocality = c['long_name'] ?? '';
              } else if (types.contains('locality')) {
                locality = c['long_name'] ?? '';
              }
            }
            if (point.isNotEmpty) {
              name = point;
            } else if (sublocality.isNotEmpty && locality.isNotEmpty) {
              name = '$sublocality, $locality';
            } else if (locality.isNotEmpty) {
              name = locality;
            }
          }

          if (pin == null) {
            final pinMatch = RegExp(r'\b([1-9][0-9]{5})\b').firstMatch(fullAddr);
            if (pinMatch != null) {
              pin = pinMatch.group(1);
            }
          }

          if (mounted) {
            setState(() {
              _formattedAddress = fullAddr;
              _placeName = name.isNotEmpty ? name : fullAddr;
              _currentPincode = pin;
              _isLoadingAddress = false;
            });
            return;
          }
        }
      }
    } catch (_) {}

    // 2. Backup: OpenStreetMap Nominatim
    try {
      final res = await _dio.get(
        'https://nominatim.openstreetmap.org/reverse',
        queryParameters: {
          'format': 'json',
          'lat': latLng.latitude,
          'lon': latLng.longitude,
          'zoom': 18,
          'addressdetails': 1,
        },
        options: Options(headers: {
          'User-Agent': 'PeersUnityApp/1.0',
        }),
      );

      if (res.statusCode == 200 && res.data is Map) {
        final data = res.data as Map;
        final display = data['display_name']?.toString() ?? '';
        final addr = data['address'] as Map<String, dynamic>?;
        final pin = addr?['postcode']?.toString();

        String name = '';
        if (addr != null) {
          final road = addr['road'] ?? addr['suburb'] ?? addr['neighbourhood'];
          final city = addr['city'] ?? addr['town'] ?? addr['state_district'];
          if (road != null && city != null) {
            name = '$road, $city';
          } else if (city != null) {
            name = city.toString();
          }
        }

        if (display.isNotEmpty && mounted) {
          setState(() {
            _formattedAddress = display;
            _placeName = name.isNotEmpty ? name : display;
            _currentPincode = pin;
            _isLoadingAddress = false;
          });
          return;
        }
      }
    } catch (_) {}

    if (mounted) {
      setState(() {
        _placeName = 'Selected Map Location';
        _formattedAddress = 'Location selected on map';
        _isLoadingAddress = false;
      });
    }
  }

  void _onSearchChanged(String query) {
    if (_debounceTimer?.isActive ?? false) _debounceTimer!.cancel();
    final trimmed = query.trim();
    if (trimmed.length < 2) {
      setState(() {
        _searchResults = [];
      });
      return;
    }

    _debounceTimer = Timer(const Duration(milliseconds: 300), () async {
      List<Map<String, dynamic>> results = [];

      // 1. Google Places Autocomplete API
      try {
        final res = await _dio.get(
          'https://maps.googleapis.com/maps/api/place/autocomplete/json',
          queryParameters: {
            'input': trimmed,
            'key': _googleApiKey,
          },
        );

        if (res.statusCode == 200 && res.data is Map) {
          final data = res.data as Map;
          if (data['status'] == 'OK' && (data['predictions'] as List).isNotEmpty) {
            final predictions = data['predictions'] as List;
            results = predictions
                .map((p) => {
                      'type': 'google',
                      'place_id': p['place_id'],
                      'description': p['description'],
                      'main_text': p['structured_formatting']?['main_text'] ??
                          p['description'],
                      'secondary_text':
                          p['structured_formatting']?['secondary_text'] ?? '',
                    })
                .toList();
          }
        }
      } catch (_) {}

      // 2. Nominatim Search Fallback
      if (results.isEmpty) {
        try {
          final res = await _dio.get(
            'https://nominatim.openstreetmap.org/search',
            queryParameters: {
              'format': 'json',
              'q': trimmed,
              'addressdetails': 1,
              'limit': 6,
            },
            options: Options(headers: {
              'User-Agent': 'PeersUnityApp/1.0',
            }),
          );

          if (res.statusCode == 200 && res.data is List) {
            results = (res.data as List).map((item) {
              final double lat = double.parse(item['lat'].toString());
              final double lon = double.parse(item['lon'].toString());
              final String name = item['display_name']?.toString() ?? trimmed;
              final parts = name.split(',');
              final mainText = parts.first.trim();
              final secondaryText = parts.skip(1).take(2).join(',').trim();

              return {
                'type': 'nominatim',
                'lat': lat,
                'lng': lon,
                'main_text': mainText,
                'secondary_text': secondaryText,
                'description': name,
              };
            }).toList();
          }
        } catch (_) {}
      }

      if (mounted) {
        setState(() {
          _searchResults = results;
        });
      }
    });
  }

  Future<void> _selectSearchResult(Map<String, dynamic> place) async {
    if (!mounted) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _searchResults = [];
      _isUserSelectedPlace = true;
      _searchedName = place['main_text']?.toString();
      _searchedPlaceId = place['place_id']?.toString();
    });

    if (place['type'] == 'nominatim') {
      final double lat = place['lat'];
      final double lng = place['lng'];
      final target = LatLng(lat, lng);
      final String name = place['main_text'];
      final String address = place['description'];

      if (_mapController.isCompleted && mounted) {
        final controller = await _mapController.future;
        await controller.animateCamera(
          CameraUpdate.newCameraPosition(
            CameraPosition(target: target, zoom: 16.5),
          ),
        );
      }

      if (mounted) {
        setState(() {
          _selectedLatLng = target;
          _cameraPosition = target;
          _formattedAddress = address;
          _placeName = name.isNotEmpty && address != name ? '$name, $address' : name;
          _searchController.text = _placeName;
          _isUserSelectedPlace = true;
        });
      }
      return;
    }

    final placeId = place['place_id'];
    try {
      final res = await _dio.get(
        'https://maps.googleapis.com/maps/api/place/details/json',
        queryParameters: {
          'place_id': placeId,
          'fields': 'name,geometry,formatted_address',
          'key': _googleApiKey,
        },
      );

      if (res.statusCode == 200 && res.data is Map) {
        final data = res.data as Map;
        if (data['status'] == 'OK' && data['result'] != null) {
          final result = data['result'];
          final location = result['geometry']['location'];
          final double lat = (location['lat'] as num).toDouble();
          final double lng = (location['lng'] as num).toDouble();
          final target = LatLng(lat, lng);

          if (_mapController.isCompleted && mounted) {
            final controller = await _mapController.future;
            await controller.animateCamera(
              CameraUpdate.newCameraPosition(
                CameraPosition(target: target, zoom: 16.5),
              ),
            );
          }

          final String name = result['name']?.toString() ?? '';
          final String address = result['formatted_address']?.toString() ?? name;
          final String placeText = name.isNotEmpty && address.isNotEmpty && !address.startsWith(name)
              ? '$name, $address'
              : (name.isNotEmpty ? name : address);

          if (mounted) {
            setState(() {
              _selectedLatLng = target;
              _cameraPosition = target;
              _formattedAddress = address;
              _placeName = placeText;
              _searchController.text = _placeName;
              _isUserSelectedPlace = true;
            });
          }
        }
      }
    } catch (_) {}
  }

  void _confirmSelection() {
    final lat = _selectedLatLng?.latitude ?? _cameraPosition.latitude;
    final lng = _selectedLatLng?.longitude ?? _cameraPosition.longitude;
    final resultAddress = _placeName.isNotEmpty && _placeName != 'Fetching address...'
        ? _placeName
        : (_formattedAddress.isNotEmpty && _formattedAddress != 'Fetching address...'
            ? _formattedAddress
            : 'Selected Location');

    Navigator.pop(
      context,
      LocationPickerResult(
        address: resultAddress,
        latitude: lat,
        longitude: lng,
        pincode: _currentPincode,
        name: _isUserSelectedPlace ? _searchedName : null,
        fullAddress: _formattedAddress.startsWith('Fetching')
            ? null
            : _formattedAddress,
        placeId: _isUserSelectedPlace ? _searchedPlaceId : null,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surfaceColor = isDark ? AppColor.darkSurface : AppColor.lightSurface;
    final borderColor = isDark ? AppColor.darkBorder : AppColor.lightBorder;
    final primaryTextColor = isDark ? AppColor.darkTextPrimary : AppColor.lightTextPrimary;
    final secondaryTextColor = isDark ? AppColor.darkTextSecondary : AppColor.lightTextSecondary;

    return Container(
      height: MediaQuery.of(context).size.height * 0.88,
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: ClipRRect(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        child: Column(
          children: [
            // Handle Bar
            Container(
              margin: const EdgeInsets.only(top: 10, bottom: 6),
              width: 40,
              height: 4.5,
              decoration: BoxDecoration(
                color: isDark ? AppColor.darkBorder : Colors.grey.shade300,
                borderRadius: BorderRadius.circular(10),
              ),
            ),

            // Header Title
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: AppColor.primaryBlue.withValues(alpha: 0.1),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.map_rounded,
                      color: AppColor.primaryBlue,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    'Select Location on Map',
                    style: AppTypography.titleMedium.copyWith(
                      fontWeight: FontWeight.w700,
                      color: primaryTextColor,
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    icon: Icon(Icons.close_rounded, color: secondaryTextColor),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),

            // Search Bar
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: TextField(
                controller: _searchController,
                onChanged: _onSearchChanged,
                style: AppTypography.bodyMedium.copyWith(color: primaryTextColor),
                decoration: InputDecoration(
                  hintText: 'Search city, landmark, or cafe...',
                  hintStyle: AppTypography.bodySmall.copyWith(color: secondaryTextColor),
                  prefixIcon: const Icon(Icons.search_rounded, color: AppColor.primaryBlue, size: 20),
                  suffixIcon: _searchController.text.isNotEmpty
                      ? IconButton(
                          icon: Icon(Icons.clear_rounded, size: 18, color: secondaryTextColor),
                          onPressed: () {
                            _searchController.clear();
                            setState(() => _searchResults = []);
                          },
                        )
                      : null,
                  filled: true,
                  fillColor: isDark ? AppColor.darkSurfaceSubtle : const Color(0xFFF1F5F9),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ),

            // Search Results Dropdown
            if (_searchResults.isNotEmpty)
              Container(
                height: 200,
                margin: const EdgeInsets.symmetric(horizontal: 16),
                decoration: BoxDecoration(
                  color: surfaceColor,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: borderColor),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.12),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: ListView.separated(
                  shrinkWrap: true,
                  padding: EdgeInsets.zero,
                  itemCount: _searchResults.length,
                  separatorBuilder: (_, _) => Divider(height: 1, color: borderColor),
                  itemBuilder: (context, index) {
                    final item = _searchResults[index];
                    return ListTile(
                      dense: true,
                      leading: const Icon(
                        Icons.location_on_rounded,
                        color: AppColor.primaryBlue,
                        size: 20,
                      ),
                      title: Text(
                        item['main_text'] ?? '',
                        style: AppTypography.bodyMedium.copyWith(
                          fontWeight: FontWeight.w600,
                          color: primaryTextColor,
                        ),
                      ),
                      subtitle: (item['secondary_text'] ?? '').toString().isNotEmpty
                          ? Text(
                              item['secondary_text'],
                              style: AppTypography.labelSmall.copyWith(
                                color: secondaryTextColor,
                              ),
                            )
                          : null,
                      onTap: () => _selectSearchResult(item),
                    );
                  },
                ),
              ),

            const SizedBox(height: 6),

            // Google Map View with Center Pin & Locate Me Button
            Expanded(
              child: Stack(
                children: [
                  GoogleMap(
                    initialCameraPosition: CameraPosition(
                      target: _cameraPosition,
                      zoom: 16.0,
                    ),
                    myLocationEnabled: true,
                    myLocationButtonEnabled: false,
                    zoomControlsEnabled: false,
                    onMapCreated: (GoogleMapController controller) {
                      if (!_mapController.isCompleted) {
                        _mapController.complete(controller);
                      }
                    },
                    onCameraIdle: () {
                      if (_selectedLatLng != null && !_isUserSelectedPlace) {
                        _reverseGeocode(_selectedLatLng!);
                      }
                    },
                    onCameraMove: (CameraPosition pos) {
                      _selectedLatLng = pos.target;
                      _isUserSelectedPlace = false;
                    },
                  ),

                  // Center Map Marker Pin
                  Center(
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 38),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: AppColor.primaryBlue.withValues(alpha: 0.35),
                                  blurRadius: 12,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            child: const Icon(
                              Icons.location_on_rounded,
                              size: 48,
                              color: AppColor.primaryBlue,
                            ),
                          ),
                          Container(
                            width: 10,
                            height: 4,
                            decoration: BoxDecoration(
                              color: Colors.black26,
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  // Locate Me FAB Button
                  Positioned(
                    right: 16,
                    bottom: 16,
                    child: FloatingActionButton.extended(
                      heroTag: 'map_locate_me_btn',
                      elevation: 4,
                      backgroundColor: surfaceColor,
                      foregroundColor: AppColor.primaryBlue,
                      icon: _isLocatingUser
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: AppColor.primaryBlue,
                              ),
                            )
                          : const Icon(Icons.my_location_rounded, color: AppColor.primaryBlue),
                      label: Text(
                        'Locate Me',
                        style: AppTypography.labelMedium.copyWith(
                          color: AppColor.primaryBlue,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      onPressed: _isLocatingUser ? null : _getUserCurrentLocation,
                    ),
                  ),
                ],
              ),
            ),

            // Bottom Selected Location Preview & Confirm Button
            Container(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
              decoration: BoxDecoration(
                color: surfaceColor,
                border: Border(top: BorderSide(color: borderColor)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.08),
                    blurRadius: 12,
                    offset: const Offset(0, -4),
                  ),
                ],
              ),
              child: SafeArea(
                top: false,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: AppColor.primaryBlue.withValues(alpha: 0.1),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.place_rounded,
                            color: AppColor.primaryBlue,
                            size: 24,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (_isLoadingAddress)
                                Row(
                                  children: [
                                    const SizedBox(
                                      width: 14,
                                      height: 14,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: AppColor.primaryBlue,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      'Fetching address details...',
                                      style: AppTypography.bodySmall.copyWith(
                                        color: secondaryTextColor,
                                      ),
                                    ),
                                  ],
                                )
                              else ...[
                                Text(
                                  _placeName.isNotEmpty ? _placeName : 'Selected Location',
                                  style: AppTypography.bodyLarge.copyWith(
                                    fontWeight: FontWeight.w700,
                                    color: primaryTextColor,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  _formattedAddress,
                                  style: AppTypography.bodySmall.copyWith(
                                    color: secondaryTextColor,
                                  ),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    PrimaryPillButton(
                      label: 'Confirm Selected Location',
                      icon: const Icon(
                        Icons.check_circle_outline_rounded,
                        color: Colors.white,
                        size: 18,
                      ),
                      onPressed: _confirmSelection,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
