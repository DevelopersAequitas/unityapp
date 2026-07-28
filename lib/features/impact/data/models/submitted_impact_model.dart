import 'package:unity/core/constants/api_endpoints.dart';
import 'package:unity/features/impact/domain/entities/submitted_impact.dart';

class SubmittedImpactModel extends SubmittedImpact {
  const SubmittedImpactModel({
    required super.id,
    super.date,
    required super.action,
    required super.status,
    required super.impactedPeerId,
    required super.impactedPeerName,
    required super.impactedPeerPhoto,
    required super.storyToShare,
    required super.additionalRemarks,
  });

  factory SubmittedImpactModel.fromJson(Map<String, dynamic> json) {
    final impactedPeer = json['impacted_peer'] as Map<String, dynamic>? ??
        json['affected_user'] as Map<String, dynamic>? ??
        const {};

    final affectedDisplayName = impactedPeer['display_name']?.toString().trim();
    final affectedFullName =
        '${impactedPeer['first_name'] ?? ''} ${impactedPeer['last_name'] ?? ''}'.trim();

    final name = (affectedDisplayName != null && affectedDisplayName.isNotEmpty)
        ? affectedDisplayName
        : (affectedFullName.isNotEmpty
            ? affectedFullName
            : (json['impacted_peer_name']?.toString().trim().isNotEmpty == true
                ? json['impacted_peer_name'].toString().trim()
                : (json['title']?.toString().trim().isNotEmpty == true
                    ? json['title'].toString().trim()
                    : (json['action_label']?.toString().trim().isNotEmpty == true
                        ? json['action_label'].toString().trim()
                        : 'Peer'))));

    String photoUrl = '';
    String? rawUrl = impactedPeer['profile_photo_url']?.toString() ??
        impactedPeer['profile_photo']?.toString();
    rawUrl = rawUrl?.trim();
    if (rawUrl != null && rawUrl.isNotEmpty) {
      if (rawUrl.startsWith('http://') || rawUrl.startsWith('https://')) {
        photoUrl = rawUrl;
      } else {
        photoUrl = '${ApiEndpoints.baseUrl}/files/$rawUrl';
      }
    }

    final action = (json['action_label']?.toString().trim().isNotEmpty == true)
        ? json['action_label'].toString().trim()
        : (json['action']?.toString().trim().isNotEmpty == true
            ? json['action'].toString().trim()
            : (json['activity_type']?.toString().trim().isNotEmpty == true
                ? json['activity_type'].toString().trim()
                : ''));

    final status = (json['status']?.toString().trim().isNotEmpty == true)
        ? json['status'].toString().trim()
        : 'Approved';

    final story = (json['description']?.toString().trim().isNotEmpty == true)
        ? json['description'].toString().trim()
        : (json['story_to_share']?.toString().trim().isNotEmpty == true
            ? json['story_to_share'].toString().trim()
            : (json['remarks']?.toString().trim().isNotEmpty == true
                ? json['remarks'].toString().trim()
                : (json['activity_details'] is Map &&
                        json['activity_details']['comment']?.toString().trim().isNotEmpty == true
                    ? json['activity_details']['comment'].toString().trim()
                    : '')));

    final rawDateStr = json['created_at']?.toString() ??
        json['date']?.toString() ??
        (json['activity_details'] is Map ? json['activity_details']['deal_date']?.toString() : null);

    final peerId = json['impacted_peer_id']?.toString() ??
        impactedPeer['id']?.toString() ??
        (json['activity_details'] is Map ? json['activity_details']['to_user_id']?.toString() : null) ??
        '';

    return SubmittedImpactModel(
      id: json['id']?.toString() ?? '',
      date: rawDateStr != null ? DateTime.tryParse(rawDateStr) : null,
      action: action,
      status: status,
      impactedPeerId: peerId,
      impactedPeerName: name,
      impactedPeerPhoto: photoUrl,
      storyToShare: story,
      additionalRemarks: json['additional_remarks']?.toString() ?? json['remarks']?.toString() ?? '',
    );
  }
}
