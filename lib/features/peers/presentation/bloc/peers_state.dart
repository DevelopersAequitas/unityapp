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
  final List<MemberListItem> searchResults;
  final List<MemberListItem> matches;
  final List<ConnectionModel> connections;
  final List<ConnectionRequestModel> incomingRequests;
  final List<SentRequestModel> sentRequests;
  final Set<String> blockedUserIds;
  final Set<String> followedUserIds;
  final List<MemberListItem> bookmarkedPeers;
  final bool hasMoreDiscover;
  final bool isLoadingMore;
  final bool isSearching;
  final int discoverPage;
  final String? currentUserId;
  final String? errorMessage;
  final int? nearbyPeersCount;

  const PeersLoaded({
    required this.discoverMembers,
    this.searchResults = const [],
    this.matches = const [],
    required this.connections,
    required this.incomingRequests,
    required this.sentRequests,
    required this.blockedUserIds,
    this.followedUserIds = const {},
    this.bookmarkedPeers = const [],
    this.hasMoreDiscover = true,
    this.isLoadingMore = false,
    this.isSearching = false,
    this.discoverPage = 1,
    this.currentUserId,
    this.errorMessage,
    this.nearbyPeersCount,
  });

  @override
  List<Object?> get props => [
        discoverMembers,
        searchResults,
        matches,
        connections,
        incomingRequests,
        sentRequests,
        blockedUserIds,
        followedUserIds,
        bookmarkedPeers,
        hasMoreDiscover,
        isLoadingMore,
        isSearching,
        discoverPage,
        currentUserId,
        errorMessage,
        nearbyPeersCount,
      ];

  PeersLoaded copyWith({
    List<MemberListItem>? discoverMembers,
    List<MemberListItem>? searchResults,
    List<MemberListItem>? matches,
    List<ConnectionModel>? connections,
    List<ConnectionRequestModel>? incomingRequests,
    List<SentRequestModel>? sentRequests,
    Set<String>? blockedUserIds,
    Set<String>? followedUserIds,
    List<MemberListItem>? bookmarkedPeers,
    bool? hasMoreDiscover,
    bool? isLoadingMore,
    bool? isSearching,
    int? discoverPage,
    String? errorMessage,
    int? nearbyPeersCount,
  }) {
    return PeersLoaded(
      discoverMembers: discoverMembers ?? this.discoverMembers,
      searchResults: searchResults ?? this.searchResults,
      matches: matches ?? this.matches,
      connections: connections ?? this.connections,
      incomingRequests: incomingRequests ?? this.incomingRequests,
      sentRequests: sentRequests ?? this.sentRequests,
      blockedUserIds: blockedUserIds ?? this.blockedUserIds,
      followedUserIds: followedUserIds ?? this.followedUserIds,
      bookmarkedPeers: bookmarkedPeers ?? this.bookmarkedPeers,
      hasMoreDiscover: hasMoreDiscover ?? this.hasMoreDiscover,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      isSearching: isSearching ?? this.isSearching,
      discoverPage: discoverPage ?? this.discoverPage,
      currentUserId: currentUserId,
      errorMessage: errorMessage ?? this.errorMessage,
      nearbyPeersCount: nearbyPeersCount ?? this.nearbyPeersCount,
    );
  }
}

class PeersError extends PeersState {
  final String message;
  const PeersError(this.message);

  @override
  List<Object?> get props => [message];
}
