import 'package:equatable/equatable.dart';
import 'package:unity/features/introduced_peers/domain/entities/introduced_peer_entity.dart';
import 'package:unity/features/introduced_peers/domain/entities/introducer_entity.dart';
import 'package:unity/features/introduced_peers/domain/entities/top_introducer_entity.dart';

enum IntroducedPeersStatus { initial, loading, success, failure }
enum SubmissionStatus { initial, submitting, success, failure }

class IntroducedPeersState extends Equatable {
  final IntroducedPeersStatus status;
  final SubmissionStatus submissionStatus;
  final List<IntroducedPeerEntity> introducedPeers;
  final IntroducerEntity? myIntroducer;
  final List<TopIntroducerEntity> topIntroducers;
  final String searchQuery;
  final String? errorMessage;
  final String? submissionError;
  final String? submissionSuccessMessage;

  const IntroducedPeersState({
    this.status = IntroducedPeersStatus.initial,
    this.submissionStatus = SubmissionStatus.initial,
    this.introducedPeers = const [],
    this.myIntroducer,
    this.topIntroducers = const [],
    this.searchQuery = '',
    this.errorMessage,
    this.submissionError,
    this.submissionSuccessMessage,
  });

  List<IntroducedPeerEntity> get filteredIntroducedPeers {
    if (searchQuery.trim().isEmpty) {
      return introducedPeers;
    }
    final q = searchQuery.toLowerCase().trim();
    return introducedPeers.where((peer) {
      return peer.fullName.toLowerCase().contains(q) ||
          peer.companyName.toLowerCase().contains(q) ||
          peer.designation.toLowerCase().contains(q) ||
          (peer.city != null && peer.city!.toLowerCase().contains(q));
    }).toList();
  }

  IntroducedPeersState copyWith({
    IntroducedPeersStatus? status,
    SubmissionStatus? submissionStatus,
    List<IntroducedPeerEntity>? introducedPeers,
    IntroducerEntity? myIntroducer,
    bool clearIntroducer = false,
    List<TopIntroducerEntity>? topIntroducers,
    String? searchQuery,
    String? errorMessage,
    String? submissionError,
    String? submissionSuccessMessage,
    bool resetSubmissionState = false,
  }) {
    return IntroducedPeersState(
      status: status ?? this.status,
      submissionStatus: resetSubmissionState
          ? SubmissionStatus.initial
          : (submissionStatus ?? this.submissionStatus),
      introducedPeers: introducedPeers ?? this.introducedPeers,
      myIntroducer:
          clearIntroducer ? null : (myIntroducer ?? this.myIntroducer),
      topIntroducers: topIntroducers ?? this.topIntroducers,
      searchQuery: searchQuery ?? this.searchQuery,
      errorMessage: errorMessage ?? this.errorMessage,
      submissionError: resetSubmissionState
          ? null
          : (submissionError ?? this.submissionError),
      submissionSuccessMessage: resetSubmissionState
          ? null
          : (submissionSuccessMessage ?? this.submissionSuccessMessage),
    );
  }

  @override
  List<Object?> get props => [
        status,
        submissionStatus,
        introducedPeers,
        myIntroducer,
        topIntroducers,
        searchQuery,
        errorMessage,
        submissionError,
        submissionSuccessMessage,
      ];
}
