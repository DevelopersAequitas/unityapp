import 'package:flutter/material.dart';
import 'package:iconsax/iconsax.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:unity/models/event_model.dart';
import 'package:unity/features/peers/domain/utils/event_scope_helper.dart';
import 'package:unity/features/peers/presentation/screens/event_details_screen.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/features/peers/presentation/bloc/events/event_bloc.dart';
import 'package:unity/features/peers/presentation/bloc/events/event_event.dart';
import 'package:unity/theme/color/app_color.dart';
import 'event_cta_button.dart';

class EventCard extends StatelessWidget {
  final EventModel event;
  final bool isBookmarked;
  final bool isRegisteringThisEvent;
  final bool isCirclePeer;
  final bool hasAnyCircle;
  final String? userCity;
  final Set<String> joinedCircleIds;
  final VoidCallback onBookmarkTap;
  final VoidCallback onRegisterTap;
  final VoidCallback onShowQRCodeTap;
  final VoidCallback onCancelAttendanceTap;
  final ValueChanged<String> onOpenUrl;

  const EventCard({
    super.key,
    required this.event,
    required this.isBookmarked,
    required this.isRegisteringThisEvent,
    required this.isCirclePeer,
    required this.hasAnyCircle,
    this.userCity,
    this.joinedCircleIds = const {},
    required this.onBookmarkTap,
    required this.onRegisterTap,
    required this.onShowQRCodeTap,
    required this.onCancelAttendanceTap,
    required this.onOpenUrl,
  });

