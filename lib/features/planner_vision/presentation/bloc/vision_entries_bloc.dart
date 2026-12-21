import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/utils/app_error_handler.dart';
import '../../domain/entities/vision_entities.dart';
import '../../domain/usecases/delete_vision_entry_usecase.dart';
import '../../domain/usecases/get_vision_entries_usecase.dart';

enum VisionEntriesStatus { loading, success, failure }

class VisionEntriesState extends Equatable {
  final VisionEntriesStatus status;
  final List<VisionEntryEntity> entries;
  final String? errorMessage;

  /// One-shot. Every emission resets it.
  final String? actionError;

  const VisionEntriesState({
    this.status = VisionEntriesStatus.loading,
    this.entries = const [],
    this.errorMessage,
    this.actionError,
  });

  @override
  List<Object?> get props => [status, entries, errorMessage, actionError];
}

sealed class VisionEntriesEvent {
  const VisionEntriesEvent();
}

class VisionEntriesRequested extends VisionEntriesEvent {
  const VisionEntriesRequested();
}

class VisionEntryDeleted extends VisionEntriesEvent {
  final String id;

  const VisionEntryDeleted(this.id);
}

/// The member's own timeline or lessons, newest first as the server sorts them.
class VisionEntriesBloc extends Bloc<VisionEntriesEvent, VisionEntriesState> {
  final VisionEntryKind kind;
  final GetVisionEntriesUseCase getEntries;
  final DeleteVisionEntryUseCase deleteEntry;

  VisionEntriesBloc({
    required this.kind,
    required this.getEntries,
    required this.deleteEntry,
  }) : super(const VisionEntriesState()) {
    on<VisionEntriesRequested>(_onRequested);
    on<VisionEntryDeleted>(_onDeleted);
  }

  Future<void> _onRequested(
    VisionEntriesRequested event,
    Emitter<VisionEntriesState> emit,
  ) async {
    if (state.entries.isEmpty) emit(const VisionEntriesState());
    try {
      emit(
        VisionEntriesState(
          status: VisionEntriesStatus.success,
          entries: await getEntries(kind),
        ),
      );
    } catch (e, st) {
      emit(
        VisionEntriesState(
          status: state.entries.isEmpty
              ? VisionEntriesStatus.failure
              : VisionEntriesStatus.success,
          entries: state.entries,
          errorMessage: AppErrorHandler.getDisplayMessage(e, st),
        ),
      );
    }
  }

  Future<void> _onDeleted(
    VisionEntryDeleted event,
    Emitter<VisionEntriesState> emit,
  ) async {
    try {
      await deleteEntry(kind, event.id);
      emit(
        VisionEntriesState(
          status: VisionEntriesStatus.success,
          entries: state.entries.where((e) => e.id != event.id).toList(),
        ),
      );
    } catch (e, st) {
      emit(
        VisionEntriesState(
          status: VisionEntriesStatus.success,
          entries: state.entries,
          actionError: AppErrorHandler.getDisplayMessage(e, st),
        ),
      );
    }
  }
}
