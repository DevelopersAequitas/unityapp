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
    final impactedPeer = json['impacted_peer'] as Map<String, dynamic>? ?? const {};
    final name = (impactedPeer['display_name']?.toString().trim() ??
                  json['impacted_peer_name']?.toString().trim() ??
                  '').trim();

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

    return SubmittedImpactModel(
      id: json['id']?.toString() ?? '',
      date: json['date'] != null ? DateTime.tryParse(json['date'].toString()) : null,
      action: json['action']?.toString() ?? '',
      status: json['status']?.toString() ?? 'pending',
      impactedPeerId: json['impacted_peer_id']?.toString() ?? '',
      impactedPeerName: name.isEmpty ? 'Peer' : name,
      impactedPeerPhoto: photoUrl,
      storyToShare: json['story_to_share']?.toString() ?? '',
      additionalRemarks: json['additional_remarks']?.toString() ?? '',
    );
  }
}
