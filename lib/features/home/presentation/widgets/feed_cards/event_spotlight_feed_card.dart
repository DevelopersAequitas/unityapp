import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:unity_app/core/router/app_router.dart';
import 'package:unity_app/core/theme/app_color.dart';
import 'package:unity_app/core/theme/app_typography.dart';
import 'package:unity_app/features/events/domain/entities/event_entity.dart';

/// Style 1: Community Spotlight Post format for Upcoming Events Spotlight.
/// Uses the app's brand red-blue gradient for the primary action button.
class EventSpotlightFeedCard extends StatelessWidget {
  final EventEntity? event;
  final String? title;
  final String? dateString;
  final String? locationString;
  final VoidCallback? onViewDetails;
  final VoidCallback? onDismiss;

  const EventSpotlightFeedCard({
    super.key,
    this.event,
    this.title,
    this.dateString,
    this.locationString,
    this.onViewDetails,
    this.onDismiss,
  });

  static const _months = [
    'JAN',
    'FEB',
    'MAR',
    'APR',
    'MAY',
    'JUN',
    'JUL',
    'AUG',
    'SEP',
    'OCT',
    'NOV',
    'DEC',
  ];

  String get _resolvedTitle {
    if (title != null && title!.isNotEmpty) return title!;
    if (event != null && event!.title.isNotEmpty) return event!.title;
    return '';
  }

  String get _resolvedDay {
    if (event?.startAt != null) {
      return event!.startAt!.day.toString().padLeft(2, '0');
    }
    return '';
  }

  String get _resolvedMonth {
    if (event?.startAt != null &&
        event!.startAt!.month >= 1 &&
        event!.startAt!.month <= 12) {
      return _months[event!.startAt!.month - 1];
    }
    return '';
  }

  String get _resolvedLocation {
    if (locationString != null && locationString!.isNotEmpty) {
      return locationString!;
    }
    if (event != null) {
      if (event!.location != null && event!.location!.isNotEmpty) {
        return event!.location!;
      }
      if (event!.mode.toLowerCase() == 'online') return 'Virtual Event (App)';
      if (event!.circle?.name != null && event!.circle!.name.isNotEmpty) {
        return '${event!.circle!.name} · In-Person';
      }
      if (event!.mode.toLowerCase() == 'in_person') return 'In-Person Meetup';
      if (event!.mode.isNotEmpty) return event!.mode;
    }
    return 'In-Person Meetup';
  }

  String? get _resolvedVenue {
    final venue = event?.venueName?.trim();
    return venue == null || venue.isEmpty ? null : venue;
  }

  String? get _resolvedCity {
    final city = event?.cityName?.trim();
    return city == null || city.isEmpty ? null : city;
  }

  String get _resolvedDateTime {
    final displayParts = [event?.displayDate, event?.displayTime]
        .whereType<String>()
        .map((part) => part.trim())
        .where((part) => part.isNotEmpty)
        .toList();
    if (displayParts.isNotEmpty) return displayParts.join(' · ');
    if (dateString?.trim().isNotEmpty == true) return dateString!.trim();
    if (event?.startAt != null) {
      final start = event!.startAt!.toLocal();
      final hour = start.hour % 12 == 0 ? 12 : start.hour % 12;
      final minute = start.minute.toString().padLeft(2, '0');
      final meridiem = start.hour >= 12 ? 'PM' : 'AM';
      return '${start.day} ${_months[start.month - 1]} · $hour:$minute $meridiem';
    }
    return 'Date to be announced';
  }

  Widget _eventPhoto() {
    final imageUrl = event?.imageUrl?.trim();
    final fallback = Image.asset(
      'assets/images/event-spotlight-default.png',
      fit: BoxFit.cover,
    );
    if (imageUrl == null || imageUrl.isEmpty) return fallback;
    return CachedNetworkImage(
      imageUrl: imageUrl,
      fit: BoxFit.cover,
      fadeInDuration: Duration.zero,
      useOldImageOnUrlChange: true,
      placeholder: (_, _) => const ColoredBox(color: Color(0xFFE9EEF6)),
      errorWidget: (_, _, _) => fallback,
    );
  }

