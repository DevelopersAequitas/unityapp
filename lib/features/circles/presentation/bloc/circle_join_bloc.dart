import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/services/activity_limits_service.dart';
import '../../domain/entities/circle_category_entity.dart';
import '../../domain/usecases/get_circle_package_usecase.dart';
import '../../domain/usecases/submit_circle_join_usecase.dart';
import 'circle_join_event.dart';
import 'circle_join_state.dart';

class CircleJoinBloc extends Bloc<CircleJoinEvent, CircleJoinState> {
  final SubmitCircleJoinUseCase submitCircleJoinUseCase;
  final GetCirclePackageUseCase? getCirclePackageUseCase;

  CircleJoinBloc({
    required this.submitCircleJoinUseCase,
    this.getCirclePackageUseCase,
    CircleCategoryEntity? initialCategory,
    bool initialIsOther = false,
  }) : super(CircleJoinState(
          selectedSubcategory: initialCategory,
          isOtherSelected: initialIsOther,
        )) {
    on<CircleJoinSubcategoryUpdated>(_onSubcategoryUpdated);
    on<CircleJoinPackageRequested>(_onPackageRequested);
    on<CircleJoinSubmitted>(_onJoinSubmitted);
  }

  void _onSubcategoryUpdated(
    CircleJoinSubcategoryUpdated event,
    Emitter<CircleJoinState> emit,
  ) {
    emit(state.copyWith(
      selectedSubcategory: event.subcategory,
      isOtherSelected: event.isOther,
      clearSelected: event.isOther,
    ));
  }

  Future<void> _onPackageRequested(
    CircleJoinPackageRequested event,
    Emitter<CircleJoinState> emit,
  ) async {
    if (getCirclePackageUseCase == null || event.circleId.trim().isEmpty) return;
    emit(state.copyWith(isPackageLoading: true));
    try {
      final packageInfo = await getCirclePackageUseCase!(event.circleId.trim());
      emit(state.copyWith(
        isPackageLoading: false,
        packageInfo: packageInfo,
      ));
    } catch (_) {
      emit(state.copyWith(isPackageLoading: false));
    }
  }

  Future<void> _onJoinSubmitted(
    CircleJoinSubmitted event,
    Emitter<CircleJoinState> emit,
  ) async {
    if (!await ActivityLimitsService.instance.allowOrUpgrade('circle.join_request')) {
      return;
    }
    emit(state.copyWith(status: CircleJoinStatus.submitting));
    try {
      final cleanCircleId = event.circleId.trim();
      final isUuid = RegExp(
              r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$')
          .hasMatch(cleanCircleId);

      final parentCatId = (event.defaultSectorId != null &&
              event.defaultSectorId!.trim().isNotEmpty)
          ? event.defaultSectorId!.trim()
          : (!isUuid && cleanCircleId.isNotEmpty ? cleanCircleId : null);

      final selectedCatId = state.selectedSubcategory?.id;
      final level4Id = state.isOtherSelected ? null : selectedCatId;

      final req = await submitCircleJoinUseCase(
        circleId: isUuid ? cleanCircleId : null,
        reason: event.reason,
        categoryId: parentCatId,
        level4CategoryId: level4Id,
        isOtherCategory: state.isOtherSelected,
        customCategoryName: event.customCategoryName,
      );

      emit(state.copyWith(
        status: CircleJoinStatus.success,
        submittedRequest: req,
      ));
    } catch (e) {
      emit(state.copyWith(
        status: CircleJoinStatus.error,
        errorMessage: e.toString().replaceFirst('Exception: ', ''),
      ));
    }
  }
}
