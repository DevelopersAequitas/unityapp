import 'package:flutter/material.dart';
import 'package:country_state_city/country_state_city.dart' as csc;
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';

class CitySearchBottomSheet extends StatefulWidget {
  final List<csc.City>? allCities;
  final List<csc.Country>? countries;
  final bool? isLoading;
  final void Function(csc.City city, String countryName) onCitySelected;

  const CitySearchBottomSheet({
    super.key,
    this.allCities,
    this.countries,
    this.isLoading,
    required this.onCitySelected,
  });

  @override
  State<CitySearchBottomSheet> createState() => _CitySearchBottomSheetState();
}

class _CitySearchBottomSheetState extends State<CitySearchBottomSheet> {
  final TextEditingController _searchController = TextEditingController();
  List<csc.City> _filteredCities = [];
  List<csc.City> _allCities = [];
  List<csc.Country> _countries = [];
  Map<String, String> _countryMap = {};
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _searchController.addListener(_onSearchChanged);
    _initializeData();
  }
 
  @override
  void dispose() {
    _searchController.removeListener(_onSearchChanged);
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _initializeData() async {
    if (widget.allCities != null && widget.countries != null) {
      _allCities = widget.allCities!;
      _countries = widget.countries!;
      _countryMap = {for (var c in _countries) c.isoCode: c.name};
      setState(() {
        _isLoading = widget.isLoading ?? false;
      });
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      final countries = await csc.getAllCountries();
      final cities = await csc.getAllCities();
      if (mounted) {
        setState(() {
          _countries = countries;
          _allCities = cities;
          _countryMap = {for (var c in _countries) c.isoCode: c.name};
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  void _onSearchChanged() {
    _filterCities(_searchController.text);
  }

  void _filterCities(String query) {
    if (query.trim().length < 2) {
      setState(() {
        _filteredCities = [];
      });
      return;
    }

    final lowercaseQuery = query.toLowerCase().trim();
    final results = _allCities.where((city) {
      return city.name.toLowerCase().contains(lowercaseQuery);
    }).take(50).toList();

    setState(() {
      _filteredCities = results;
    });
  }

  @override
  Widget build(BuildContext context) {
    final double bottomPadding = MediaQuery.of(context).padding.bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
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
                'Select City of Residence',
                style: AppTypography.titleSmall.medium.copyWith(
                  color: AppColor.headingtext,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const SizedBox(height: 16),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: TextField(
                controller: _searchController,
                autofocus: true,
                decoration: InputDecoration(
                  hintText: 'Search city...',
                  hintStyle: AppTypography.inputHint.withColor(Colors.grey.shade400),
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
                  contentPadding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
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
                    borderSide: const BorderSide(color: AppColor.buttonbackgroundcolor, width: 2),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: _isLoading
                  ? const Center(
                      child: CircularProgressIndicator(
                        valueColor: AlwaysStoppedAnimation<Color>(AppColor.buttonbackgroundcolor),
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
    final query = _searchController.text.trim();
    if (query.length < 2) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.search_off_outlined, size: 48, color: Colors.grey.shade300),
            const SizedBox(height: 12),
            Text(
              'Type at least 2 characters to search',
              style: AppTypography.body.withColor(Colors.grey.shade500),
            ),
          ],
        ),
      );
    }

    if (_filteredCities.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.location_off_outlined, size: 48, color: Colors.grey.shade300),
            const SizedBox(height: 12),
            Text(
              'No cities found for "$query"',
              style: AppTypography.body.withColor(Colors.grey.shade500),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      itemCount: _filteredCities.length,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      itemBuilder: (context, index) {
        final city = _filteredCities[index];
        final countryName = _countryMap[city.countryCode] ?? city.countryCode;
        return Container(
          margin: const EdgeInsets.only(bottom: 8),
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(color: Colors.grey.shade100),
            ),
          ),
          child: ListTile(
            leading: const Icon(
              Icons.location_on_outlined,
              size: 18,
              color: AppColor.buttonbackgroundcolor,
            ),
            title: Text(
              city.name,
              style: AppTypography.body.bold.copyWith(color: Colors.black),
            ),
            subtitle: Text(
              countryName,
              style: AppTypography.bodySmall.copyWith(color: Colors.grey.shade600),
            ),
            onTap: () {
              widget.onCitySelected(city, countryName);
              Navigator.pop(context);
            },
          ),
        );
      },
    );
  }
}
