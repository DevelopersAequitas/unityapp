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

  bool get isScheduled => status == MaintenanceStatus.scheduled;

  bool get isActive {
    if (status == MaintenanceStatus.active) return true;
    if (status == MaintenanceStatus.scheduled && startTime != null) {
      return DateTime.now().isAfter(startTime!);
    }
    return false;
  }

  bool get isCompleted =>
      status == MaintenanceStatus.completed || status == MaintenanceStatus.none;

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
