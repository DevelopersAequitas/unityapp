import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/usecases/get_collaboration_types_usecase.dart';
import '../../domain/usecases/get_industries_tree_usecase.dart';
import '../../domain/usecases/submit_collaboration_usecase.dart';
import 'collaborations_event.dart';
import 'collaborations_state.dart';

class CollaborationsBloc extends Bloc<CollaborationsEvent, CollaborationsState> {
  final GetIndustriesTreeUseCase getIndustriesTree;
  final GetCollaborationTypesUseCase getCollaborationTypes;
  final SubmitCollaborationUseCase submitCollaboration;

  CollaborationsBloc({
    required this.getIndustriesTree,
    required this.getCollaborationTypes,
    required this.submitCollaboration,
  }) : super(CollaborationsInitial()) {
    on<LoadCollaborationsInitialData>(_onLoadInitialData);
    on<SubmitCollaborationEvent>(_onSubmitCollaboration);
  }

  Future<void> _onLoadInitialData(
    LoadCollaborationsInitialData event,
    Emitter<CollaborationsState> emit,
  ) async {
    emit(CollaborationsLoading());
    try {
      final industries = await getIndustriesTree();
      final collaborationTypes = await getCollaborationTypes();
      emit(CollaborationsDataLoaded(
        industries: industries,
        collaborationTypes: collaborationTypes,
      ));
    } catch (e) {
      emit(CollaborationsError(e.toString()));
    }
  }

  Future<void> _onSubmitCollaboration(
    SubmitCollaborationEvent event,
    Emitter<CollaborationsState> emit,
  ) async {
    final currentState = state;
    if (currentState is CollaborationsDataLoaded) {
      emit(CollaborationsSubmitting(
        industries: currentState.industries,
        collaborationTypes: currentState.collaborationTypes,
      ));
      try {
        await submitCollaboration(event.params);
        emit(CollaborationSubmitted());
      } catch (e) {
        emit(CollaborationsError(e.toString()));
        // After error, we should probably return to the loaded state so the user can try again
        emit(CollaborationsDataLoaded(
          industries: currentState.industries,
          collaborationTypes: currentState.collaborationTypes,
        ));
      }
    }
  }
}
