import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/usecases/get_incompleted_requirements_usecase.dart';
import '../../domain/usecases/get_my_requirements_usecase.dart';
import '../../domain/usecases/complete_requirement_usecase.dart';
import '../../domain/usecases/fulfill_requirement_usecase.dart';
import '../../domain/usecases/create_requirement_usecase.dart';
import '../../domain/usecases/get_requirement_by_id_usecase.dart';
import '../../domain/usecases/get_requirement_comments_usecase.dart';
import '../../domain/usecases/add_requirement_comment_usecase.dart';
import 'requirement_event.dart';
import 'requirement_state.dart';

class RequirementBloc extends Bloc<RequirementEvent, RequirementState> {
  final GetIncompletedRequirementsUseCase getIncompletedRequirementsUseCase;
  final GetMyRequirementsUseCase getMyRequirementsUseCase;
  final CompleteRequirementUseCase completeRequirementUseCase;
  final FulfillRequirementUseCase fulfillRequirementUseCase;
  final CreateRequirementUseCase createRequirementUseCase;
  final GetRequirementByIdUseCase getRequirementByIdUseCase;
  final GetRequirementCommentsUseCase? getRequirementCommentsUseCase;
  final AddRequirementCommentUseCase? addRequirementCommentUseCase;

  RequirementBloc({
    required this.getIncompletedRequirementsUseCase,
    required this.getMyRequirementsUseCase,
    required this.completeRequirementUseCase,
    required this.fulfillRequirementUseCase,
    required this.createRequirementUseCase,
    required this.getRequirementByIdUseCase,
    this.getRequirementCommentsUseCase,
    this.addRequirementCommentUseCase,
  }) : super(RequirementInitial()) {
    on<FetchIncompletedRequirementsEvent>(_onFetchIncompletedRequirements);
    on<FetchMyRequirementsEvent>(_onFetchMyRequirements);
    on<CompleteRequirementEvent>(_onCompleteRequirement);
    on<FulfillRequirementEvent>(_onFulfillRequirement);
    on<CreateRequirementEvent>(_onCreateRequirement);
    on<FetchRequirementByIdEvent>(_onFetchRequirementById);
    on<FetchRequirementCommentsEvent>(_onFetchRequirementComments);
    on<AddRequirementCommentEvent>(_onAddRequirementComment);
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
      await completeRequirementUseCase.execute(event.id, subject: event.subject);
      emit(const RequirementSuccess('Requirement completed and posted to timeline successfully'));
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

  Future<void> _onFetchRequirementComments(
    FetchRequirementCommentsEvent event,
    Emitter<RequirementState> emit,
  ) async {
    if (getRequirementCommentsUseCase == null) return;
    try {
      final comments = await getRequirementCommentsUseCase!.execute(event.id, postId: event.postId);
      emit(RequirementCommentsLoaded(comments));
    } catch (e) {
      // Keep quiet or emit failure gracefully
    }
  }

  Future<void> _onAddRequirementComment(
    AddRequirementCommentEvent event,
    Emitter<RequirementState> emit,
  ) async {
    if (addRequirementCommentUseCase == null) return;
    try {
      final newComment = await addRequirementCommentUseCase!.execute(event.id, event.comment, postId: event.postId);
      emit(RequirementCommentAdded(newComment));
    } catch (_) {
      // Gracefully silent to prevent requirement bloc error state mutation
    }
  }
}
