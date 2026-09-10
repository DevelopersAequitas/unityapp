import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:country_state_city/country_state_city.dart' as csc;
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/services/api_service.dart';
import 'package:unity/utils/region_utils.dart';

class CitySearchBottomSheet extends StatefulWidget {
  final void Function(csc.City city, String countryName) onCitySelected;
  final void Function(csc.City city, String countryName, String stateName)?
  onCityAndStateSelected;
  final String? selectedRegion;

  const CitySearchBottomSheet({
    super.key,
    required this.onCitySelected,
    this.onCityAndStateSelected,
    this.selectedRegion,
  });

  @override
  State<CitySearchBottomSheet> createState() => _CitySearchBottomSheetState();
}

class _CitySearchBottomSheetState extends State<CitySearchBottomSheet> {
  final TextEditingController _searchController = TextEditingController();
  final ApiService _apiService = ApiService();
  List<dynamic> _cities = [];
  bool _isLoading = false;
  String? _errorMessage;
  Timer? _debounceTimer;
  String? _activeRegion;

  @override
  void initState() {
    super.initState();
    _activeRegion = widget.selectedRegion;
    _searchController.addListener(_onSearchChanged);
    _fetchCities(''); // Load default list on open (page 1)
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    _searchController.removeListener(_onSearchChanged);
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged() {
    final query = _searchController.text.trim();
    if (_debounceTimer?.isActive ?? false) _debounceTimer!.cancel();
    _debounceTimer = Timer(const Duration(milliseconds: 400), () {
      _fetchCities(query);
    });
  }

  /// Title-cases each word in [text]: "new delhi" → "New Delhi"
  String _toTitleCase(String text) {
    if (text.isEmpty) return text;
    return text
        .split(' ')
        .map((word) {
          if (word.isEmpty) return word;
          return word[0].toUpperCase() + word.substring(1).toLowerCase();
        })
        .join(' ');
  }

  static List<csc.City>? _cachedCscCities;

  Future<List<Map<String, dynamic>>> _getLocalCities(String query) async {
    try {
      _cachedCscCities ??= await csc.getCountryCities('IN');
      final q = query.trim().toLowerCase();
      final filtered = q.isEmpty
          ? _cachedCscCities!.take(50)
          : _cachedCscCities!
              .where((c) => c.name.toLowerCase().contains(q))
              .take(50);

      return filtered.map((c) {
        return {
          'id': c.name,
          'name': c.name,
          'state': c.stateCode,
          'country': 'India',
          'formatted_location': '${c.name}, ${c.stateCode}, India',
        };
      }).toList();
    } catch (e) {
      debugPrint('[CitySearch] Error loading local cities: $e');
      return [];
    }
  }

  Future<void> _fetchCities(String query) async {
    if (!mounted) return;
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final titleCasedQuery = _toTitleCase(query.trim());
      List<dynamic> items = [];

      // 1. Try active flavor backend /cities endpoint
      try {
        final response = await _apiService.get(
          '/cities?search=${Uri.encodeComponent(titleCasedQuery)}',
          requiresAuth: false,
        );
        if (response.statusCode == 200 || response.statusCode == 201) {
          final Map<String, dynamic> data = jsonDecode(response.body);
          if (data['success'] == true && data['data'] != null) {
            items = data['data']['items'] as List? ?? [];
          }
        }
      } catch (e) {
        debugPrint('[CitySearch] Active flavor API error: $e');
      }

      // 2. If flavor database is unseeded (total: 0), fallback to central API with 4,200 cities
      if (items.isEmpty) {
        try {
          final fallbackResponse = await _apiService.get(
            'https://peersunity.com/api/v1/cities?search=${Uri.encodeComponent(titleCasedQuery)}',
            requiresAuth: false,
          );
          if (fallbackResponse.statusCode == 200 ||
              fallbackResponse.statusCode == 201) {
            final Map<String, dynamic> fallbackData =
                jsonDecode(fallbackResponse.body);
            if (fallbackData['success'] == true &&
                fallbackData['data'] != null) {
              items = fallbackData['data']['items'] as List? ?? [];
            }
          }
        } catch (e) {
          debugPrint('[CitySearch] Fallback central API error: $e');
        }
      }

      // 3. If still empty (e.g. offline), fallback to local country_state_city package
      if (items.isEmpty) {
        items = await _getLocalCities(query);
      }

      if (!mounted) return;

      setState(() {
        _cities = items;
        _isLoading = false;
        _errorMessage = null;
      });
    } catch (e) {
      if (!mounted) return;
      final local = await _getLocalCities(query);
      if (mounted) {
        setState(() {
          _cities = local;
          _isLoading = false;
          _errorMessage = local.isEmpty ? 'Failed to load cities' : null;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final double bottomPadding = MediaQuery.of(context).padding.bottom;

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Container(
        height: MediaQuery.of(context).size.height * 0.7,
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 12),
            Center(
              child: Container(
                width: 40,
                height: 5,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Text(
                'Select City',
                style: AppTypography.titleSmall.medium.copyWith(
                  color: AppColor.headingtext,
                  fontSize: 18,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            if (_activeRegion != null && _activeRegion!.isNotEmpty) ...[
              const SizedBox(height: 8),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColor.buttonbackgroundcolor.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: AppColor.buttonbackgroundcolor.withValues(
                            alpha: 0.3,
                          ),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.location_on,
                            size: 14,
                            color: AppColor.buttonbackgroundcolor,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            'Region: $_activeRegion',
                            style: AppTypography.bodySmall.copyWith(
                              color: AppColor.buttonbackgroundcolor,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(width: 6),
                          GestureDetector(
                            onTap: () => setState(() => _activeRegion = null),
                            child: Icon(
                              Icons.close,
                              size: 14,
                              color: AppColor.buttonbackgroundcolor,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 16),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: TextField(
                controller: _searchController,
                autofocus: true,
                decoration: InputDecoration(
                  hintText: 'Search city...',
                  hintStyle: AppTypography.inputHint.withColor(
                    Colors.grey.shade400,
                  ),
                  prefixIcon: const Icon(Icons.search, color: Colors.grey),
                  suffixIcon: _searchController.text.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear, color: Colors.grey),
                          onPressed: () {
                            _searchController.clear();
                          },
                        )
                      : null,
                  filled: true,
                  fillColor: Colors.grey.shade50,
                  contentPadding: const EdgeInsets.symmetric(
                    vertical: 12,
                    horizontal: 16,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: Colors.grey.shade200),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: Colors.grey.shade200),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(
                      color: AppColor.buttonbackgroundcolor,
                      width: 2,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: _isLoading
                  ? Center(
                      child: CircularProgressIndicator(
                        valueColor: AlwaysStoppedAnimation<Color>(
                          AppColor.buttonbackgroundcolor,
                        ),
                      ),
                    )
                  : _buildCityList(),
            ),
            SizedBox(height: bottomPadding + 16),
          ],
        ),
      ),
    );
  }

  Widget _buildCityList() {
    if (_errorMessage != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(20.0),
          child: Text(
            _errorMessage!,
            style: AppTypography.body.copyWith(color: Colors.redAccent),
            textAlign: TextAlign.center,
          ),
        ),
      );
    }

    final filteredCities = (_activeRegion != null && _activeRegion!.isNotEmpty)
        ? _cities.where((item) {
            if (item is! Map<String, dynamic>) return false;
            return RegionUtils.isCityInRegion(item, _activeRegion!);
          }).toList()
        : _cities;

    if (filteredCities.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.location_off_outlined,
              size: 48,
              color: Colors.grey.shade300,
            ),
            const SizedBox(height: 12),
            Text(
              'No cities found',
              style: AppTypography.body.withColor(Colors.grey.shade500),
            ),
            if (_activeRegion != null) ...[
              const SizedBox(height: 8),
              TextButton(
                onPressed: () => setState(() => _activeRegion = null),
                child: const Text('Clear Region Filter'),
              ),
            ],
          ],
        ),
      );
    }

    return ListView.builder(
      itemCount: filteredCities.length,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      itemBuilder: (context, index) {
        final item = filteredCities[index];
        if (item is! Map<String, dynamic>) return const SizedBox.shrink();

        final name = item['name']?.toString() ?? '';
        final state = item['state']?.toString() ?? '';
        final country = item['country']?.toString() ?? '';
        final formattedLocation =
            item['formatted_location']?.toString() ?? '$name, $state, $country';

        return Container(
          margin: const EdgeInsets.only(bottom: 8),
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: Colors.grey.shade100)),
          ),
          child: ListTile(
            leading: Icon(
              Icons.location_on_outlined,
              size: 18,
              color: AppColor.buttonbackgroundcolor,
            ),
            title: Text(
              name,
              style: AppTypography.body.semiBold.copyWith(
                color: AppColor.headingtext,
                fontSize: 16,
              ),
            ),
            subtitle: Text(
              formattedLocation,
              style: AppTypography.bodySmall.copyWith(
                color: Colors.grey.shade600,
              ),
            ),
            onTap: () {
              String stateCode = state;
              String countryCode = country;
              final parts = formattedLocation.split(',');
              if (parts.length >= 3) {
                stateCode = parts[1].trim();
                countryCode = parts[2].trim();
              }

              final city = csc.City(
                name: name,
                stateCode: stateCode,
                countryCode: countryCode,
              );

              widget.onCitySelected(city, country);
              widget.onCityAndStateSelected?.call(city, country, stateCode);
              Navigator.pop(context);
            },
          ),
        );
      },
    );
  }
}

