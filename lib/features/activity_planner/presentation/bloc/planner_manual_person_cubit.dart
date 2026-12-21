import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/entities/planner_person_entity.dart';

class PlannerManualPersonState extends Equatable {
  final String name;
  final String phone;
  final String company;
  final bool showError;

  const PlannerManualPersonState({
    this.name = '',
    this.phone = '',
    this.company = '',
    this.showError = false,
  });

  PlannerManualPersonState copyWith({
    String? name,
    String? phone,
    String? company,
    bool? showError,
  }) => PlannerManualPersonState(
    name: name ?? this.name,
    phone: phone ?? this.phone,
    company: company ?? this.company,
    showError: showError ?? this.showError,
  );

  @override
  List<Object?> get props => [name, phone, company, showError];
}

/// Typing a person in by hand, for use when contacts access is declined.
class PlannerManualPersonCubit extends Cubit<PlannerManualPersonState> {
  PlannerManualPersonCubit() : super(const PlannerManualPersonState());

  void nameChanged(String v) => emit(state.copyWith(name: v));

  void phoneChanged(String v) => emit(state.copyWith(phone: v));

  void companyChanged(String v) => emit(state.copyWith(company: v));

  /// The person to add, or null (and an error) when no name was typed.
  PlannerPersonEntity? submit() {
    final name = state.name.trim();
    if (name.isEmpty) {
      emit(state.copyWith(showError: true));
      return null;
    }
    String? clean(String v) => v.trim().isEmpty ? null : v.trim();
    return PlannerPersonEntity(
      id: '',
      name: name,
      phone: clean(state.phone),
      company: clean(state.company),
    );
  }
}
