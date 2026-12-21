import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/utils/app_error_handler.dart';
import '../../domain/entities/vision_entities.dart';
import '../../domain/usecases/delete_vision_entry_usecase.dart';
import '../../domain/usecases/get_vision_board_usecase.dart';
import '../../domain/usecases/remove_vision_priority_usecase.dart';

enum VisionBoardStatus { loading, success, failure }

class VisionBoardState extends Equatable {
  final VisionBoardStatus status;
  final VisionBoardEntity board;
  final String? errorMessage;

  /// One-shot. Every emission resets it.
  final String? actionError;

  const VisionBoardState({
    this.status = VisionBoardStatus.loading,
    this.board = const VisionBoardEntity(),
    this.errorMessage,
    this.actionError,
  });

  @override
  List<Object?> get props => [status, board, errorMessage, actionError];
}

sealed class VisionBoardEvent {
  const VisionBoardEvent();
}

class VisionBoardRequested extends VisionBoardEvent {
  const VisionBoardRequested();
}

class VisionIdeaDeleted extends VisionBoardEvent {
  final String id;

  const VisionIdeaDeleted(this.id);
}

class VisionPriorityRemoved extends VisionBoardEvent {
  final String id;

  const VisionPriorityRemoved(this.id);
}

/// Ten-year ideas and the four annual priority slots.
class VisionBoardBloc extends Bloc<VisionBoardEvent, VisionBoardState> {
  final GetVisionBoardUseCase getBoard;
  final DeleteVisionEntryUseCase deleteEntry;
  final RemoveVisionPriorityUseCase removePriority;

  VisionBoardBloc({
    required this.getBoard,
    required this.deleteEntry,
    required this.removePriority,
  }) : super(const VisionBoardState()) {
    on<VisionBoardRequested>(_onRequested);
    on<VisionIdeaDeleted>(_onIdeaDeleted);
    on<VisionPriorityRemoved>(_onPriorityRemoved);
  }

  Future<void> _onRequested(
    VisionBoardRequested event,
    Emitter<VisionBoardState> emit,
  ) async {
    try {
      emit(
        VisionBoardState(
          status: VisionBoardStatus.success,
          board: await getBoard(),
        ),
      );
    } catch (e, st) {
      final message = AppErrorHandler.getDisplayMessage(e, st);
      final hasData = state.status == VisionBoardStatus.success;
      emit(
        VisionBoardState(
          status: hasData
              ? VisionBoardStatus.success
              : VisionBoardStatus.failure,
          board: state.board,
          errorMessage: hasData ? null : message,
          actionError: hasData ? message : null,
        ),
      );
    }
  }

  Future<void> _onIdeaDeleted(
    VisionIdeaDeleted event,
    Emitter<VisionBoardState> emit,
  ) async {
    await _act(emit, () async {
      await deleteEntry(VisionEntryKind.idea, event.id);
      return getBoard();
    });
  }

  Future<void> _onPriorityRemoved(
    VisionPriorityRemoved event,
    Emitter<VisionBoardState> emit,
  ) async {
    await _act(emit, () => removePriority(event.id));
  }

  Future<void> _act(
    Emitter<VisionBoardState> emit,
    Future<VisionBoardEntity> Function() action,
  ) async {
    try {
      emit(
        VisionBoardState(
          status: VisionBoardStatus.success,
          board: await action(),
        ),
      );
    } catch (e, st) {
      emit(
        VisionBoardState(
          status: VisionBoardStatus.success,
          board: state.board,
          actionError: AppErrorHandler.getDisplayMessage(e, st),
        ),
      );
    }
  }
}
