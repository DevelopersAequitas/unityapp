import 'package:equatable/equatable.dart';

abstract class IntroducedPeersEvent extends Equatable {
  const IntroducedPeersEvent();

  @override
  List<Object?> get props => [];
}

class FetchIntroducedPeersData extends IntroducedPeersEvent {
  final bool forceRefresh;

  const FetchIntroducedPeersData({this.forceRefresh = false});

  @override
  List<Object?> get props => [forceRefresh];
}

class SubmitIntroducePeerEvent extends IntroducedPeersEvent {
  final String peerId;

  const SubmitIntroducePeerEvent({required this.peerId});

  @override
  List<Object?> get props => [peerId];
}

class SearchIntroducedPeersEvent extends IntroducedPeersEvent {
  final String query;

  const SearchIntroducedPeersEvent({required this.query});

  @override
  List<Object?> get props => [query];
}

class ResetSubmissionStateEvent extends IntroducedPeersEvent {
  const ResetSubmissionStateEvent();

  @override
  List<Object?> get props => [];
}
