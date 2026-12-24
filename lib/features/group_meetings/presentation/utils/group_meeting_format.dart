import 'package:flutter/material.dart';
import '../../../../core/theme/app_color.dart';
import '../../domain/entities/group_meeting_entity.dart';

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
  static String when(GroupMeetingEntity table) {
    final confirmed = table.confirmedStartsAt;
    if (confirmed != null) return dateTime(confirmed);
    if (table.times.length == 1) return dateTime(table.times.first.startsAt);
    return '${table.times.length} times to choose from';
  }

  static String billing(GroupMeetingBilling billing) => switch (billing) {
    GroupMeetingBilling.host => 'Sponsored by me',
    GroupMeetingBilling.split => 'Split between everyone',
    GroupMeetingBilling.members => 'Sponsored by members',
  };

  static String billingHint(GroupMeetingBilling billing) => switch (billing) {
    GroupMeetingBilling.host => 'You pay for everyone at the table.',
    GroupMeetingBilling.split => 'Everyone pays an equal share at the venue.',
    GroupMeetingBilling.members =>
      'The guests you choose share the bill, if they agree.',
  };

  static String whoPays(GroupMeetingEntity table) {
    switch (table.billing) {
      case GroupMeetingBilling.host:
        return table.isHost
            ? 'Sponsored by you'
            : 'Sponsored by ${table.host.name}';
      case GroupMeetingBilling.split:
        return 'Split between everyone';
      case GroupMeetingBilling.members:
        final names = table.guests
            .where((g) => table.sponsorIds.contains(g.peer.id))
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
