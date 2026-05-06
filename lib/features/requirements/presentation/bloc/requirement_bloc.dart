import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/usecases/get_incompleted_requirements_usecase.dart';
import '../../domain/usecases/get_my_requirements_usecase.dart';
import '../../domain/usecases/complete_requirement_usecase.dart';
import '../../domain/usecases/fulfill_requirement_usecase.dart';
import '../../domain/usecases/create_requirement_usecase.dart';
import '../../domain/usecases/get_requirement_by_id_usecase.dart';
import 'requirement_event.dart';
import 'requirement_state.dart';

class RequirementBloc extends Bloc<RequirementEvent, RequirementState> {
  final GetIncompletedRequirementsUseCase getIncompletedRequirementsUseCase;
  final GetMyRequirementsUseCase getMyRequirementsUseCase;
  final CompleteRequirementUseCase completeRequirementUseCase;
  final FulfillRequirementUseCase fulfillRequirementUseCase;
  final CreateRequirementUseCase createRequirementUseCase;
  final GetRequirementByIdUseCase getRequirementByIdUseCase;

  RequirementBloc({
    required this.getIncompletedRequirementsUseCase,
    required this.getMyRequirementsUseCase,
    required this.completeRequirementUseCase,
    required this.fulfillRequirementUseCase,
    required this.createRequirementUseCase,
    required this.getRequirementByIdUseCase,
  }) : super(RequirementInitial()) {
    on<FetchIncompletedRequirementsEvent>(_onFetchIncompletedRequirements);
    on<FetchMyRequirementsEvent>(_onFetchMyRequirements);
    on<CompleteRequirementEvent>(_onCompleteRequirement);
    on<FulfillRequirementEvent>(_onFulfillRequirement);
    on<CreateRequirementEvent>(_onCreateRequirement);
    on<FetchRequirementByIdEvent>(_onFetchRequirementById);
  }

  Future<void> _onFetchIncompletedRequirements(
    FetchIncompletedRequirementsEvent event,
    Emitter<RequirementState> emit,
  ) async {
    emit(RequirementLoading());
    try {
      final requirements = await getIncompletedRequirementsUseCase.execute();
      emit(IncompletedRequirementsLoaded(requirements));
    } catch (e) {
      emit(RequirementError(e.toString()));
    }
  }

  Future<void> _onFetchMyRequirements(
    FetchMyRequirementsEvent event,
    Emitter<RequirementState> emit,
  ) async {
    emit(RequirementLoading());
    try {
      final requirements = await getMyRequirementsUseCase.call();
      emit(MyRequirementsLoaded(requirements));
    } catch (e) {
      emit(RequirementError(e.toString()));
    }
  }

  Future<void> _onCompleteRequirement(
    CompleteRequirementEvent event,
    Emitter<RequirementState> emit,
  ) async {
    emit(RequirementLoading());
    try {
      await completeRequirementUseCase.execute(event.id);
      emit(const RequirementSuccess('Requirement completed successfully'));
      // Re-fetch list
      add(FetchMyRequirementsEvent());
    } catch (e) {
      emit(RequirementError(e.toString()));
    }
  }

  Future<void> _onFulfillRequirement(
    FulfillRequirementEvent event,
    Emitter<RequirementState> emit,
  ) async {
    emit(RequirementLoading());
    try {
      await fulfillRequirementUseCase.execute(event.id, event.message);
      emit(const RequirementSuccess('Request sent successfully'));
    } catch (e) {
      emit(RequirementError(e.toString()));
    }
  }

  Future<void> _onCreateRequirement(
    CreateRequirementEvent event,
    Emitter<RequirementState> emit,
  ) async {
    emit(RequirementLoading());
    try {
      await createRequirementUseCase.execute(
        subject: event.subject,
        description: event.description,
        category: event.category,
        regionLabel: event.regionLabel,
        cityName: event.cityName,
        mediaId: event.mediaId,
      );
      emit(const RequirementSuccess('Requirement created successfully'));
    } catch (e) {
      emit(RequirementError(e.toString()));
    }
  }

  Future<void> _onFetchRequirementById(
    FetchRequirementByIdEvent event,
    Emitter<RequirementState> emit,
  ) async {
    emit(RequirementLoading());
    try {
      final requirement = await getRequirementByIdUseCase.execute(event.id);
      emit(RequirementDetailLoaded(requirement));
    } catch (e) {
      emit(RequirementError(e.toString()));
    }
  }
}
