import 'package:flutter/material.dart';
import 'package:unity/models/event_model.dart';
import 'package:unity/theme/color/app_color.dart';

/// Represents the geographical and organizational scope of an event.
enum EventScopeCategory {
  global,
  city,
  circle,
  crossCircle,
  otherCity,
  other,
}

/// Helper class for event classification, prioritization, and badge styling.
class EventScopeHelper {
  /// Classifies an [EventModel] based on user's profile location and joined circles.
  static EventScopeCategory classifyEvent(
    EventModel event, {
    String? userCity,
    Set<String> joinedCircleIds = const {},
  }) {
    final cat = event.eventCategory?.trim().toLowerCase() ?? '';
    final evType = event.eventType.trim().toLowerCase();
    final city = event.location?.city?.trim().toLowerCase() ?? '';
    final normalizedUserCity = userCity?.trim().toLowerCase() ?? '';
    final hasUserCity = normalizedUserCity.isNotEmpty;

    // 1. GLOBAL: Explicit national/global category, or virtual/online event without circle
    final isExplicitGlobal = cat == 'global' ||
        cat == 'national' ||
        evType == 'global' ||
        evType == 'global_event' ||
        evType == 'national_event';

    final isImplicitGlobal = event.circle == null &&
        (city.isEmpty ||
            city == 'all' ||
            city == 'india' ||
            city == 'national' ||
            city == 'global') &&
        (event.locationText == null ||
            event.locationText!.isEmpty ||
            event.mode?.toLowerCase() == 'online');

    if (isExplicitGlobal || isImplicitGlobal) {
      return EventScopeCategory.global;
    }

    // 2. CITY: Event taking place in user's own city
    if (hasUserCity) {
      final List<String> locationParts = [
        if (event.locationText != null) event.locationText!,
        if (event.location?.venueName != null) event.location!.venueName!,
        if (event.location?.addressLine != null) event.location!.addressLine!,
        city,
      ];
      final combinedLoc = locationParts.join(' ').toLowerCase();

      final matchesCity = (city.isNotEmpty && city == normalizedUserCity) ||
          combinedLoc.contains(normalizedUserCity);

      if (matchesCity) {
        return EventScopeCategory.city;
      }
    }

    // 3. CIRCLE: Event belonging to a circle that the user has joined
    final circleId = event.circle?.id.toString();
    final isJoinedCircle = circleId != null && joinedCircleIds.contains(circleId);
    if (isJoinedCircle) {
      return EventScopeCategory.circle;
    }

    // 4. CROSS CIRCLE: Event belonging to a circle that the user has NOT joined
    if (event.circle != null && !isJoinedCircle) {
      return EventScopeCategory.crossCircle;
    }

    // 5. OTHER CITY: Event in another known city different from user's city
    if (city.isNotEmpty && (!hasUserCity || city != normalizedUserCity)) {
      return EventScopeCategory.otherCity;
    }

    // 6. OTHER / DEFAULT
    return EventScopeCategory.other;
  }

  /// Priority value for sorting (1 = highest priority).
  static int getCategoryPriority(EventScopeCategory category) {
    switch (category) {
      case EventScopeCategory.global:
        return 1;
      case EventScopeCategory.city:
        return 2;
      case EventScopeCategory.circle:
        return 3;
      case EventScopeCategory.crossCircle:
        return 4;
      case EventScopeCategory.otherCity:
        return 5;
      case EventScopeCategory.other:
        return 6;
    }
  }

  /// Returns user-friendly badge label.
  static String getCategoryLabel(EventScopeCategory category) {
    switch (category) {
      case EventScopeCategory.global:
        return 'GLOBAL';
      case EventScopeCategory.city:
        return 'CITY';
      case EventScopeCategory.circle:
        return 'CIRCLE';
      case EventScopeCategory.crossCircle:
        return 'CROSS CIRCLE';
      case EventScopeCategory.otherCity:
        return 'OTHER CITY';
      case EventScopeCategory.other:
        return 'EVENT';
    }
  }

  /// Badge background color.
  static Color getCategoryBadgeBgColor(EventScopeCategory category) {
    switch (category) {
      case EventScopeCategory.global:
        return const Color(0xFF6366F1).withValues(alpha: 0.12);
      case EventScopeCategory.city:
        return const Color(0xFF0EA5E9).withValues(alpha: 0.12);
      case EventScopeCategory.circle:
        return AppColor.primary.withValues(alpha: 0.12);
      case EventScopeCategory.crossCircle:
        return const Color(0xFFF59E0B).withValues(alpha: 0.12);
      case EventScopeCategory.otherCity:
        return const Color(0xFF64748B).withValues(alpha: 0.12);
      case EventScopeCategory.other:
        return const Color(0xFF8B5CF6).withValues(alpha: 0.12);
    }
  }

  /// Badge text and icon color.
  static Color getCategoryBadgeTextColor(EventScopeCategory category) {
    switch (category) {
      case EventScopeCategory.global:
        return const Color(0xFF4F46E5);
      case EventScopeCategory.city:
        return const Color(0xFF0284C7);
      case EventScopeCategory.circle:
        return AppColor.primary;
      case EventScopeCategory.crossCircle:
        return const Color(0xFFD97706);
      case EventScopeCategory.otherCity:
        return const Color(0xFF475569);
      case EventScopeCategory.other:
        return const Color(0xFF7C3AED);
    }
  }
}
