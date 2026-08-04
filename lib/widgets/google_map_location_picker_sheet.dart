import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:http/http.dart' as http;
import 'package:permission_handler/permission_handler.dart';
import 'package:geolocator/geolocator.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';

/// Modal bottom sheet that uses Google Maps & Google Places API
/// to let users pick their exact meeting location by moving the map pin,
/// searching places, or using device GPS location.
class GoogleMapLocationPickerSheet extends StatefulWidget {
  final void Function(String locationName, double? latitude, double? longitude)
      onLocationSelected;
  final String? initialLocation;
  final bool autoLocateOnOpen;

  const GoogleMapLocationPickerSheet({
    super.key,
    required this.onLocationSelected,
    this.initialLocation,
    this.autoLocateOnOpen = true,
  });

  @override
  State<GoogleMapLocationPickerSheet> createState() =>
      _GoogleMapLocationPickerSheetState();
}

class _GoogleMapLocationPickerSheetState
    extends State<GoogleMapLocationPickerSheet>
    with WidgetsBindingObserver {
  static const String _googleApiKey = 'AIzaSyA8U8rrNjyb8mESEltLkwXysxUXn6gVPQ4';

  final Completer<GoogleMapController> _mapController =
      Completer<GoogleMapController>();
  final TextEditingController _searchController = TextEditingController();

  // Default initial position (e.g. New Delhi) until GPS resolves
  LatLng _cameraPosition = const LatLng(28.6139, 77.2090);
  LatLng? _selectedLatLng;

  String _formattedAddress = 'Fetching location...';
  String _placeName = '';
  bool _isLoadingAddress = false;
  bool _isLocatingUser = false;
  bool _isSearching = false;
  bool _isUserSelectedPlace = false;

  List<Map<String, dynamic>> _searchResults = [];
  Timer? _debounceTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (widget.initialLocation != null && widget.initialLocation!.trim().isNotEmpty) {
      _searchController.text = widget.initialLocation!;
      _placeName = widget.initialLocation!;
      _formattedAddress = widget.initialLocation!;
    }
    if (widget.autoLocateOnOpen &&
        (widget.initialLocation == null || widget.initialLocation!.trim().isEmpty)) {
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
      // Only auto-locate on resume if no position was selected yet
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

  /// Fetches the user's current GPS location instantly (< 1s) and moves the map camera there.
  Future<void> _getUserCurrentLocation() async {
    if (!mounted) return;
    setState(() => _isLocatingUser = true);
    try {
      // 1. Directly trigger native OS location permission prompt
      var status = await Permission.location.status;
      if (status.isDenied) {
        status = await Permission.location.request();
      }

      if (status.isPermanentlyDenied) {
        openAppSettings();
        if (mounted) {
          setState(() => _isLocatingUser = false);
          await _reverseGeocode(_cameraPosition);
        }
        return;
      }

      if (!status.isGranted && !status.isLimited) {
        if (mounted) {
          setState(() => _isLocatingUser = false);
          await _reverseGeocode(_cameraPosition);
        }
        return;
      }

      // 2. Check location services (GPS)
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        Geolocator.openLocationSettings();
        if (mounted) {
          setState(() => _isLocatingUser = false);
          await _reverseGeocode(_cameraPosition);
        }
        return;
      }

      // 3. TRY INSTANT LAST KNOWN POSITION FIRST (Sub-100ms response!)
      try {
        final lastKnown = await Geolocator.getLastKnownPosition();
        if (lastKnown != null && mounted) {
          final target = LatLng(lastKnown.latitude, lastKnown.longitude);
          _cameraPosition = target;
          _selectedLatLng = target;

          if (_mapController.isCompleted && mounted) {
            try {
              final controller = await _mapController.future;
              controller.animateCamera(
                CameraUpdate.newCameraPosition(
                  CameraPosition(target: target, zoom: 16.5),
                ),
              );
            } catch (_) {}
          }
          if (mounted) {
            setState(() => _isLocatingUser = false);
            unawaited(_reverseGeocode(target));
          }
          return;
        }
      } catch (_) {}

      // 4. FAST FRESH GPS FIX WITH 4-SECOND TIMEOUT
      Position? pos;
      try {
        pos = await Geolocator.getCurrentPosition(
          locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.medium,
            timeLimit: Duration(seconds: 4),
          ),
        );
      } catch (e) {
        debugPrint('[GoogleMapLocationPicker] Fast position fallback: $e');
      }

      if (pos != null && mounted) {
        final target = LatLng(pos.latitude, pos.longitude);
        _cameraPosition = target;
        _selectedLatLng = target;

        if (_mapController.isCompleted && mounted) {
          try {
            final controller = await _mapController.future;
            controller.animateCamera(
              CameraUpdate.newCameraPosition(
                CameraPosition(target: target, zoom: 16.5),
              ),
            );
          } catch (_) {}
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
    } catch (e) {
      debugPrint('[GoogleMapLocationPicker] GPS Error: $e');
      if (mounted) {
        setState(() => _isLocatingUser = false);
        await _reverseGeocode(_cameraPosition);
      }
    } finally {
      if (mounted) setState(() => _isLocatingUser = false);
    }
  }

  /// Calls Google Maps Geocoding API (with OpenStreetMap Nominatim fallback)
  /// to convert LatLng to human-readable address text instead of raw coordinates.
  Future<void> _reverseGeocode(LatLng latLng) async {
    if (!mounted) return;
    setState(() {
      _isLoadingAddress = true;
      _selectedLatLng = latLng;
    });

    // 1. Try Google Maps Geocoding API
    try {
      final url = Uri.parse(
        'https://maps.googleapis.com/maps/api/geocode/json?latlng=${latLng.latitude},${latLng.longitude}&key=$_googleApiKey',
      );
      final response = await http.get(url).timeout(const Duration(seconds: 5));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['status'] == 'OK' && (data['results'] as List).isNotEmpty) {
          final results = data['results'] as List;
          final first = results.first;
          final fullAddr = first['formatted_address']?.toString() ?? '';

          String name = '';
          final components = first['address_components'] as List?;
          if (components != null) {
            String point = '';
            String sublocality = '';
            String locality = '';
            for (final c in components) {
              final types = (c['types'] as List).cast<String>();
              if (types.contains('point_of_interest') ||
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

          if (mounted) {
            setState(() {
              _formattedAddress = fullAddr;
              _placeName = name.isNotEmpty ? name : fullAddr;
              _isLoadingAddress = false;
            });
          }
          return;
        } else {
          debugPrint(
            '[GoogleMapLocationPicker] Google Geocoding status: ${data['status']}',
          );
        }
      }
    } catch (e) {
      debugPrint('[GoogleMapLocationPicker] Google Geocoding error: $e');
    }

    // 2. Backup: OpenStreetMap Nominatim reverse geocoding API
    try {
      final nomUrl = Uri.parse(
        'https://nominatim.openstreetmap.org/reverse?format=json&lat=${latLng.latitude}&lon=${latLng.longitude}&zoom=18&addressdetails=1',
      );
      final response = await http.get(nomUrl, headers: {
        'User-Agent': 'PeersGlobalUnityApp/1.0',
      }).timeout(const Duration(seconds: 5));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final display = data['display_name']?.toString() ?? '';
        final addressObj = data['address'] as Map<String, dynamic>?;

        String name = '';
        if (addressObj != null) {
          final amenity =
              addressObj['amenity'] ?? addressObj['building'] ?? addressObj['shop'];
          final road =
              addressObj['road'] ?? addressObj['suburb'] ?? addressObj['neighbourhood'];
          final city =
              addressObj['city'] ??
              addressObj['town'] ??
              addressObj['state_district'] ??
              addressObj['state'];

          if (amenity != null && road != null) {
            name = '$amenity, $road';
          } else if (road != null && city != null) {
            name = '$road, $city';
          } else if (city != null) {
            name = city.toString();
          }
        }

        if (display.isNotEmpty) {
          if (mounted) {
            setState(() {
              _formattedAddress = display;
              _placeName = name.isNotEmpty ? name : display;
              _isLoadingAddress = false;
            });
          }
          return;
        }
      }
    } catch (e) {
      debugPrint('[GoogleMapLocationPicker] Nominatim error: $e');
    }

    // 3. Fallback to readable location label (no raw coordinate string)
    if (mounted) {
      setState(() {
        _placeName = 'Selected Map Location';
        _formattedAddress = 'Location selected on map';
        _isLoadingAddress = false;
      });
    }
  }

  /// Searches places using Google Places Autocomplete API with OpenStreetMap Nominatim fallback
  void _onSearchChanged(String query) {
    if (_debounceTimer?.isActive ?? false) _debounceTimer!.cancel();
    if (query.trim().length < 2) {
      setState(() {
        _searchResults = [];
        _isSearching = false;
      });
      return;
    }

    _debounceTimer = Timer(const Duration(milliseconds: 300), () async {
      setState(() => _isSearching = true);
      List<Map<String, dynamic>> results = [];

      // 1. Try Google Places Autocomplete API
      try {
        final url = Uri.parse(
          'https://maps.googleapis.com/maps/api/place/autocomplete/json?input=${Uri.encodeComponent(query)}&key=$_googleApiKey',
        );
        final response = await http.get(url).timeout(const Duration(seconds: 4));
        if (response.statusCode == 200) {
          final data = jsonDecode(response.body);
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
      } catch (e) {
        debugPrint('[GoogleMapLocationPicker] Google Places Search error: $e');
      }

      // 2. Fallback to OpenStreetMap Nominatim Search API if Google returned empty
      if (results.isEmpty) {
        try {
          final nomUrl = Uri.parse(
            'https://nominatim.openstreetmap.org/search?format=json&q=${Uri.encodeComponent(query)}&addressdetails=1&limit=6',
          );
          final response = await http.get(nomUrl, headers: {
            'User-Agent': 'PeersGlobalUnityApp/1.0',
          }).timeout(const Duration(seconds: 4));

          if (response.statusCode == 200) {
            final data = jsonDecode(response.body) as List;
            results = data.map((item) {
              final double lat = double.parse(item['lat'].toString());
              final double lon = double.parse(item['lon'].toString());
              final String name = item['display_name']?.toString() ?? query;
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
        } catch (e) {
          debugPrint('[GoogleMapLocationPicker] Nominatim Search error: $e');
        }
      }

      if (mounted) {
        setState(() {
          _searchResults = results;
          _isSearching = false;
        });
      }
    });
  }

  /// Moves camera to selected place details from search
  Future<void> _selectSearchResult(Map<String, dynamic> place) async {
    if (!mounted) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _searchResults = [];
      _isUserSelectedPlace = true;
    });

    if (place['type'] == 'nominatim') {
      final double lat = place['lat'];
      final double lng = place['lng'];
      final target = LatLng(lat, lng);
      final String name = place['main_text'];
      final String address = place['description'];

      if (_mapController.isCompleted && mounted) {
        try {
          final controller = await _mapController.future;
          await controller.animateCamera(
            CameraUpdate.newCameraPosition(
              CameraPosition(target: target, zoom: 16.5),
            ),
          );
        } catch (_) {}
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
      final url = Uri.parse(
        'https://maps.googleapis.com/maps/api/place/details/json?place_id=$placeId&fields=name,geometry,formatted_address&key=$_googleApiKey',
      );
      final response = await http.get(url);
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['status'] == 'OK' && data['result'] != null) {
          final result = data['result'];
          final location = result['geometry']['location'];
          final double lat = (location['lat'] as num).toDouble();
          final double lng = (location['lng'] as num).toDouble();
          final target = LatLng(lat, lng);

          if (_mapController.isCompleted && mounted) {
            try {
              final controller = await _mapController.future;
              await controller.animateCamera(
                CameraUpdate.newCameraPosition(
                  CameraPosition(target: target, zoom: 16.5),
                ),
              );
            } catch (e) {
              debugPrint('[GoogleMapLocationPicker] Controller error: $e');
            }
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
    } catch (e) {
      debugPrint('[GoogleMapLocationPicker] Place details error: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.88,
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: ClipRRect(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        child: Column(
          children: [
            // Handle bar header
            Container(
              margin: const EdgeInsets.only(top: 10, bottom: 6),
              width: 40,
              height: 5,
              decoration: BoxDecoration(
                color: Colors.grey.shade300,
                borderRadius: BorderRadius.circular(10),
              ),
            ),

            // Header Title
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              child: Row(
                children: [
                  Icon(Icons.map_outlined, color: AppColor.buttonbackgroundcolor),
                  const SizedBox(width: 8),
                  Text(
                    'Select Meeting Place',
                    style: AppTypography.headingMedium.copyWith(
                      fontWeight: FontWeight.w700,
                      fontSize: 18,
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),

            // Search Bar Input
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: TextField(
                controller: _searchController,
                onChanged: _onSearchChanged,
                decoration: InputDecoration(
                  hintText: 'Search city, landmark, or cafe...',
                  hintStyle: AppTypography.inputHint,
                  prefixIcon: const Icon(Icons.search, color: Colors.grey),
                  suffixIcon: _searchController.text.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear, size: 20),
                          onPressed: () {
                            _searchController.clear();
                            setState(() => _searchResults = []);
                          },
                        )
                      : null,
                  filled: true,
                  fillColor: Colors.grey.shade100,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ),

            // Search Suggestions Dropdown overlay
            if (_searchResults.isNotEmpty)
              Container(
                height: 200,
                margin: const EdgeInsets.symmetric(horizontal: 16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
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
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (context, index) {
                    final item = _searchResults[index];
                    return ListTile(
                      dense: true,
                      leading: Icon(
                        Icons.location_on,
                        color: AppColor.buttonbackgroundcolor,
                        size: 20,
                      ),
                      title: Text(
                        item['main_text'],
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      subtitle: item['secondary_text'].toString().isNotEmpty
                          ? Text(item['secondary_text'])
                          : null,
                      onTap: () => _selectSearchResult(item),
                    );
                  },
                ),
              ),

            const SizedBox(height: 8),

            // Google Map View Stack with Center Pin & GPS FAB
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
                      padding: const EdgeInsets.only(bottom: 36),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.location_on,
                            size: 48,
                            color: AppColor.buttonbackgroundcolor,
                          ),
                          Container(
                            width: 12,
                            height: 6,
                            decoration: BoxDecoration(
                              color: Colors.black26,
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  // Floating "Use My Current Location" button
                  Positioned(
                    right: 16,
                    bottom: 16,
                    child: FloatingActionButton.extended(
                      heroTag: 'map_my_location_btn',
                      elevation: 4,
                      backgroundColor: Colors.white,
                      foregroundColor: AppColor.buttonbackgroundcolor,
                      icon: _isLocatingUser
                          ? SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: AppColor.buttonbackgroundcolor,
                              ),
                            )
                          : Icon(Icons.my_location, color: AppColor.buttonbackgroundcolor),
                      label: Text(
                        'Locate Me',
                        style: TextStyle(
                          color: AppColor.buttonbackgroundcolor,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      onPressed: _isLocatingUser ? null : _getUserCurrentLocation,
                    ),
                  ),
                ],
              ),
            ),

            // Bottom Selected Location Preview & Confirm Button Panel
            Container(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
              decoration: BoxDecoration(
                color: Colors.white,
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
                            color: AppColor.primaryUltraLight,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.place,
                            color: AppColor.buttonbackgroundcolor,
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
                                  children: const [
                                    SizedBox(
                                      width: 14,
                                      height: 14,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    ),
                                    SizedBox(width: 8),
                                    Text(
                                      'Fetching address details...',
                                      style: TextStyle(
                                        color: Colors.grey,
                                        fontSize: 13,
                                      ),
                                    ),
                                  ],
                                )
                              else ...[
                                Text(
                                  _placeName.isNotEmpty
                                      ? _placeName
                                      : 'Selected Location',
                                  style: AppTypography.bodyLarge.copyWith(
                                    fontWeight: FontWeight.w700,
                                    color: AppColor.headingtext,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  _formattedAddress,
                                  style: TextStyle(
                                    color: AppColor.textSecondary,
                                    fontSize: 13,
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
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColor.buttonbackgroundcolor,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                          elevation: 0,
                        ),
                        icon: const Icon(Icons.check_circle_outline),
                        label: const Text(
                          'Confirm Meeting Place',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        onPressed: () {
                          final resultText =
                              _placeName.isNotEmpty && _placeName != 'Fetching location...'
                                  ? _placeName
                                  : (_formattedAddress.isNotEmpty &&
                                          _formattedAddress != 'Fetching location...'
                                      ? _formattedAddress
                                      : 'Selected Location');
                          widget.onLocationSelected(
                            resultText,
                            _selectedLatLng?.latitude,
                            _selectedLatLng?.longitude,
                          );
                          Navigator.pop(context);
                        },
                      ),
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
