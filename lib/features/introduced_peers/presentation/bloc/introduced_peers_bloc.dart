import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/features/introduced_peers/domain/usecases/get_introduced_peers_usecase.dart';
import 'package:unity/features/introduced_peers/domain/usecases/get_my_introducer_usecase.dart';
import 'package:unity/features/introduced_peers/domain/usecases/get_top_introducers_usecase.dart';
import 'package:unity/features/introduced_peers/domain/usecases/introduce_peer_usecase.dart';
import 'package:unity/features/introduced_peers/presentation/bloc/introduced_peers_event.dart';
import 'package:unity/features/introduced_peers/presentation/bloc/introduced_peers_state.dart';

class IntroducedPeersBloc
    extends Bloc<IntroducedPeersEvent, IntroducedPeersState> {
  final GetIntroducedPeersUseCase getIntroducedPeersUseCase;
  final GetMyIntroducerUseCase getMyIntroducerUseCase;
  final GetTopIntroducersUseCase getTopIntroducersUseCase;
  final IntroducePeerUseCase introducePeerUseCase;

  IntroducedPeersBloc({
    required this.getIntroducedPeersUseCase,
    required this.getMyIntroducerUseCase,
    required this.getTopIntroducersUseCase,
    required this.introducePeerUseCase,
  }) : super(const IntroducedPeersState()) {
    on<FetchIntroducedPeersData>(_onFetchIntroducedPeersData);
    on<SubmitIntroducePeerEvent>(_onSubmitIntroducePeer);
    on<SearchIntroducedPeersEvent>(_onSearchIntroducedPeers);
    on<ResetSubmissionStateEvent>(_onResetSubmissionState);
  }

  void _onResetSubmissionState(
    ResetSubmissionStateEvent event,
    Emitter<IntroducedPeersState> emit,
  ) {
    emit(state.copyWith(resetSubmissionState: true));
  }

  Future<void> _onFetchIntroducedPeersData(
    FetchIntroducedPeersData event,
    Emitter<IntroducedPeersState> emit,
  ) async {
    emit(
      state.copyWith(
        status: IntroducedPeersStatus.loading,
        resetSubmissionState: true,
      ),
    );

    try {
      final peersResults = await Future.wait([
        getIntroducedPeersUseCase(),
        getTopIntroducersUseCase(),
      ]);

      final introducedPeers = peersResults[0] as List;
      final topIntroducers = peersResults[1] as List;

      // Introducer might return null or error if none set
      dynamic introducer;
      try {
        introducer = await getMyIntroducerUseCase();
      } catch (_) {
        introducer = null;
      }

      emit(
        state.copyWith(
          status: IntroducedPeersStatus.success,
          introducedPeers: introducedPeers.cast(),
          myIntroducer: introducer,
          clearIntroducer: introducer == null,
          topIntroducers: topIntroducers.cast(),
        ),
      );
    } catch (e) {
      emit(
        state.copyWith(
          status: IntroducedPeersStatus.failure,
          errorMessage: e.toString().replaceAll('Exception: ', ''),
        ),
      );
    }
  }

  Future<void> _onSubmitIntroducePeer(
    SubmitIntroducePeerEvent event,
    Emitter<IntroducedPeersState> emit,
  ) async {
    emit(state.copyWith(submissionStatus: SubmissionStatus.submitting));

    try {
      final newPeer = await introducePeerUseCase(event.peerId);
      final updatedList = List.of(state.introducedPeers)..insert(0, newPeer);

      emit(
        state.copyWith(
          submissionStatus: SubmissionStatus.success,
          introducedPeers: updatedList,
          submissionSuccessMessage:
              'Peer introduced successfully! Request sent for Admin verification.',
        ),
      );
    } catch (e) {
      emit(
        state.copyWith(
          submissionStatus: SubmissionStatus.failure,
          submissionError: e.toString().replaceAll('Exception: ', ''),
        ),
      );
    }
  }

  void _onSearchIntroducedPeers(
    SearchIntroducedPeersEvent event,
    Emitter<IntroducedPeersState> emit,
  ) {
    emit(state.copyWith(searchQuery: event.query));
  }
}