  @override
  Widget build(BuildContext context) {
    final isRegistered = event.userRegistration?.isRegistered == true;
    final isOnline =
        event.mode?.toLowerCase() == 'online' ||
        event.onlineMeetingUrl != null ||
        event.location == null;
    final now = DateTime.now();
    final isLive = now.isAfter(event.startAt) && now.isBefore(event.endAt);
    final isEnded = now.isAfter(event.endAt);
    final isToday =
        event.startAt.year == now.year &&
        event.startAt.month == now.month &&
        event.startAt.day == now.day;
    final durationHours =
        event.endAt.difference(event.startAt).inMinutes / 60.0;

    final scopeCategory = EventScopeHelper.classifyEvent(
      event,
      userCity: userCity,
      joinedCircleIds: joinedCircleIds,
    );
    final tag = EventScopeHelper.getCategoryLabel(scopeCategory);
    final tagBgColor = EventScopeHelper.getCategoryBadgeBgColor(scopeCategory);
    final tagTextColor = EventScopeHelper.getCategoryBadgeTextColor(scopeCategory);

    return Container(
      margin: const EdgeInsets.only(bottom: 24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
        ],
        border: Border.all(color: const Color(0xFFF1F5F9), width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (event.hasImage) ...[
            ClipRRect(
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(24),
              ),
              child: AspectRatio(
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
                  errorWidget: (context, url, error) => const SizedBox.shrink(),
                ),
              ),
            ),
          ],
          InkWell(
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => EventDetailsScreen(
                    event: event,
                    isCirclePeer: isCirclePeer,
                    hasAnyCircle: hasAnyCircle,
                    onRegisterTap: onRegisterTap,
                    onShowQRCodeTap: onShowQRCodeTap,
                    onCancelAttendanceTap: onCancelAttendanceTap,
                    onOpenUrl: onOpenUrl,
                  ),
                ),
              ).then((_) {
                if (context.mounted) {
                  context.read<EventBloc>().add(
                    const FetchEventsEvent(forceRefresh: true),
                  );
                }
              });
            },
            borderRadius: const BorderRadius.vertical(
              bottom: Radius.circular(24),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (event.circle != null &&
                      event.circle!.name.trim().toLowerCase() !=
                          event.title.trim().toLowerCase()) ...[
                    Row(
                      children: [
                        Icon(
                          Iconsax.activity,
                          size: 14,
                          color: AppColor.primary,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          event.circle!.name,
                          style: TextStyle(
                            color: AppColor.primary,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                  ],
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: tagBgColor,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              tag,
                              style: TextStyle(
                                color: tagTextColor,
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.5,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: isEnded
                                  ? const Color(0xFFF1F5F9)
                                  : isRegistered
                                  ? const Color(0xFFECFDF5)
                                  : isLive
                                  ? const Color(0xFFFEF2F2)
                                  : isToday
                                  ? const Color(0xFFFFF7ED)
                                  : const Color(0xFFEEF2FF),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Row(
                              children: [
                                if (isEnded)
                                  Container(
                                    width: 6,
                                    height: 6,
                                    decoration: const BoxDecoration(
                                      color: Color(0xFF64748B),
                                      shape: BoxShape.circle,
                                    ),
                                  )
                                else if (isRegistered)
                                  const Icon(
                                    Icons.check_circle_outline,
                                    color: Color(0xFF059669),
                                    size: 14,
                                  )
                                else
                                  Container(
                                    width: 6,
                                    height: 6,
                                    decoration: BoxDecoration(
                                      color: isLive
                                          ? const Color(0xFFEF4444)
                                          : isToday
                                          ? const Color(0xFFD97706)
                                          : const Color(0xFF4F46E5),
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                const SizedBox(width: 4),
                                Text(
                                  isEnded
                                      ? 'Ended'
                                      : isRegistered
                                      ? 'Registered'
                                      : isLive
                                      ? 'Live Now'
                                      : isToday
                                      ? 'Today'
                                      : 'Upcoming',
                                  style: TextStyle(
                                    color: isEnded
                                        ? const Color(0xFF64748B)
                                        : isRegistered
                                        ? const Color(0xFF059669)
                                        : isLive
                                        ? const Color(0xFFEF4444)
                                        : isToday
                                        ? const Color(0xFFD97706)
                                        : const Color(0xFF4F46E5),
                                    fontSize: 10,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      GestureDetector(
                        onTap: onBookmarkTap,
                        child: Icon(
                          isBookmarked
                              ? Icons.bookmark
                              : Icons.bookmark_outline,
                          color: isBookmarked
                              ? AppColor.primary
                              : const Color(0xFF9CA3AF),
                          size: 24,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    event.title,
                    style: const TextStyle(
                      color: Color(0xFF0F172A),
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      letterSpacing: -0.5,
                    ),
                  ),
                  const SizedBox(height: 12),
                  // Speakers row from API data
                  if (event.speakers.isNotEmpty) ...[
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Iconsax.microphone,
                          color: Color(0xFF9CA3AF),
                          size: 18,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            event.speakers.map((s) => s.name).take(2).join(', ') +
                                (event.speakers.length > 2
                                    ? ' +${event.speakers.length - 2} more'
                                    : ''),
                            style: const TextStyle(
                              color: Color(0xFF64748B),
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                  ],
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        isOnline ? Iconsax.video : Iconsax.location,
                        color: const Color(0xFF9CA3AF),
                        size: 18,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          event.locationText ??
                              event.location?.venueName ??
                              (event.location?.city != null
                                  ? '${event.location!.city}${event.location?.state != null ? ', ${event.location!.state}' : ''}'
                                  : (isOnline ? 'Online Meeting' : 'In-Person')),
                          style: const TextStyle(
                            color: Color(0xFF64748B),
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Iconsax.clock,
                        color: Color(0xFF9CA3AF),
                        size: 18,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          '${event.displayDate} · ${event.displayTime} · ${durationHours == durationHours.toInt() ? durationHours.toInt().toString() : durationHours.toStringAsFixed(1)} hrs',
                          style: const TextStyle(
                            color: Color(0xFF64748B),
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  // Price & Eligibility Info from API data
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        event.visitorRegistrationEnabled
                            ? 'Open to All'
                            : (isCirclePeer
                                ? 'Circle Members Only'
                                : 'Members Only'),
                        style: const TextStyle(
                          color: Color(0xFF94A3B8),
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: event.isPaid
                              ? const Color(0xFFF59E0B).withValues(alpha: 0.1)
                              : const Color(0xFF10B981).withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          event.isPaid ? '₹${event.ticketPrice}' : 'Free',
                          style: TextStyle(
                            color: event.isPaid
                                ? const Color(0xFFD97706)
                                : const Color(0xFF059669),
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: EventCTAButton(
                      event: event,
                      isRegisteringThisEvent: isRegisteringThisEvent,
                      isLive: isLive,
                      isRegistered: isRegistered,
                      isCirclePeer: isCirclePeer,
                      hasAnyCircle: hasAnyCircle,
                      onRegisterTap: onRegisterTap,
                      onShowQRCodeTap: onShowQRCodeTap,
                      onCancelAttendanceTap: onCancelAttendanceTap,
                      onOpenUrl: onOpenUrl,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
