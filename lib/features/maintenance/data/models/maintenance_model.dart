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
    final typeStr = json['type']?.toString().toLowerCase().trim() ?? '';
    final isExplicitlyDisabled = json['is_maintenance'] == false ||
        json['is_active'] == false ||
        json['enabled'] == false ||
        json['is_under_maintenance'] == false ||
        json['under_maintenance'] == false;

    if (isExplicitlyDisabled) {
      parsedStatus = MaintenanceStatus.completed;
    } else if (statusStr == 'scheduled' || typeStr == 'scheduled') {
      parsedStatus = MaintenanceStatus.scheduled;
    } else if (statusStr == 'active' ||
        statusStr == 'maintenance' ||
        statusStr == 'in_progress' ||
        typeStr == 'active' ||
        json['is_maintenance'] == true ||
        json['is_under_maintenance'] == true ||
        json['under_maintenance'] == true) {
      parsedStatus = MaintenanceStatus.active;
    } else if (statusStr == 'completed' ||
        statusStr == 'ended' ||
        statusStr == 'inactive' ||
        statusStr == 'closed' ||
        statusStr == 'disabled' ||
        statusStr == 'false') {
      parsedStatus = MaintenanceStatus.completed;
    } else if (json['start_time'] != null || json['startTime'] != null) {
      // If start time is present and not explicitly active/disabled, default to scheduled
      parsedStatus = MaintenanceStatus.scheduled;
    } else {
      parsedStatus = MaintenanceStatus.none;
    }

    DateTime? parseDateTime(dynamic value) {
      if (value == null) return null;
      try {
        if (value is int) {
          final isMillis = value > 100000000000;
          return DateTime.fromMillisecondsSinceEpoch(
            isMillis ? value : value * 1000,
          );
        }
        if (value is String && value.trim().isNotEmpty) {
          var cleanStr = value.trim();

          // Strip ISO trailing 'Z' or timezone offset so that date & time specified
          // by admin in the backend is treated as exact local wall-clock time
          // without adding unwanted timezone offset (e.g. +5:30 / +6h).
          cleanStr = cleanStr.replaceAll(RegExp(r'Z$', caseSensitive: false), '');
          cleanStr = cleanStr.replaceAll(RegExp(r'[+-]\d{2}:?\d{2}$'), '');
          cleanStr = cleanStr.trim();

          // 1. Try ISO / space-separated format
          final isoStr = cleanStr.contains(' ')
              ? cleanStr.replaceFirst(' ', 'T')
              : cleanStr;
          final parsed = DateTime.tryParse(isoStr);
          if (parsed != null) {
            return DateTime(
              parsed.year,
              parsed.month,
              parsed.day,
              parsed.hour,
              parsed.minute,
              parsed.second,
              parsed.millisecond,
            );
          }

          // 2. Fallback to common date formats
          final commonFormats = [
            'yyyy-MM-dd HH:mm:ss',
            'yyyy-MM-dd HH:mm',
            'dd-MM-yyyy HH:mm:ss',
            'dd-MM-yyyy HH:mm',
            'yyyy/MM/dd HH:mm:ss',
            'yyyy/MM/dd HH:mm',
            'dd/MM/yyyy HH:mm:ss',
            'dd/MM/yyyy HH:mm',
            'MMM dd, yyyy h:mm a',
            'yyyy-MM-dd h:mm a',
          ];

          for (final pattern in commonFormats) {
            try {
              final d = DateFormat(pattern).parse(cleanStr);
              return DateTime(
                d.year,
                d.month,
                d.day,
                d.hour,
                d.minute,
                d.second,
              );
            } catch (_) {}
          }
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
      supportEmail: json['support_email']?.toString() ?? 'support@peersunity.com',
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

  String get formattedDuration {
    if (expectedDurationMinutes != null && expectedDurationMinutes! > 0) {
      final hours = expectedDurationMinutes! ~/ 60;
      final mins = expectedDurationMinutes! % 60;
      if (hours > 0 && mins > 0) {
        return '$hours hr $mins mins';
      } else if (hours > 0) {
        return '$hours ${hours == 1 ? 'hr' : 'hrs'}';
      } else {
        return '$mins ${mins == 1 ? 'minute' : 'minutes'}';
      }
    }
    return '';
  }

  String get formattedTimeWindow {
    if (startTime == null) return '';
    final dateFormat = DateFormat('EEE, MMM d, h:mm a');
    final timeOnlyFormat = DateFormat('h:mm a');

    final startStr = dateFormat.format(startTime!);
    if (endTime != null) {
      final isSameDay = startTime!.year == endTime!.year &&
          startTime!.month == endTime!.month &&
          startTime!.day == endTime!.day;
      final endStr = isSameDay
          ? timeOnlyFormat.format(endTime!)
          : dateFormat.format(endTime!);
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
