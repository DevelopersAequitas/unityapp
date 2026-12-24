import 'package:equatable/equatable.dart';
import '../../../peers/domain/entities/peer_entity.dart';

enum DiscussionGuestRole { listener, speaker, moderator }

class DiscussionGuestEntity extends Equatable {
  const DiscussionGuestEntity(this.peer, this.role);
  final PeerEntity peer;
  final DiscussionGuestRole role;
  @override
  List<Object?> get props => [peer, role];
}
