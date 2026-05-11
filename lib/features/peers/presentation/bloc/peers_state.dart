import 'package:equatable/equatable.dart';
import 'package:unity/models/member_model.dart';
import 'package:unity/models/connection_model.dart';

abstract class PeersState extends Equatable {
  const PeersState();

  @override
  List<Object?> get props => [];
}

class PeersInitial extends PeersState {}

class PeersLoading extends PeersState {}

class PeersLoaded extends PeersState {
  final List<MemberListItem> discoverMembers;
  final List<ConnectionModel> connections;
  final List<ConnectionRequestModel> incomingRequests;
  final List<SentRequestModel> sentRequests;
  final Set<String> blockedUserIds;
  final Set<String> followedUserIds;
  final bool hasMoreDiscover;
  final int discoverPage;
  final String? errorMessage;

  const PeersLoaded({
    required this.discoverMembers,
    required this.connections,
    required this.incomingRequests,
    required this.sentRequests,
    required this.blockedUserIds,
    this.followedUserIds = const {},
    this.hasMoreDiscover = true,
    this.discoverPage = 1,
    this.errorMessage,
  });

  @override
  List<Object?> get props => [
        discoverMembers,
        connections,
        incomingRequests,
        sentRequests,
        blockedUserIds,
        followedUserIds,
        hasMoreDiscover,
        discoverPage,
        errorMessage,
      ];

  PeersLoaded copyWith({
    List<MemberListItem>? discoverMembers,
    List<ConnectionModel>? connections,
    List<ConnectionRequestModel>? incomingRequests,
    List<SentRequestModel>? sentRequests,
    Set<String>? blockedUserIds,
    Set<String>? followedUserIds,
    bool? hasMoreDiscover,
    int? discoverPage,
    String? errorMessage,
  }) {
    return PeersLoaded(
      discoverMembers: discoverMembers ?? this.discoverMembers,
      connections: connections ?? this.connections,
      incomingRequests: incomingRequests ?? this.incomingRequests,
      sentRequests: sentRequests ?? this.sentRequests,
      blockedUserIds: blockedUserIds ?? this.blockedUserIds,
      followedUserIds: followedUserIds ?? this.followedUserIds,
      hasMoreDiscover: hasMoreDiscover ?? this.hasMoreDiscover,
      discoverPage: discoverPage ?? this.discoverPage,
      errorMessage: errorMessage ?? this.errorMessage,
    );
  }
}

class PeersError extends PeersState {
  final String message;
  const PeersError(this.message);

  @override
  List<Object?> get props => [message];
}
