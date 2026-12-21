import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/entities/planner_template.dart';
import '../../domain/usecases/get_planner_templates_usecase.dart';

class PlannerTemplatesState extends Equatable {
  final List<PlannerTemplate> all;

  const PlannerTemplatesState({this.all = const []});

  /// The suggestions for one kind, in the order the admin set. Empty when
  /// none came from the server, and nothing is shown then.
  List<PlannerTemplate> of(PlannerTemplateKind kind) => [
    for (final t in all)
      if (t.kind == kind) t,
  ];

  @override
  List<Object?> get props => [all];
}

/// The suggestions set up in the admin panel. If they cannot be loaded there
/// are none: no built-in list stands in for them.
class PlannerTemplatesCubit extends Cubit<PlannerTemplatesState> {
  final GetPlannerTemplatesUseCase _getTemplates;

  PlannerTemplatesCubit({required GetPlannerTemplatesUseCase getTemplates})
    : _getTemplates = getTemplates,
      super(const PlannerTemplatesState());

  Future<void>? _loading;

  Future<void> load() =>
      _loading ??= _load().whenComplete(() => _loading = null);

  Future<void> _load() async {
    try {
      final all = await _getTemplates();
      if (!isClosed) emit(PlannerTemplatesState(all: all));
    } catch (_) {
      if (!isClosed) emit(const PlannerTemplatesState());
    }
  }
}
