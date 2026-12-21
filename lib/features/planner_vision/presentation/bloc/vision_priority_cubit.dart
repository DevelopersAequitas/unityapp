import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/utils/app_error_handler.dart';
import '../../domain/entities/vision_entities.dart';
import '../../domain/usecases/create_next_action_task_usecase.dart';
import '../../domain/usecases/save_priority_section_usecase.dart';

class VisionPriorityState extends Equatable {
  final VisionPriorityEntity priority;
  final bool isBusy;

  /// One-shot messages. Every emission resets them.
  final String? actionError;
  final String? infoMessage;

  const VisionPriorityState({
    required this.priority,
    this.isBusy = false,
    this.actionError,
    this.infoMessage,
  });

  @override
  List<Object?> get props => [priority, isBusy, actionError, infoMessage];
}

/// Holds one priority while its planning sections are filled in.
class VisionPriorityCubit extends Cubit<VisionPriorityState> {
  final SavePrioritySectionUseCase saveSection;
  final CreateNextActionTaskUseCase createTask;

  VisionPriorityCubit({
    required VisionPriorityEntity priority,
    required this.saveSection,
    required this.createTask,
  }) : super(VisionPriorityState(priority: priority));

  /// Saves one section and keeps the result as the new truth.
  Future<void> save(String section, Map<String, String> fields) async {
    final updated = await saveSection(state.priority.id, section, fields);
    emit(VisionPriorityState(priority: updated));
  }

  Future<void> linkTask({required bool addToToday}) async {
    if (state.isBusy) return;
    emit(VisionPriorityState(priority: state.priority, isBusy: true));
    try {
      final updated = await createTask(
        state.priority.id,
        addToToday: addToToday,
      );
      emit(
        VisionPriorityState(
          priority: updated,
          infoMessage: addToToday ? 'Added to Today' : 'Task created',
        ),
      );
    } catch (e, st) {
      emit(
        VisionPriorityState(
          priority: state.priority,
          actionError: AppErrorHandler.getDisplayMessage(e, st),
        ),
      );
    }
  }

  /// Called after the goal editor saved a goal for this priority.
  void goalCreated() => emit(
    VisionPriorityState(
      priority: state.priority,
      infoMessage: 'Goal created and linked',
    ),
  );
}
