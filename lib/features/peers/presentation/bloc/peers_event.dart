import 'package:equatable/equatable.dart';

import 'package:unity/models/member_model.dart';

abstract class PeersEvent extends Equatable {
  const PeersEvent();

  @override
  List<Object?> get props => [];
}

class LoadPeersData extends PeersEvent {
  final bool forceRefresh;
  const LoadPeersData({this.forceRefresh = false});

  @override
  List<Object?> get props => [forceRefresh];
}

class LoadMoreDiscoverPeers extends PeersEvent {}

class SearchPeers extends PeersEvent {
  final String query;
  final bool isLocationSearch;
  const SearchPeers(this.query, {this.isLocationSearch = false});

  @override
  List<Object?> get props => [query, isLocationSearch];
}

class AcceptConnectionRequestEvent extends PeersEvent {
  final String requestId;
  final String requesterId;
  const AcceptConnectionRequestEvent({
    required this.requestId,
    required this.requesterId,
  });

  @override
  List<Object?> get props => [requestId, requesterId];
}

class DeclineConnectionRequestEvent extends PeersEvent {
  final String requestId;
  const DeclineConnectionRequestEvent(this.requestId);

  @override
  List<Object?> get props => [requestId];
}

class CancelSentRequestEvent extends PeersEvent {
  final String requestId;
  const CancelSentRequestEvent(this.requestId);

  @override
  List<Object?> get props => [requestId];
}

class BlockPeerEvent extends PeersEvent {
  final String userId;
  const BlockPeerEvent(this.userId);

  @override
  List<Object?> get props => [userId];
}

class UnblockPeerEvent extends PeersEvent {
  final String userId;
  const UnblockPeerEvent(this.userId);

  @override
  List<Object?> get props => [userId];
}


class SyncPeerStatusLocally extends PeersEvent {
  final String memberId;
  final String? status; // 'pending', 'connected', etc.
  final bool? isFollowing;
  final bool? isBookmarked;
  final MemberListItem? member;

  const SyncPeerStatusLocally({
    required this.memberId,
    this.status,
    this.isFollowing,
    this.isBookmarked,
    this.member,
  });

  @override
  List<Object?> get props => [memberId, status, isFollowing, isBookmarked, member];
}

class FollowPeerEvent extends PeersEvent {
  final String userId;
  const FollowPeerEvent(this.userId);

  @override
  List<Object?> get props => [userId];
}

class UnfollowPeerEvent extends PeersEvent {
  final String userId;
  const UnfollowPeerEvent(this.userId);

  @override
  List<Object?> get props => [userId];
}

class DismissMatchEvent extends PeersEvent {
  final String memberId;
  const DismissMatchEvent(this.memberId);

  @override
  List<Object?> get props => [memberId];
}
