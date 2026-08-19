import 'dart:convert';
import 'package:flutter/foundation.dart';

/// Centralized logger for notifications with pink ANSI console styling.
class NotificationLogger {
  // ANSI Pink / Bright Magenta color codes
  static const String _pink = '\x1B[38;5;206m'; // Hot Pink
  static const String _boldPink = '\x1B[1;38;5;206m';
  static const String _yellow = '\x1B[33m';
  static const String _cyan = '\x1B[36m';
  static const String _green = '\x1B[32m';
  static const String _reset = '\x1B[0m';

  /// Prints notification details in pink ANSI color for easy terminal debugging.
  static void logNotification({
    required String title,
    Map<String, dynamic>? data,
    String? notificationTitle,
    String? notificationBody,
    String? source,
    String? notificationId,
    String? notificationType,
    String? createdAt,
    bool? isRead,
  }) {
    final buffer = StringBuffer();
    buffer.writeln(
      '$_boldPink══════════════════════════════════════════════════════════════════════════════$_reset',
    );
    buffer.writeln(
      '$_boldPink🔔 [NOTIFICATION] $title ${source != null ? "• $source" : ""}$_reset',
    );
    buffer.writeln(
      '$_boldPink══════════════════════════════════════════════════════════════════════════════$_reset',
    );

    if (notificationId != null && notificationId.isNotEmpty) {
      buffer.writeln('$_pink🆔 ID: $_yellow$notificationId$_reset');
    }
    if (notificationType != null && notificationType.isNotEmpty) {
      buffer.writeln('$_pink🏷️  Type: $_green$notificationType$_reset');
    }
    if (notificationTitle != null && notificationTitle.isNotEmpty) {
      buffer.writeln('$_pink📌 Title: $_yellow$notificationTitle$_reset');
    }
    if (notificationBody != null && notificationBody.isNotEmpty) {
      buffer.writeln('$_pink📝 Body: $_reset$notificationBody');
    }
    if (createdAt != null && createdAt.isNotEmpty) {
      buffer.writeln('$_pink⏰ Time: $_cyan$createdAt$_reset');
    }
    if (isRead != null) {
      buffer.writeln(
        '$_pink👁️  Read: ${isRead ? "Yes" : "No (Unread)"}$_reset',
      );
    }

    if (data != null && data.isNotEmpty) {
      buffer.writeln('$_pink📦 Full Data / Payload:$_reset');
      try {
        const encoder = JsonEncoder.withIndent('  ');
        buffer.writeln('$_cyan${encoder.convert(data)}$_reset');
      } catch (_) {
        buffer.writeln('$_cyan$data$_reset');
      }
    }
    buffer.writeln(
      '$_boldPink══════════════════════════════════════════════════════════════════════════════$_reset',
    );

    debugPrint(buffer.toString());
  }
}
