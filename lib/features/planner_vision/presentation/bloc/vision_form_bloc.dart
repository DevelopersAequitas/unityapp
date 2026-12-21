import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/utils/app_error_handler.dart';
import '../utils/vision_form_spec.dart';

enum VisionFormStatus { editing, saving, saved, failure }

class VisionFormState extends Equatable {
  final Map<String, String> values;
  final VisionFormStatus status;
  final bool showErrors;
  final String? errorMessage;

  const VisionFormState({
    this.values = const {},
    this.status = VisionFormStatus.editing,
    this.showErrors = false,
    this.errorMessage,
  });

  @override
  List<Object?> get props => [values, status, showErrors, errorMessage];
}

sealed class VisionFormEvent {
  const VisionFormEvent();
}

class VisionFieldChanged extends VisionFormEvent {
  final String key;
  final String value;

  const VisionFieldChanged(this.key, this.value);
}

class VisionFormSubmitted extends VisionFormEvent {
  const VisionFormSubmitted();
}

typedef VisionSaver = Future<void> Function(Map<String, String> values);

/// One bloc for every guided-plan form. The screen supplies the questions and
/// what saving does, so the same logic serves all of them.
class VisionFormBloc extends Bloc<VisionFormEvent, VisionFormState> {
  final VisionFormSpec spec;
  final VisionSaver save;

  VisionFormBloc({
    required this.spec,
    required this.save,
    Map<String, String> initial = const {},
  }) : super(VisionFormState(values: initial)) {
    on<VisionFieldChanged>(
      (e, emit) => emit(
        VisionFormState(
          values: {...state.values, e.key: e.value},
          showErrors: state.showErrors,
        ),
      ),
    );
    on<VisionFormSubmitted>(_onSubmitted);
  }

  bool get _valid => spec.fields
      .where((f) => f.required)
      .every((f) => (state.values[f.key] ?? '').trim().isNotEmpty);

  Future<void> _onSubmitted(
    VisionFormSubmitted event,
    Emitter<VisionFormState> emit,
  ) async {
    if (state.status == VisionFormStatus.saving) return;
    if (!_valid) {
      emit(VisionFormState(values: state.values, showErrors: true));
      return;
    }
    emit(
      VisionFormState(values: state.values, status: VisionFormStatus.saving),
    );
    try {
      await save(state.values);
      emit(
        VisionFormState(values: state.values, status: VisionFormStatus.saved),
      );
    } catch (e, st) {
      emit(
        VisionFormState(
          values: state.values,
          status: VisionFormStatus.failure,
          errorMessage: AppErrorHandler.getDisplayMessage(e, st),
        ),
      );
    }
  }
}