  void _handleView(BuildContext context) {
    if (onViewDetails != null) {
      onViewDetails!();
    } else if (event != null && event!.eventId.isNotEmpty) {
      Navigator.of(context).pushNamed(
        AppRoutes.eventDetail,
        arguments: event,
      );
    } else {
      Navigator.of(context).pushNamed(AppRoutes.events);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_resolvedTitle.isEmpty && event == null) {
      return const SizedBox.shrink();
    }

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryTextColor =
        isDark ? AppColor.darkTextPrimary : AppColor.lightTextPrimary;
    final secondaryTextColor = isDark
        ? AppColor.darkTextSecondary
        : AppColor.lightTextSecondary;

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      decoration: BoxDecoration(
        color: isDark ? AppColor.darkSurface : Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isDark ? AppColor.darkBorder : AppColor.lightBorder,
          width: 0.9,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.25 : 0.035),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
              child: Row(
                children: [
                  Image.asset(
                    'assets/logo/logo-full.png',
                    width: 142,
                    height: 30,
                    fit: BoxFit.contain,
                    alignment: Alignment.centerLeft,
                  ),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: AppColor.secondaryBlue.withValues(alpha: 0.09),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Text(
                      'UPCOMING EVENT',
                      style: TextStyle(
                        color: AppColor.secondaryBlue,
                        fontSize: 9,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.35,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(
              height: 174,
              width: double.infinity,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  _eventPhoto(),
                  Positioned(
                    top: 12,
                    right: 12,
                    child: Container(
                      width: 58,
                      height: 62,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.2),
                            blurRadius: 12,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            _resolvedMonth.isNotEmpty
                                ? _resolvedMonth
                                : 'DATE',
                            style: const TextStyle(
                              color: AppColor.secondaryBlue,
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.4,
                            ),
                          ),
                          Text(
                            _resolvedDay.isNotEmpty ? _resolvedDay : '—',
                            style: const TextStyle(
                              color: Color(0xFF14213D),
                              fontSize: 23,
                              fontWeight: FontWeight.w900,
                              height: 1.05,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _resolvedTitle,
                    style: AppTypography.titleMedium.copyWith(
                      color: primaryTextColor,
                      fontWeight: FontWeight.w800,
                      height: 1.2,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 12),
                  if (_resolvedVenue != null) ...[
                    _EventDetailRow(
                      icon: Icons.location_on_outlined,
                      label: 'VENUE',
                      value: _resolvedVenue!,
                      labelColor: secondaryTextColor,
                      valueColor: primaryTextColor,
                    ),
                    const SizedBox(height: 10),
                  ],
                  if (_resolvedCity != null) ...[
                    _EventDetailRow(
                      icon: Icons.location_city_outlined,
                      label: 'CITY',
                      value: _resolvedCity!,
                      labelColor: secondaryTextColor,
                      valueColor: primaryTextColor,
                    ),
                    const SizedBox(height: 10),
                  ],
                  if (_resolvedVenue == null) ...[
                    _EventDetailRow(
                      icon: Icons.location_on_outlined,
                      label: 'VENUE / LOCATION',
                      value: _resolvedLocation,
                      labelColor: secondaryTextColor,
                      valueColor: primaryTextColor,
                    ),
                    const SizedBox(height: 10),
                  ],
                  _EventDetailRow(
                    icon: Icons.schedule_rounded,
                    label: 'DATE & TIME',
                    value: _resolvedDateTime,
                    labelColor: secondaryTextColor,
                    valueColor: primaryTextColor,
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    height: 44,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: AppColor.brandGradient,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Material(
                        color: Colors.transparent,
                        child: InkWell(
                          onTap: () => _handleView(context),
                          borderRadius: BorderRadius.circular(10),
                          child: const Center(
                            child: Text(
                              'View event',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 14,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EventDetailRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color labelColor;
  final Color valueColor;

  const _EventDetailRow({
    required this.icon,
    required this.label,
    required this.value,
    required this.labelColor,
    required this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 1),
          child: Icon(icon, size: 18, color: AppColor.secondaryBlue),
        ),
        const SizedBox(width: 9),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  color: labelColor,
                  fontSize: 9,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.55,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: TextStyle(
                  color: valueColor,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  height: 1.25,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Keeps the timeline event card mounted when it scrolls outside the viewport.
class KeepAliveEventSpotlightFeedCard extends StatefulWidget {
  final EventEntity event;

  const KeepAliveEventSpotlightFeedCard({super.key, required this.event});

  @override
  State<KeepAliveEventSpotlightFeedCard> createState() =>
      _KeepAliveEventSpotlightFeedCardState();
}

class _KeepAliveEventSpotlightFeedCardState
    extends State<KeepAliveEventSpotlightFeedCard>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return EventSpotlightFeedCard(event: widget.event);
  }
}
