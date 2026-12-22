import '../../domain/entities/raised_hand_entity.dart';
import '../../talk_api.dart';

class RaisedHandModel {
  const RaisedHandModel({
    required this.id,
    required this.userId,
    required this.displayName,
    this.photoUrl,
  });

  final String id;
  final String userId;
  final String displayName;
  final String? photoUrl;

  factory RaisedHandModel.fromJson(Json json) {
    final user = json['user'] is Json
        ? json['user'] as Json
        : const <String, dynamic>{};
    return RaisedHandModel(
      id: json['id']?.toString() ?? '',
      userId:
          (json['user_id'] ?? json['peer_id'] ?? user['id'])?.toString() ?? '',
      displayName:
          (user['display_name'] ??
                  user['name'] ??
                  json['display_name'] ??
                  'Peer')
              .toString(),
      photoUrl:
          (user['profile_photo_url'] ??
                  user['photo_url'] ??
                  json['profile_photo_url'])
              ?.toString(),
    );
  }

  RaisedHandEntity toEntity() => RaisedHandEntity(
    id: id,
    userId: userId,
    displayName: displayName,
    photoUrl: photoUrl,
  );
}

class RaisedHandsSnapshotModel {
  const RaisedHandsSnapshotModel({
    required this.raisedUserIds,
    required this.pendingHands,
    required this.isRaised,
    this.ownUserId,
    this.approvedUserIds = const {},
  });

  final Set<String> raisedUserIds;
  final List<RaisedHandModel> pendingHands;
  final bool isRaised;
  final String? ownUserId;
  final Set<String> approvedUserIds;
}
