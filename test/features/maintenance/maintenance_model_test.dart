import 'package:flutter_test/flutter_test.dart';
import 'package:unity_app/features/maintenance/data/models/maintenance_model.dart';
import 'package:unity_app/features/maintenance/services/maintenance_service.dart';

void main() {
  // MaintenanceService schedules a post-frame callback, which needs a binding.
  TestWidgetsFlutterBinding.ensureInitialized();

  group('MaintenanceModel Parsing & Logic', () {
    test('Case 1: Active Maintenance JSON payload parsing', () {
      final json = {
        "status": "success",
        "data": {
          "status": "active",
          "is_maintenance": true,
          "title": "We’re under maintenance",
          "message":
              "We’re making a few improvements to the platform. The app will be back shortly. Thanks for waiting with us ❤️",
          "start_time": "2026-11-25 12:30:00",
          "end_time": "2026-11-25 15:00:00",
          "duration_minutes": 150,
          "support_email": "support@peersunity.com"
        }
      };

      final model = MaintenanceModel.fromJson(json['data'] as Map<String, dynamic>);

      expect(model.status, 'active');
      expect(model.isMaintenance, true);
      expect(model.isMaintenanceActive, true);
      expect(model.isScheduled, false);
      expect(model.isCompletedOrNone, false);
      expect(model.title, "We’re under maintenance");
      expect(model.durationMinutes, 150);
      // The legacy support@peersunity.com address is normalised to the
      // current support address by MaintenanceModel.fromJson.
      expect(model.supportEmail, 'support@peersglobal.com');
      expect(model.startTime?.year, 2026);
      expect(model.startTime?.month, 11);
      expect(model.startTime?.day, 25);
      expect(model.startTime?.hour, 12);
      expect(model.startTime?.minute, 30);
      expect(model.endTime?.hour, 15);
      expect(model.endTime?.minute, 0);
    });

    test('Case 2: Scheduled Maintenance JSON payload parsing', () {
      // Future date
      final futureStart = DateTime.now().add(const Duration(hours: 2));
      final futureEnd = futureStart.add(const Duration(minutes: 90));

      final json = {
        "status": "scheduled",
        "is_maintenance": false,
        "title": "Scheduled Platform Upgrade",
        "message":
            "We will be performing scheduled server maintenance. The app will be temporarily unavailable during this window.",
        "start_time": futureStart.toIso8601String(),
        "end_time": futureEnd.toIso8601String(),
        "duration_minutes": 90,
        "support_email": "support@peersunity.com"
      };

      final model = MaintenanceModel.fromJson(json);

      expect(model.status, 'scheduled');
      expect(model.isMaintenance, false);
      expect(model.isMaintenanceActive, false);
      expect(model.isScheduled, true);
      expect(model.remainingUntilStart.inMinutes > 0, true);
      expect(model.durationMinutes, 90);
    });

    test('Case 3: Maintenance Off / Normal Mode', () {
      final jsonCompleted = {
        "status": "completed",
        "is_maintenance": false
      };

      final model = MaintenanceModel.fromJson(jsonCompleted);
      expect(model.isMaintenanceActive, false);
      expect(model.isScheduled, false);
      expect(model.isCompletedOrNone, true);
    });

    test('Supports camelCase and snake_case variations & auto-duration calculation', () {
      final json = {
        "status": "active",
        "isMaintenance": true,
        "startTime": "2026-11-25T14:00:00Z",
        "endTime": "2026-11-25T16:00:00Z",
        "supportEmail": "help@peersunity.com"
      };

      final model = MaintenanceModel.fromJson(json);
      expect(model.isMaintenance, true);
      expect(model.isMaintenanceActive, true);
      // Auto-calculated duration from 14:00 to 16:00 = 120 minutes
      expect(model.durationMinutes, 120);
      expect(model.supportEmail, 'help@peersunity.com');
    });

    test('Supports UNIX timestamp formats', () {
      final nowSec = DateTime.now().millisecondsSinceEpoch ~/ 1000;
      final json = {
        "status": "active",
        "is_maintenance": true,
        "start_time": nowSec,
        "end_time": nowSec + 3600,
      };

      final model = MaintenanceModel.fromJson(json);
      expect(model.startTime != null, true);
      expect(model.endTime != null, true);
      expect(model.durationMinutes, 60);
    });
  });

  group('MaintenanceService Dev Test Hooks', () {
    test('testActiveNow locks service and reset restores normal mode', () {
      MaintenanceService.testActiveNow(
        durationMinutes: 45,
        title: "Test Active Maintenance",
      );

      expect(MaintenanceService.instance.isMaintenanceActive, true);
      expect(MaintenanceService.instance.currentMaintenance?.title,
          "Test Active Maintenance");
      expect(MaintenanceService.instance.currentMaintenance?.durationMinutes, 45);

      // Reset
      MaintenanceService.reset();
      expect(MaintenanceService.instance.isMaintenanceActive, false);
      expect(MaintenanceService.instance.currentMaintenance, null);
    });

    test('testScheduledIn schedules maintenance and reset cancels', () {
      MaintenanceService.testScheduledIn(
        startInMinutes: 30,
        durationMinutes: 60,
      );

      expect(MaintenanceService.instance.isScheduled, true);
      expect(MaintenanceService.instance.isMaintenanceActive, false);

      // Reset
      MaintenanceService.reset();
      expect(MaintenanceService.instance.isScheduled, false);
      expect(MaintenanceService.instance.currentMaintenance, null);
    });
  });
}
