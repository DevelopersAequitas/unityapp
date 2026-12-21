import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/utils/app_error_handler.dart';
import '../../domain/entities/planner_link_option.dart';

enum PlannerLinkPickerStatus { loading, success, failure }

class PlannerLinkPickerState extends Equatable {
  final PlannerLinkPickerStatus status;
  final List<PlannerLinkOption> options;
  final String? errorMessage;

  const PlannerLinkPickerState({
    this.status = PlannerLinkPickerStatus.loading,
    this.options = const [],
    this.errorMessage,
  });

  @override
  List<Object?> get props => [status, options, errorMessage];
}

typedef PlannerLinkLoader = Future<List<PlannerLinkOption>> Function();

class PlannerLinkPickerCubit extends Cubit<PlannerLinkPickerState> {
  final PlannerLinkLoader loader;

  PlannerLinkPickerCubit(this.loader) : super(const PlannerLinkPickerState()) {
    load();
  }

  Future<void> load() async {
    emit(const PlannerLinkPickerState());
    try {
      emit(
        PlannerLinkPickerState(
          status: PlannerLinkPickerStatus.success,
          options: await loader(),
        ),
      );
    } catch (e, st) {
      emit(
        PlannerLinkPickerState(
          status: PlannerLinkPickerStatus.failure,
          errorMessage: AppErrorHandler.getDisplayMessage(e, st),
        ),
      );
    }
  }
}
