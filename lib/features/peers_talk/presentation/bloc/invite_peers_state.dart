import 'package:equatable/equatable.dart';
import '../../../peers/domain/entities/peer_entity.dart';
import '../../domain/entities/discussion_session_entity.dart';

enum InvitePeersStatus { initial, sending, sent, error }

class InvitePeersState extends Equatable {
  const InvitePeersState({
    this.status = InvitePeersStatus.initial,
    this.access = const DiscussionInviteAccessEntity(),
    this.selected = const {},
    this.message = '',
  });
  final InvitePeersStatus status;
  final DiscussionInviteAccessEntity access;

  /// Selected Peers by id, in the order they were added.
  final Map<String, PeerEntity> selected;

  /// The result when sent, or what went wrong.
  final String message;

  bool get isSending => status == InvitePeersStatus.sending;
  List<String> get chosenIds => [
    for (final id in selected.keys)
      if (!access.excludedIds.contains(id)) id,
  ];

  /// Selected Peers first, then the rest of [results].
  List<PeerEntity> visible(List<PeerEntity> results) => [
    for (final peer in {
      ...selected,
      for (final peer in results) peer.id: peer,
    }.values)
      if (!access.excludedIds.contains(peer.id)) peer,
  ];

  InvitePeersState copyWith({
    InvitePeersStatus? status,
    DiscussionInviteAccessEntity? access,
    Map<String, PeerEntity>? selected,
    String? message,
  }) => InvitePeersState(
    status: status ?? this.status,
    access: access ?? this.access,
    selected: selected ?? this.selected,
    message: message ?? this.message,
  );

  @override
  List<Object?> get props => [status, access, selected, message];
}
