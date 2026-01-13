class P2PMeetingModel {
  final String id;
  final String peerUserId;
  final String peerUserName;
  final String? peerDisplayName;
  final String? peerAvatar;
  final DateTime meetingDate;
  final String meetingPlace;
  final String remarks;
  final DateTime createdAt;
  final bool isInitiatedByMe; // true if current user initiated, false if peer initiated

  P2PMeetingModel({
    required this.id,
    required this.peerUserId,
    required this.peerUserName,
    this.peerDisplayName,
    this.peerAvatar,
    required this.meetingDate,
    required this.meetingPlace,
    required this.remarks,
    required this.createdAt,
    required this.isInitiatedByMe,
  });

  String get displayName => peerDisplayName ?? peerUserName;
  
  String get formattedDate {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final meetingDay = DateTime(meetingDate.year, meetingDate.month, meetingDate.day);
    
    if (meetingDay == today) {
      return 'Today';
    } else if (meetingDay == today.add(const Duration(days: 1))) {
      return 'Tomorrow';
    } else if (meetingDay == today.subtract(const Duration(days: 1))) {
      return 'Yesterday';
    } else {
      return '${meetingDate.day}/${meetingDate.month}/${meetingDate.year}';
    }
  }
}

















