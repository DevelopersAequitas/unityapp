import 'package:intl/intl.dart';
import 'package:unity/features/maintenance/domain/entities/maintenance_entity.dart';

/// MaintenanceModel - Data Layer DTO with JSON parsing and persistence
class MaintenanceModel extends MaintenanceEntity {
  const MaintenanceModel({
    required super.status,
    required super.title,
    required super.message,
    super.startTime,
    super.endTime,
    super.expectedDurationMinutes,
    super.supportEmail,
  });

  static const MaintenanceModel empty = MaintenanceModel(
    status: MaintenanceStatus.none,
    title: '',
    message: '',
  );

  factory MaintenanceModel.fromJson(Map<String, dynamic> json) {
    MaintenanceStatus parsedStatus = MaintenanceStatus.none;
    final statusStr = json['status']?.toString().toLowerCase().trim() ?? '';
    switch (statusStr) {
      case 'scheduled':
        parsedStatus = MaintenanceStatus.scheduled;
        break;
      case 'active':
      case 'maintenance':
      case 'in_progress':
        parsedStatus = MaintenanceStatus.active;
        break;
      case 'completed':
      case 'ended':
        parsedStatus = MaintenanceStatus.completed;
        break;
      default:
        parsedStatus = MaintenanceStatus.none;
    }

    DateTime? parseDateTime(dynamic value) {
      if (value == null) return null;
      try {
        if (value is String && value.isNotEmpty) {
          return DateTime.parse(value).toLocal();
        }
      } catch (_) {}
      return null;
    }

    int? parseDuration(dynamic value) {
      if (value == null) return null;
      if (value is int) return value;
      if (value is String) return int.tryParse(value);
      return null;
    }

    final startTime = parseDateTime(json['start_time'] ?? json['startTime']);
    final endTime = parseDateTime(json['end_time'] ?? json['endTime']);
    int? duration = parseDuration(
      json['duration_minutes'] ?? json['durationMinutes'],
    );

    if (duration == null && startTime != null && endTime != null) {
      duration = endTime.difference(startTime).inMinutes;
    }

    return MaintenanceModel(
      status: parsedStatus,
      title: json['title']?.toString() ?? '',
      message: json['message']?.toString() ?? '',
      startTime: startTime,
      endTime: endTime,
      expectedDurationMinutes: duration,
      supportEmail: json['support_email']?.toString(),
    );
  }

  Map<String, dynamic> toJson() => {
    'status': status.name,
    'title': title,
    'message': message,
    'start_time': startTime?.toIso8601String(),
    'end_time': endTime?.toIso8601String(),
    'duration_minutes': expectedDurationMinutes,
    'support_email': supportEmail,
  };

  String get formattedTimeWindow {
    if (startTime == null) return '';
    final dateFormat = DateFormat('EEE, MMM d, h:mm a');
    final timeOnlyFormat = DateFormat('h:mm a');

    final startStr = dateFormat.format(startTime!);
    if (endTime != null) {
      final endStr = timeOnlyFormat.format(endTime!);
      return '$startStr – $endStr';
    }
    if (expectedDurationMinutes != null && expectedDurationMinutes! > 0) {
      return '$startStr (~$expectedDurationMinutes mins)';
    }
    return startStr;
  }

  String get formattedReturnTime {
    if (endTime == null) return 'shortly';
    final now = DateTime.now();
    final isSameDay =
        endTime!.year == now.year &&
        endTime!.month == now.month &&
        endTime!.day == now.day;

    if (isSameDay) {
      return DateFormat('h:mm a').format(endTime!);
    } else {
      return DateFormat('MMM d, h:mm a').format(endTime!);
    }
  }
}
