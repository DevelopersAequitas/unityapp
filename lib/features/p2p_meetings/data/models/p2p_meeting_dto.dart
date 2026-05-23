import '../../domain/entities/p2p_meeting.dart';

class P2PMeetingDTO extends P2PMeeting {
  const P2PMeetingDTO({
    required super.id,
    required super.peerUserId,
    required super.peerUserName,
    super.peerDisplayName,
    super.peerAvatar,
    required super.meetingDate,
    required super.meetingPlace,
    required super.remarks,
    required super.createdAt,
    required super.isInitiatedByMe,
    super.media,
  });

  factory P2PMeetingDTO.fromJson(Map<String, dynamic> json, String currentUserId, {required bool isInitiated}) {
    final id = json['id']?.toString() ?? '';
    final meetingDateStr = json['meeting_date']?.toString() ?? '';
    final createdAtStr = json['created_at']?.toString() ?? '';

    DateTime meetingDate;
    try {
      meetingDate = DateTime.parse(meetingDateStr);
    } catch (_) {
      meetingDate = DateTime.now();
    }

    DateTime createdAt;
    try {
      createdAt = DateTime.parse(createdAtStr);
    } catch (_) {
      createdAt = DateTime.now();
    }

    final displayName = json['peer_name']?.toString().trim() ??
        json['other_user_name']?.toString().trim() ??
        'Unknown';

    final peerUserId = json['peer_user_id']?.toString() ?? '';
    String? peerAvatar = json['other_user_profile_photo_url']?.toString();
    if (peerAvatar != null) {
      peerAvatar = peerAvatar.trim();
      if (peerAvatar.isEmpty) peerAvatar = null;
    }

    // Default image check
    String finalAvatar = '';
    if (peerAvatar != null && peerAvatar.isNotEmpty) {
      final trimmed = peerAvatar.trim();
      if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
        finalAvatar = trimmed;
      }
    }

    // Deserialize media
    List<P2PMeetingMedia> media = [];
    if (json['media'] != null) {
      final rawMedia = json['media'];
      if (rawMedia is List) {
        media = rawMedia.map((m) {
          final fileId = m['file_id']?.toString() ?? m['id']?.toString() ?? '';
          final mediaType = m['media_type']?.toString() ?? 'image';
          final url = m['url']?.toString();
          final mimeType = m['mime_type']?.toString();
          final originalName = m['original_name']?.toString();
          
          int? size;
          if (m['size'] != null) {
            if (m['size'] is int) {
              size = m['size'] as int;
            } else {
              size = int.tryParse(m['size'].toString());
            }
          }

          return P2PMeetingMedia(
            fileId: fileId,
            mediaType: mediaType,
            url: url,
            mimeType: mimeType,
            originalName: originalName,
            size: size,
          );
        }).toList();
      }
    }

    return P2PMeetingDTO(
      id: id,
      peerUserId: peerUserId,
      peerUserName: displayName,
      peerDisplayName: displayName,
      peerAvatar: finalAvatar.isEmpty ? null : finalAvatar,
      meetingDate: meetingDate,
      meetingPlace: json['meeting_place']?.toString() ?? '',
      remarks: json['remarks']?.toString() ?? '',
      createdAt: createdAt,
      isInitiatedByMe: isInitiated,
      media: media,
    );
  }
}
