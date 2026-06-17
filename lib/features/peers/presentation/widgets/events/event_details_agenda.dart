import 'package:flutter/material.dart';
import 'package:unity/models/event_model.dart';

class EventDetailsAgenda extends StatelessWidget {
  final List<EventAgendaItem> agenda;

  const EventDetailsAgenda({super.key, required this.agenda});

  @override
  Widget build(BuildContext context) {
    if (agenda.isEmpty) {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 12.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Event Agenda',
            style: TextStyle(
              color: Color(0xFF111827),
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: agenda.length,
            separatorBuilder: (_, _) => const Divider(color: Color(0xFFF1F5F9)),
            itemBuilder: (context, idx) {
              final item = agenda[idx];
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 8.0),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: 120,
                      child: Text(
                        _formatTo12Hour(item.time),
                        style: const TextStyle(
                          color: Color(0xFF6B7280),
                          fontWeight: FontWeight.w500,
                          fontSize: 14,
                        ),
                      ),
                    ),
                    Expanded(
                      child: Text(
                        item.title,
                        style: const TextStyle(
                          color: Color(0xFF111827),
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  String _formatTimeToken(String token) {
    final regExp = RegExp(r'^(\d{1,2}):(\d{2})(?::(\d{2}))?$');
    final match = regExp.firstMatch(token.trim());
    if (match == null) return token;

    final hourStr = match.group(1)!;
    final minuteStr = match.group(2)!;
    
    final hour = int.tryParse(hourStr);
    final minute = int.tryParse(minuteStr);
    if (hour == null || minute == null) return token;
    if (hour < 0 || hour > 23 || minute < 0 || minute > 59) return token;

    final period = hour >= 12 ? 'PM' : 'AM';
    var displayHour = hour % 12;
    if (displayHour == 0) displayHour = 12;

    final displayMinute = minute.toString().padLeft(2, '0');

    return '$displayHour:$displayMinute $period';
  }

  String _formatTo12Hour(String timeStr) {
    if (timeStr.isEmpty) return timeStr;

    final separators = [' - ', ' to ', ' – ', '-'];
    for (final separator in separators) {
      if (timeStr.contains(separator)) {
        final parts = timeStr.split(separator);
        final formattedParts = parts.map((part) => _formatTimeToken(part.trim())).toList();
        return formattedParts.join(' - ');
      }
    }
    
    return _formatTimeToken(timeStr.trim());
  }
}

