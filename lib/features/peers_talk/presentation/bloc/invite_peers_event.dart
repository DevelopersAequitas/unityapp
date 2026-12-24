import 'package:equatable/equatable.dart';
import '../../../peers/domain/entities/peer_entity.dart';

sealed class InvitePeersEvent extends Equatable {
  const InvitePeersEvent();
  @override
  List<Object?> get props => [];
}

final class InvitePeersStarted extends InvitePeersEvent {
  const InvitePeersStarted();
}

final class InvitePeerToggled extends InvitePeersEvent {
  const InvitePeerToggled(this.peer);
  final PeerEntity peer;
  @override
  List<Object?> get props => [peer];
}

final class InvitePeersSubmitted extends InvitePeersEvent {
  const InvitePeersSubmitted();
}
