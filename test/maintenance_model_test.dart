import 'package:flutter_test/flutter_test.dart';
import 'package:unity/features/maintenance/data/models/maintenance_model.dart';
import 'package:unity/features/maintenance/domain/entities/maintenance_entity.dart';

void main() {
  group('MaintenanceModel date parsing tests', () {
    test('should parse ISO string with trailing Z without adding UTC offset', () {
      final json = {
        'status': 'scheduled',
        'title': 'Scheduled Maintenance',
        'message': 'We will be back shortly',
        'start_time': '2026-08-24T21:00:00.000000Z',
        'end_time': '2026-08-24T22:30:00.000000Z',
        'duration_minutes': 90,
      };

      final model = MaintenanceModel.fromJson(json);

      expect(model.status, equals(MaintenanceStatus.scheduled));
      expect(model.startTime, isNotNull);
      expect(model.startTime!.year, equals(2026));
      expect(model.startTime!.month, equals(8));
      expect(model.startTime!.day, equals(24));
      expect(model.startTime!.hour, equals(21));
      expect(model.startTime!.minute, equals(0));

      expect(model.endTime, isNotNull);
      expect(model.endTime!.hour, equals(22));
      expect(model.endTime!.minute, equals(30));

      expect(model.formattedTimeWindow, equals('Mon, Aug 24, 9:00 PM – 10:30 PM'));
    });

    test('should parse standard SQL datetime string (2026-08-24 21:00:00)', () {
      final json = {
        'status': 'scheduled',
        'title': 'We’re under maintenance',
        'message': 'Platform update',
        'start_time': '2026-08-24 21:00:00',
        'end_time': '2026-08-24 23:00:00',
      };

      final model = MaintenanceModel.fromJson(json);

      expect(model.startTime!.hour, equals(21));
      expect(model.startTime!.minute, equals(0));
      expect(model.endTime!.hour, equals(23));
      expect(model.expectedDurationMinutes, equals(120));
      expect(model.formattedDuration, equals('2 hrs'));
    });

    test('should parse ISO string with offset without shifting time', () {
      final json = {
        'status': 'scheduled',
        'start_time': '2026-08-24T21:00:00+00:00',
      };

      final model = MaintenanceModel.fromJson(json);

      expect(model.startTime!.hour, equals(21));
      expect(model.startTime!.minute, equals(0));
      expect(model.formattedTimeWindow, equals('Mon, Aug 24, 9:00 PM'));
    });

    test('should treat past scheduled maintenance as not scheduled and completed', () {
      final json = {
        'status': 'scheduled',
        'start_time': '2020-01-01 10:00:00',
        'end_time': '2020-01-01 12:00:00',
      };

      final model = MaintenanceModel.fromJson(json);

      expect(model.isScheduled, isFalse);
      expect(model.isActive, isFalse);
      expect(model.isCompleted, isTrue);
    });

    test('should treat is_maintenance: false or inactive status as completed/none', () {
      final json1 = {
        'status': 'inactive',
        'is_maintenance': false,
      };
      final model1 = MaintenanceModel.fromJson(json1);
      expect(model1.isScheduled, isFalse);
      expect(model1.isActive, isFalse);
      expect(model1.isCompleted, isTrue);

      final json2 = {
        'status': 'completed',
      };
      final model2 = MaintenanceModel.fromJson(json2);
      expect(model2.isScheduled, isFalse);
      expect(model2.isActive, isFalse);
      expect(model2.isCompleted, isTrue);
    });
  });
}
