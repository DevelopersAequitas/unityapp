import 'package:flutter_test/flutter_test.dart';
import 'package:unity/utils/membership_api_dates.dart';

void main() {
  group('membershipDateFromProfileMap tests', () {
    test('should return null when membership dates are not present but date_of_birth is present', () {
      final json = {
        'id': '123',
        'display_name': 'John Doe',
        'date_of_birth': '1990-05-15',
        'dob': '1990-05-15',
        'birth_date': '1990-05-15',
        'created_at': '2026-01-01 10:00:00',
        'membership_status': 'active',
      };

      final start = membershipDateFromProfileMap(json, isEnd: false);
      final end = membershipDateFromProfileMap(json, isEnd: true);

      expect(start, isNull);
      expect(end, isNull);
    });

    test('should parse membership starts and ends at when they are present', () {
      final json = {
        'id': '123',
        'display_name': 'John Doe',
        'date_of_birth': '1990-05-15',
        'membership_starts_at': '2026-05-01 00:00:00',
        'membership_ends_at': '2027-05-01 00:00:00',
      };

      final start = membershipDateFromProfileMap(json, isEnd: false);
      final end = membershipDateFromProfileMap(json, isEnd: true);

      expect(start, equals(DateTime(2026, 5, 1)));
      expect(end, equals(DateTime(2027, 5, 1)));
    });

    test('should parse membership date when nested under membership key', () {
      final json = {
        'id': '123',
        'display_name': 'John Doe',
        'membership': {
          'starts_at': '2026-05-01 00:00:00',
          'ends_at': '2027-05-01 00:00:00',
        }
      };

      final start = membershipDateFromProfileMap(json, isEnd: false);
      final end = membershipDateFromProfileMap(json, isEnd: true);

      expect(start, equals(DateTime(2026, 5, 1)));
      expect(end, equals(DateTime(2027, 5, 1)));
    });
  });
}
