import 'package:equatable/equatable.dart';

class P2PMeetingMedia extends Equatable {
  final String fileId;
  final String mediaType;
  final String? url;
  final String? mimeType;
  final String? originalName;
  final int? size;

  const P2PMeetingMedia({
    required this.fileId,
    required this.mediaType,
    this.url,
    this.mimeType,
    this.originalName,
    this.size,
  });

  @override
  List<Object?> get props => [
        fileId,
        mediaType,
        url,
        mimeType,
        originalName,
        size,
      ];
}

class P2PMeeting extends Equatable {
  final String id;
  final String peerUserId;
  final String peerUserName;
  final String? peerDisplayName;
  final String? peerAvatar;
  final DateTime meetingDate;
  final String meetingPlace;
  final String remarks;
  final DateTime createdAt;
  final bool isInitiatedByMe;
  final List<P2PMeetingMedia>? media;

  const P2PMeeting({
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
    this.media,
  });

  String get displayName => peerDisplayName ?? peerUserName;

  String get formattedDate {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final meetingDay = DateTime(
      meetingDate.year,
      meetingDate.month,
      meetingDate.day,
    );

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

  @override
  List<Object?> get props => [
        id,
        peerUserId,
        peerUserName,
        peerDisplayName,
        peerAvatar,
        meetingDate,
        meetingPlace,
        remarks,
        createdAt,
        isInitiatedByMe,
        media,
      ];
}
