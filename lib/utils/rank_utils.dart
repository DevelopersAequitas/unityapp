class RankUtils {
  static const Map<String, String> _rankToAsset = {
    'bronze': 'assets/ranks/1.png',
    'silver': 'assets/ranks/2.png',
    'gold': 'assets/ranks/3.png',
    'platinum': 'assets/ranks/4.png',
    'titanium': 'assets/ranks/5.png',
    'diamond': 'assets/ranks/6.png',
    'elite': 'assets/ranks/7.png',
    'supreme': 'assets/ranks/8.png',
    'royal': 'assets/ranks/9.png',
    'super star': 'assets/ranks/10.png',
    'superstar': 'assets/ranks/10.png',
    'champion': 'assets/ranks/11.png',
    'crown': 'assets/ranks/12.png',
  };

  static const Map<int, String> _rankIdToAsset = {
    1: 'assets/ranks/1.png',
    2: 'assets/ranks/2.png',
    3: 'assets/ranks/3.png',
    4: 'assets/ranks/4.png',
    5: 'assets/ranks/5.png',
    6: 'assets/ranks/6.png',
    7: 'assets/ranks/7.png',
    8: 'assets/ranks/8.png',
    9: 'assets/ranks/9.png',
    10: 'assets/ranks/10.png',
    11: 'assets/ranks/11.png',
    12: 'assets/ranks/12.png',
  };

  /// Get the rank asset path.
  static String? getRankAsset(dynamic rank) {
    if (rank == null) return null;

    if (rank is int) {
      return _rankIdToAsset[rank];
    }

    if (rank is String) {
      // Try parsing as int first
      final intValue = int.tryParse(rank);
      if (intValue != null) {
        return _rankIdToAsset[intValue];
      }

      // Try matching string
      final normalized = rank.toLowerCase().trim();
      return _rankToAsset[normalized];
    }

    return null;
  }

  /// Get the human-readable rank name.
  static String? getRankName(dynamic rank) {
    if (rank == null) return null;

    if (rank is int) {
      switch (rank) {
        case 1: return 'Bronze';
        case 2: return 'Silver';
        case 3: return 'Gold';
        case 4: return 'Platinum';
        case 5: return 'Titanium';
        case 6: return 'Diamond';
        case 7: return 'Elite';
        case 8: return 'Supreme';
        case 9: return 'Royal';
        case 10: return 'Super Star';
        case 11: return 'Champion';
        case 12: return 'Crown';
        default: return null;
      }
    }

    if (rank is String) {
      final intValue = int.tryParse(rank);
      if (intValue != null) return getRankName(intValue);
      return rank;
    }

    return null;
  }
}
