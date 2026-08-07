class RegionUtils {
  static const Map<String, List<String>> regionStateMap = {
    'North India': [
      'Delhi',
      'Punjab',
      'Haryana',
      'Himachal Pradesh',
      'Jammu and Kashmir',
      'Jammu & Kashmir',
      'Ladakh',
      'Uttarakhand',
      'Uttar Pradesh',
      'Chandigarh',
    ],
    'South India': [
      'Tamil Nadu',
      'Kerala',
      'Karnataka',
      'Andhra Pradesh',
      'Telangana',
      'Puducherry',
      'Pondicherry',
      'Lakshadweep',
      'Andaman and Nicobar Islands',
      'Andaman & Nicobar Islands',
    ],
    'East India': [
      'West Bengal',
      'Bihar',
      'Jharkhand',
      'Odisha',
      'Orissa',
    ],
    'West India': [
      'Maharashtra',
      'Gujarat',
      'Rajasthan',
      'Goa',
      'Dadra and Nagar Haveli and Daman and Diu',
      'Dadra & Nagar Haveli',
      'Daman and Diu',
    ],
    'Central India': [
      'Madhya Pradesh',
      'Chhattisgarh',
      'Chhatisgarh',
    ],
    'Northeast India': [
      'Assam',
      'Meghalaya',
      'Arunachal Pradesh',
      'Manipur',
      'Mizoram',
      'Nagaland',
      'Tripura',
      'Sikkim',
    ],
  };

  /// Mapping 2-letter state codes to full state names
  static const Map<String, String> stateCodeToStateName = {
    'DL': 'Delhi',
    'PB': 'Punjab',
    'HR': 'Haryana',
    'HP': 'Himachal Pradesh',
    'JK': 'Jammu and Kashmir',
    'LA': 'Ladakh',
    'UK': 'Uttarakhand',
    'UA': 'Uttarakhand',
    'UP': 'Uttar Pradesh',
    'CH': 'Chandigarh',
    'TN': 'Tamil Nadu',
    'KL': 'Kerala',
    'KA': 'Karnataka',
    'AP': 'Andhra Pradesh',
    'TG': 'Telangana',
    'TS': 'Telangana',
    'PY': 'Puducherry',
    'LD': 'Lakshadweep',
    'AN': 'Andaman and Nicobar Islands',
    'WB': 'West Bengal',
    'BR': 'Bihar',
    'JH': 'Jharkhand',
    'OD': 'Odisha',
    'OR': 'Odisha',
    'MH': 'Maharashtra',
    'GJ': 'Gujarat',
    'RJ': 'Rajasthan',
    'GA': 'Goa',
    'DN': 'Dadra and Nagar Haveli and Daman and Diu',
    'DD': 'Dadra and Nagar Haveli and Daman and Diu',
    'MP': 'Madhya Pradesh',
    'CG': 'Chhattisgarh',
    'CT': 'Chhattisgarh',
    'AS': 'Assam',
    'ML': 'Meghalaya',
    'AR': 'Arunachal Pradesh',
    'MN': 'Manipur',
    'MZ': 'Mizoram',
    'NL': 'Nagaland',
    'TR': 'Tripura',
    'SK': 'Sikkim',
  };

  /// Returns list of state names for a given region
  static List<String> getStatesForRegion(String? region) {
    if (region == null || region.isEmpty) return [];
    return regionStateMap[region] ?? [];
  }

  /// Finds which Indian Region a given state or state code belongs to
  static String? getRegionForState(String? stateInput) {
    if (stateInput == null || stateInput.trim().isEmpty) return null;
    final input = stateInput.trim();

    // Check if input is a 2-letter state code (e.g., GJ -> Gujarat)
    final resolvedState = stateCodeToStateName[input.toUpperCase()] ?? input;
    final cleanState = resolvedState.toLowerCase();

    for (final entry in regionStateMap.entries) {
      for (final state in entry.value) {
        final lowerState = state.toLowerCase();
        if (cleanState.contains(lowerState) || lowerState.contains(cleanState)) {
          return entry.key;
        }
      }
    }
    return null;
  }

  /// Checks whether a city item (map from API) belongs to the given region
  static bool isCityInRegion(Map<String, dynamic> item, String region) {
    final allowedStates = getStatesForRegion(region);
    if (allowedStates.isEmpty) return true;

    final rawState = item['state']?.toString() ?? '';
    final rawFormatted = item['formatted_location']?.toString() ?? '';
    final rawName = item['name']?.toString() ?? '';

    // Collect all tokens from state field, formatted_location, and city name
    final String stateNameFromCode = stateCodeToStateName[rawState.trim().toUpperCase()] ?? '';

    final combinedText = '$rawState $stateNameFromCode $rawFormatted $rawName'.toLowerCase();
    final parts = rawFormatted.split(',').map((p) => p.trim().toLowerCase()).toList();

    for (final allowedState in allowedStates) {
      final allowedLower = allowedState.toLowerCase();
      // Check full state name match
      if (combinedText.contains(allowedLower)) {
        return true;
      }
      // Check if state code matches allowed state
      for (final entry in stateCodeToStateName.entries) {
        if (entry.value.toLowerCase() == allowedLower) {
          final codeLower = entry.key.toLowerCase();
          if (rawState.trim().toLowerCase() == codeLower || parts.contains(codeLower)) {
            return true;
          }
        }
      }
    }
    return false;
  }
}
