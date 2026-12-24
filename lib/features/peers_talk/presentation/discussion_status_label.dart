String discussionStatusLabel(String value) {
  switch (value.toLowerCase()) {
    case 'idle':
      return 'Not started yet';
    case 'live':
      return 'Live now';
    case 'scheduled':
      return 'Scheduled';
    case 'ended':
      return 'Ended';
    case 'cancelled':
      return 'Cancelled';
    default:
      final status = value.trim();
      return status.isEmpty ? 'Group Discussion' : status.replaceAll('_', ' ');
  }
}
