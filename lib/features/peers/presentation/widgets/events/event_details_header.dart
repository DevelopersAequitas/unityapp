import 'package:flutter/material.dart';
import 'package:iconsax/iconsax.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:unity/models/event_model.dart';

class EventDetailsHeader extends StatelessWidget {
  final EventModel event;
  final ValueChanged<String> onOpenUrl;

  const EventDetailsHeader({
    super.key,
    required this.event,
    required this.onOpenUrl,
  });

  @override
  Widget build(BuildContext context) {
    final durationHours = event.endAt.difference(event.startAt).inMinutes / 60.0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 20.0, right: 20.0, bottom: 16.0),
          child: Text(
            event.title,
            style: const TextStyle(
              color: Color(0xFF111827),
              fontSize: 24,
              fontWeight: FontWeight.bold,
              letterSpacing: -0.5,
            ),
          ),
        ),
        AspectRatio(
          aspectRatio: 1.8,
          child: CachedNetworkImage(
            imageUrl: event.resolvedImageUrl,
            fit: BoxFit.cover,
            placeholder: (context, url) => Container(
              color: const Color(0xFFF8FAFF),
              child: const Center(
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Color(0xFF4F46E5),
                ),
              ),
            ),
            errorWidget: (context, url, error) => Container(
              color: const Color(0xFFEEF2FF),
              child: const Icon(
                Iconsax.image,
                color: Color(0xFF6366F1),
                size: 48,
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(left: 20.0, right: 20.0, top: 20.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEEF2FF),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      event.eventType == 'circle_meeting' ? 'Circle Event' : 'General Event',
                      style: const TextStyle(
                        color: Color(0xFF6366F1),
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  if (event.circle != null) ...[
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEEF2FF),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        event.circle!.name,
                        style: const TextStyle(
                          color: Color(0xFF6366F1),
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  const Icon(Iconsax.calendar5, color: Color(0xFF9CA3AF), size: 18),
                  const SizedBox(width: 8),
                  Text(
                    event.displayDate,
                    style: const TextStyle(
                      color: Color(0xFF1F2937),
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  const Icon(Iconsax.clock5, color: Color(0xFF9CA3AF), size: 18),
                  const SizedBox(width: 8),
                  Text(
                    '${durationHours.toStringAsFixed(1)} hours (${event.displayTime})',
                    style: const TextStyle(
                      color: Color(0xFF1F2937),
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Iconsax.location5, color: Color(0xFF9CA3AF), size: 18),
                  const SizedBox(width: 8),
                  Expanded(
                    child: InkWell(
                      onTap: () {
                        if (event.location?.googleMapsUrl != null) {
                          onOpenUrl(event.location!.googleMapsUrl!);
                        }
                      },
                      child: Text(
                        event.locationText ?? event.location?.text ?? 'In-Person',
                        style: TextStyle(
                          color: event.location?.googleMapsUrl != null
                              ? const Color(0xFF4F46E5)
                              : const Color(0xFF1F2937),
                          fontSize: 16,
                          fontWeight: FontWeight.w500,
                          decoration: event.location?.googleMapsUrl != null
                              ? TextDecoration.underline
                              : TextDecoration.none,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}
