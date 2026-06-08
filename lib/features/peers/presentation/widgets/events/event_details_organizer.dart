import 'package:flutter/material.dart';
import 'package:unity/models/event_model.dart';

class EventDetailsOrganizer extends StatelessWidget {
  final EventOrganizer? organizer;

  const EventDetailsOrganizer({super.key, this.organizer});

  @override
  Widget build(BuildContext context) {
    if (organizer == null) {
      return const SizedBox.shrink();
    }

    final hasName = organizer!.name.trim().isNotEmpty;
    final hasPhone = organizer!.phone != null && organizer!.phone!.trim().isNotEmpty;
    final hasEmail = organizer!.email != null && organizer!.email!.trim().isNotEmpty;
    final hasWebsite = organizer!.website != null && organizer!.website!.trim().isNotEmpty;

    if (!hasName && !hasPhone && !hasEmail && !hasWebsite) {
      return const SizedBox.shrink();
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 12.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Organizer',
            style: TextStyle(
              color: Color(0xFF111827),
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFF),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFEEF2FF)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (hasName)
                  Row(
                    children: [
                      const Icon(Icons.business, color: Color(0xFF6366F1), size: 16),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          organizer!.name,
                          style: const TextStyle(
                            color: Color(0xFF1F2937),
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                          ),
                        ),
                      ),
                    ],
                  ),
                if (hasPhone) ...[
                  if (hasName) const SizedBox(height: 8),
                  Row(
                    children: [
                      const Icon(Icons.phone, color: Color(0xFF6B7280), size: 16),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          organizer!.phone!,
                          style: const TextStyle(color: Color(0xFF4B5563), fontSize: 14),
                        ),
                      ),
                    ],
                  ),
                ],
                if (hasEmail) ...[
                  if (hasName || hasPhone) const SizedBox(height: 8),
                  Row(
                    children: [
                      const Icon(Icons.email, color: Color(0xFF6B7280), size: 16),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          organizer!.email!,
                          style: const TextStyle(color: Color(0xFF4B5563), fontSize: 14),
                        ),
                      ),
                    ],
                  ),
                ],
                if (hasWebsite) ...[
                  if (hasName || hasPhone || hasEmail) const SizedBox(height: 8),
                  Row(
                    children: [
                      const Icon(Icons.language, color: Color(0xFF6B7280), size: 16),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          organizer!.website!,
                          style: const TextStyle(color: Color(0xFF4B5563), fontSize: 14),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
