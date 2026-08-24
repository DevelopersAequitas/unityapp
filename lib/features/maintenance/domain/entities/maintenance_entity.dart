enum MaintenanceStatus {
  none,
  scheduled,
  active,
  completed,
}

/// MaintenanceEntity - Pure Domain Business Entity
class MaintenanceEntity {
  final MaintenanceStatus status;
  final String title;
  final String message;
  final DateTime? startTime;
  final DateTime? endTime;
  final int? expectedDurationMinutes;
  final String? supportEmail;

  const MaintenanceEntity({
    required this.status,
    required this.title,
    required this.message,
    this.startTime,
    this.endTime,
    this.expectedDurationMinutes,
    this.supportEmail,
  });

  static const empty = MaintenanceEntity(
    status: MaintenanceStatus.none,
    title: '',
    message: '',
  );

  bool get isScheduled {
    if (status != MaintenanceStatus.scheduled) return false;
    if (startTime == null) return false;
    // If the start time or end time has already arrived or passed, it's no longer scheduled
    if (DateTime.now().isAfter(startTime!)) {
      return false;
    }
    if (endTime != null && DateTime.now().isAfter(endTime!)) {
      return false;
    }
    return true;
  }

  bool get isActive {
    if (status == MaintenanceStatus.completed || status == MaintenanceStatus.none) {
      return false;
    }
    if (status == MaintenanceStatus.active) {
      if (endTime != null && DateTime.now().isAfter(endTime!)) {
        return false;
      }
      return true;
    }
    if (status == MaintenanceStatus.scheduled && startTime != null) {
      if (endTime != null && DateTime.now().isAfter(endTime!)) {
        return false;
      }
      if (expectedDurationMinutes != null && expectedDurationMinutes! > 0) {
        final estimatedEnd =
            startTime!.add(Duration(minutes: expectedDurationMinutes!));
        if (DateTime.now().isAfter(estimatedEnd)) {
          return false;
        }
      }
      return DateTime.now().isAfter(startTime!);
    }
    return false;
  }

  bool get isCompleted {
    if (status == MaintenanceStatus.completed || status == MaintenanceStatus.none) {
      return true;
    }
    if (endTime != null && DateTime.now().isAfter(endTime!)) {
      return true;
    }
    if (startTime != null &&
        expectedDurationMinutes != null &&
        expectedDurationMinutes! > 0) {
      final estimatedEnd =
          startTime!.add(Duration(minutes: expectedDurationMinutes!));
      if (DateTime.now().isAfter(estimatedEnd)) {
        return true;
      }
    }
    return false;
  }

  Duration? get timeRemainingUntilStart {
    if (startTime == null) return null;
    final diff = startTime!.difference(DateTime.now());
    return diff.isNegative ? Duration.zero : diff;
  }

  Duration? get timeRemainingUntilEnd {
    if (endTime == null) return null;
    final diff = endTime!.difference(DateTime.now());
    return diff.isNegative ? Duration.zero : diff;
  }
}
