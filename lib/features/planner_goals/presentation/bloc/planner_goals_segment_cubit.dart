import 'package:flutter_bloc/flutter_bloc.dart';

/// The three views under Goals in the module map.
enum PlannerGoalsSegment { targets, visionBoard, checkIns }

class PlannerGoalsSegmentCubit extends Cubit<PlannerGoalsSegment> {
  PlannerGoalsSegmentCubit() : super(PlannerGoalsSegment.targets);

  void select(PlannerGoalsSegment value) => emit(value);
}
