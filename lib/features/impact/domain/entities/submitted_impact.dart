class SubmittedImpact {
  final String id;
  final DateTime? date;
  final String action;
  final String status;
  final String impactedPeerId;
  final String impactedPeerName;
  final String impactedPeerPhoto;
  final String storyToShare;
  final String additionalRemarks;

  const SubmittedImpact({
    required this.id,
    this.date,
    required this.action,
    required this.status,
    required this.impactedPeerId,
    required this.impactedPeerName,
    required this.impactedPeerPhoto,
    required this.storyToShare,
    required this.additionalRemarks,
  });
}
