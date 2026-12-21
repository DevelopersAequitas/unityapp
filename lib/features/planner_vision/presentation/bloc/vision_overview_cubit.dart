import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/utils/app_error_handler.dart';
import '../../domain/entities/vision_entities.dart';
import '../../domain/usecases/get_vision_overview_usecase.dart';

enum VisionOverviewStatus { loading, success, failure }

class VisionOverviewState extends Equatable {
  final VisionOverviewStatus status;
  final VisionOverviewEntity overview;
  final String? errorMessage;

  const VisionOverviewState({
    this.status = VisionOverviewStatus.loading,
    this.overview = const VisionOverviewEntity(),
    this.errorMessage,
  });

  @override
  List<Object?> get props => [status, overview, errorMessage];
}

/// Progress through the guided plan, so it can be resumed at any step.
class VisionOverviewCubit extends Cubit<VisionOverviewState> {
  final GetVisionOverviewUseCase getOverview;

  VisionOverviewCubit(this.getOverview) : super(const VisionOverviewState());

  Future<void> load() async {
    try {
      emit(
        VisionOverviewState(
          status: VisionOverviewStatus.success,
          overview: await getOverview(),
        ),
      );
    } catch (e, st) {
      emit(
        VisionOverviewState(
          status: VisionOverviewStatus.failure,
          errorMessage: AppErrorHandler.getDisplayMessage(e, st),
        ),
      );
    }
  }
}
