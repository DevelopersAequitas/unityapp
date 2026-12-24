import 'package:flutter/material.dart';
import '../../../../core/theme/app_color.dart';
import '../../domain/entities/group_meeting_entity.dart';
import '../../domain/entities/group_meeting_type_entity.dart';

/// Wording shared by the Group Meeting screens.
class GroupMeetingFormat {
  GroupMeetingFormat._();

  static const List<String> _days = [
    'Mon',
    'Tue',
    'Wed',
    'Thu',
    'Fri',
    'Sat',
    'Sun',
  ];
  static const List<String> _months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  /// "Fri 8 Jan, 1:00 PM", with the year when it is not this year.
  static String dateTime(DateTime time) {
    final hour = time.hour % 12 == 0 ? 12 : time.hour % 12;
    final minute = time.minute.toString().padLeft(2, '0');
    final year = time.year == DateTime.now().year ? '' : ' ${time.year}';
    return '${_days[time.weekday - 1]} ${time.day} ${_months[time.month - 1]}$year, '
        '$hour:$minute ${time.hour < 12 ? 'AM' : 'PM'}';
  }

  /// The confirmed time, the only time offered, or how many there are.
  static String when(GroupMeetingEntity meeting) {
    final confirmed = meeting.confirmedStartsAt;
    if (confirmed != null) return dateTime(confirmed);
    if (meeting.times.length == 1) {
      return dateTime(meeting.times.first.startsAt);
    }
    return '${meeting.times.length} times to choose from';
  }

  static const List<String> declineReasons = [
    "I'm not free then",
    'The place is too far',
    'I already have plans',
    'Not this time',
    otherReason,
  ];
  static const String otherReason = 'Something else';

  static IconData typeIcon(String? key) => switch (key) {
    'breakfast' => Icons.free_breakfast_outlined,
    'lunch' => Icons.lunch_dining_outlined,
    'high_tea' => Icons.emoji_food_beverage_outlined,
    'dinner' => Icons.dinner_dining_outlined,
    _ => Icons.groups_outlined,
  };

  static String typeHint(String key) => switch (key) {
    'breakfast' => 'Start the day together',
    'lunch' => 'Talk business midday',
    'high_tea' => 'A relaxed evening chat',
    'dinner' => 'Take your time together',
    _ => '',
  };

  /// Where the time picker opens for each type.
  static TimeOfDay suggestedTime(GroupMeetingType? type) => switch (type?.key) {
    'breakfast' => const TimeOfDay(hour: 9, minute: 0),
    'high_tea' => const TimeOfDay(hour: 16, minute: 30),
    'dinner' => const TimeOfDay(hour: 20, minute: 0),
    _ => const TimeOfDay(hour: 13, minute: 0),
  };

  static List<String> titleIdeas(GroupMeetingType type) => [
    for (final kind in ['Business', 'Founders', 'Networking'])
      '$kind ${type.label.toLowerCase()}',
  ];

  static String billing(GroupMeetingBilling billing) => switch (billing) {
    GroupMeetingBilling.host => 'Sponsored by me',
    GroupMeetingBilling.split => 'Split between everyone',
    GroupMeetingBilling.members => 'Sponsored by members',
  };

  static String billingHint(GroupMeetingBilling billing) => switch (billing) {
    GroupMeetingBilling.host => 'You pay for everyone at the group meeting.',
    GroupMeetingBilling.split => 'Everyone pays an equal share at the venue.',
    GroupMeetingBilling.members =>
      'The guests you choose share the bill, if they agree.',
  };

  static String whoPays(GroupMeetingEntity meeting) {
    switch (meeting.billing) {
      case GroupMeetingBilling.host:
        return meeting.isHost
            ? 'Sponsored by you'
            : 'Sponsored by ${meeting.host.name}';
      case GroupMeetingBilling.split:
        return 'Split between everyone';
      case GroupMeetingBilling.members:
        final names = meeting.guests
            .where((g) => meeting.sponsorIds.contains(g.peer.id))
            .map((g) => g.peer.name);
        return names.isEmpty
            ? 'Sponsor not chosen yet'
            : 'Sponsored by ${names.join(', ')}';
    }
  }

  static String blocker(GroupMeetingBlocker blocker) => switch (blocker) {
    GroupMeetingBlocker.notEnoughGuests => 'More guests must accept',
    GroupMeetingBlocker.placeMissing => 'Pick a place',
    GroupMeetingBlocker.sponsorNotAgreed => 'Every sponsor must agree',
  };

  static (String, Color) status(GroupMeetingStatus status) => switch (status) {
    GroupMeetingStatus.open => ('Open', AppColor.primaryBlue),
    GroupMeetingStatus.confirmed => ('Confirmed', AppColor.success),
    GroupMeetingStatus.completed => ('Met', AppColor.success),
    GroupMeetingStatus.cancelled => ('Cancelled', AppColor.error),
    GroupMeetingStatus.expired => ('Expired', AppColor.warning),
  };

  static (String, Color) guestStatus(GroupMeetingGuestStatus status) =>
      switch (status) {
        GroupMeetingGuestStatus.pending => ('Waiting', AppColor.warning),
        GroupMeetingGuestStatus.accepted => ('Going', AppColor.success),
        GroupMeetingGuestStatus.declined => ("Can't come", AppColor.error),
        GroupMeetingGuestStatus.left => ('Left', AppColor.error),
        GroupMeetingGuestStatus.removed => ('Removed', AppColor.error),
        GroupMeetingGuestStatus.closed => ('No reply', AppColor.warning),
      };
}
