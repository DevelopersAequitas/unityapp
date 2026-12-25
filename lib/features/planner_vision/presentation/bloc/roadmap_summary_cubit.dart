import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/utils/app_error_handler.dart';
import '../../domain/entities/roadmap_entities.dart';
import '../../domain/usecases/get_roadmap_usecase.dart';
import '../../domain/usecases/update_roadmap_usecase.dart';

class RoadmapSummaryState extends Equatable {
  const RoadmapSummaryState({this.roadmap, this.errorMessage});

  /// Null while it loads, and when it could not.
  final RoadmapEntity? roadmap;
  final String? errorMessage;

  @override
  List<Object?> get props => [roadmap, errorMessage];
}

/// How far the roadmap is, for the Goals tab.
class RoadmapSummaryCubit extends Cubit<RoadmapSummaryState> {
  RoadmapSummaryCubit({required this.getRoadmap, required this.updateRoadmap})
    : super(const RoadmapSummaryState());
  final GetRoadmapUseCase getRoadmap;
  final UpdateRoadmapUseCase updateRoadmap;

  Future<void> load() => _run(getRoadmap.call);

  Future<void> markReviewed() =>
      _run(() => updateRoadmap(const RoadmapChange(isReviewed: true)));

  Future<void> _run(Future<RoadmapEntity> Function() action) async {
    try {
      final roadmap = await action();
      if (!isClosed) emit(RoadmapSummaryState(roadmap: roadmap));
    } catch (e, st) {
      if (isClosed) return;
      emit(
        RoadmapSummaryState(
          roadmap: state.roadmap,
          errorMessage: AppErrorHandler.getDisplayMessage(e, st),
        ),
      );
    }
  }
}
