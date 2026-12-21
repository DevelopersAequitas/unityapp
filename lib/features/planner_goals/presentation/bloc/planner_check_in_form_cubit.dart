import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/entities/goal_params.dart';

class PlannerCheckInFormState extends Equatable {
  final double? value;
  final DateTime date;
  final String reference;
  final String note;
  final bool showError;

  const PlannerCheckInFormState({
    required this.date,
    this.value,
    this.reference = '',
    this.note = '',
    this.showError = false,
  });

  PlannerCheckInFormState copyWith({
    double? Function()? value,
    DateTime? date,
    String? reference,
    String? note,
    bool? showError,
  }) {
    return PlannerCheckInFormState(
      value: value != null ? value() : this.value,
      date: date ?? this.date,
      reference: reference ?? this.reference,
      note: note ?? this.note,
      showError: showError ?? this.showError,
    );
  }

  @override
  List<Object?> get props => [value, date, reference, note, showError];
}

class PlannerCheckInFormCubit extends Cubit<PlannerCheckInFormState> {
  PlannerCheckInFormCubit(DateTime today)
    : super(
        PlannerCheckInFormState(
          date: DateTime(today.year, today.month, today.day),
        ),
      );

  void valueChanged(double? v) => emit(state.copyWith(value: () => v));

  void dateChanged(DateTime d) => emit(state.copyWith(date: d));

  void referenceChanged(String v) => emit(state.copyWith(reference: v));

  void noteChanged(String v) => emit(state.copyWith(note: v));

  /// Returns the params when the form is valid, otherwise shows the error.
  AddCheckInParams? submit() {
    final v = state.value;
    if (v == null) {
      emit(state.copyWith(showError: true));
      return null;
    }
    return AddCheckInParams(
      value: v,
      date: state.date,
      reference: state.reference.trim().isEmpty ? null : state.reference.trim(),
      note: state.note.trim().isEmpty ? null : state.note.trim(),
    );
  }
}
