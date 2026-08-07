import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:unity/features/circle_join/domain/entities/circle_category.dart';
import '../../domain/usecases/get_circle_categories_usecase.dart';
import '../../domain/usecases/get_sub_categories_usecase.dart';
import '../../domain/usecases/submit_join_request_usecase.dart';
import '../../domain/entities/circle_entity.dart';

// Events
abstract class CircleJoinRequestEvent extends Equatable {
  const CircleJoinRequestEvent();
  @override
  List<Object?> get props => [];
}

class SelectCircleEvent extends CircleJoinRequestEvent {
  final CircleEntity circle;
  const SelectCircleEvent(this.circle);
  @override
  List<Object?> get props => [circle];
}

class FetchJoinCategoriesEvent extends CircleJoinRequestEvent {
  final String circleId;
  const FetchJoinCategoriesEvent(this.circleId);
  @override
  List<Object?> get props => [circleId];
}

class FetchJoinSubCategoriesEvent extends CircleJoinRequestEvent {
  final int categoryId;
  const FetchJoinSubCategoriesEvent(this.categoryId);
  @override
  List<Object?> get props => [categoryId];
}

class SelectJoinSectorEvent extends CircleJoinRequestEvent {
  final CircleCategoryEntity? sector;
  const SelectJoinSectorEvent(this.sector);
  @override
  List<Object?> get props => [sector];
}

class SelectJoinIndustryEvent extends CircleJoinRequestEvent {
  final CircleCategoryEntity? industry;
  const SelectJoinIndustryEvent(this.industry);
  @override
  List<Object?> get props => [industry];
}

class SelectJoinRoleEvent extends CircleJoinRequestEvent {
  final CircleCategoryEntity? role;
  const SelectJoinRoleEvent(this.role);
  @override
  List<Object?> get props => [role];
}

class SubmitJoinRequestEvent extends CircleJoinRequestEvent {
  final String reason;
  final bool isOtherCategory;
  final String? otherCategoryName;
  const SubmitJoinRequestEvent(
    this.reason, {
    this.isOtherCategory = false,
    this.otherCategoryName,
  });
  @override
  List<Object?> get props => [reason, isOtherCategory, otherCategoryName];
}

// State
class CircleJoinRequestState extends Equatable {
  final bool isLoading;
  final bool isSubmitting;
  final bool isSuccess;
  final String? error;
  final CircleEntity? selectedCircle;
  final List<CircleCategoryEntity> sectors;
  final CircleCategoryEntity? selectedSector;
  final CircleCategoryEntity? selectedIndustry;
  final CircleCategoryEntity? selectedRole;

  const CircleJoinRequestState({
    this.isLoading = false,
    this.isSubmitting = false,
    this.isSuccess = false,
    this.error,
    this.selectedCircle,
    this.sectors = const [],
    this.selectedSector,
    this.selectedIndustry,
    this.selectedRole,
  });

  CircleJoinRequestState copyWith({
    bool? isLoading,
    bool? isSubmitting,
    bool? isSuccess,
    String? error,
    CircleEntity? selectedCircle,
    List<CircleCategoryEntity>? sectors,
    CircleCategoryEntity? selectedSector,
    CircleCategoryEntity? selectedIndustry,
    CircleCategoryEntity? selectedRole,
    bool clearCircle = false,
    bool clearSector = false,
    bool clearIndustry = false,
    bool clearRole = false,
  }) {
    return CircleJoinRequestState(
      isLoading: isLoading ?? this.isLoading,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      isSuccess: isSuccess ?? this.isSuccess,
      error: error,
      selectedCircle: clearCircle
          ? null
          : (selectedCircle ?? this.selectedCircle),
      sectors: sectors ?? this.sectors,
      selectedSector: clearSector
          ? null
          : (selectedSector ?? this.selectedSector),
      selectedIndustry: clearIndustry
          ? null
          : (selectedIndustry ?? this.selectedIndustry),
      selectedRole: clearRole ? null : (selectedRole ?? this.selectedRole),
    );
  }

  @override
  List<Object?> get props => [
    isLoading,
    isSubmitting,
    isSuccess,
    error,
    selectedCircle,
    sectors,
    selectedSector,
    selectedIndustry,
    selectedRole,
  ];
}

// Bloc
class CircleJoinRequestBloc
    extends Bloc<CircleJoinRequestEvent, CircleJoinRequestState> {
  final GetCircleCategoriesUseCase getCategoriesUseCase;
  final GetSubCategoriesUseCase getSubCategoriesUseCase;
  final SubmitJoinRequestUseCase submitJoinRequestUseCase;

  CircleJoinRequestBloc({
    required this.getCategoriesUseCase,
    required this.getSubCategoriesUseCase,
    required this.submitJoinRequestUseCase,
  }) : super(const CircleJoinRequestState()) {
    on<SelectCircleEvent>(_onSelectCircle);
    on<FetchJoinCategoriesEvent>(_onFetchCategories);
    on<FetchJoinSubCategoriesEvent>(_onFetchSubCategories);
    on<SelectJoinSectorEvent>(_onSelectSector);
    on<SelectJoinIndustryEvent>(_onSelectIndustry);
    on<SelectJoinRoleEvent>(_onSelectRole);
    on<SubmitJoinRequestEvent>(_onSubmitJoinRequest);
  }

  void _onSelectCircle(
    SelectCircleEvent event,
    Emitter<CircleJoinRequestState> emit,
  ) {
    emit(
      state.copyWith(
        selectedCircle: event.circle,
        clearSector: true,
        clearIndustry: true,
        clearRole: true,
        sectors: [],
      ),
    );

    // Check if circle has pre-assigned categories
    if (event.circle.categories.isNotEmpty) {
      final categoryId = int.tryParse(
        event.circle.categories.first['id'].toString(),
      );
      if (categoryId != null) {
        add(FetchJoinSubCategoriesEvent(categoryId));
      } else {
        add(FetchJoinCategoriesEvent(event.circle.id));
      }
    } else {
      add(FetchJoinCategoriesEvent(event.circle.id));
    }
  }

  Future<void> _onFetchCategories(
    FetchJoinCategoriesEvent event,
    Emitter<CircleJoinRequestState> emit,
  ) async {
    emit(state.copyWith(isLoading: true, error: null, sectors: []));
    try {
      final categories = await getCategoriesUseCase(event.circleId);
      emit(state.copyWith(isLoading: false, sectors: categories));
    } catch (e) {
      emit(state.copyWith(isLoading: false, error: e.toString()));
    }
  }

  Future<void> _onFetchSubCategories(
    FetchJoinSubCategoriesEvent event,
    Emitter<CircleJoinRequestState> emit,
  ) async {
    emit(state.copyWith(isLoading: true, error: null, sectors: []));
    try {
      final categories = await getSubCategoriesUseCase(event.categoryId);
      emit(state.copyWith(isLoading: false, sectors: categories));
    } catch (e) {
      emit(state.copyWith(isLoading: false, error: e.toString()));
    }
  }

  void _onSelectSector(
    SelectJoinSectorEvent event,
    Emitter<CircleJoinRequestState> emit,
  ) {
    emit(
      state.copyWith(
        selectedSector: event.sector,
        clearIndustry: true,
        clearRole: true,
      ),
    );
  }

  void _onSelectIndustry(
    SelectJoinIndustryEvent event,
    Emitter<CircleJoinRequestState> emit,
  ) {
    emit(state.copyWith(selectedIndustry: event.industry, clearRole: true));
  }

  void _onSelectRole(
    SelectJoinRoleEvent event,
    Emitter<CircleJoinRequestState> emit,
  ) {
    emit(state.copyWith(selectedRole: event.role));
  }

  Future<void> _onSubmitJoinRequest(
    SubmitJoinRequestEvent event,
    Emitter<CircleJoinRequestState> emit,
  ) async {
    if (state.selectedCircle == null) return;

    int? level4Id;
    if (state.selectedRole?.level == 4) {
      level4Id = state.selectedRole?.id;
    } else if (state.selectedIndustry?.level == 4) {
      level4Id = state.selectedIndustry?.id;
    } else if (state.selectedSector?.level == 4) {
      level4Id = state.selectedSector?.id;
    } else {
      level4Id =
          state.selectedRole?.id ??
          state.selectedIndustry?.id ??
          state.selectedSector?.id;
    }

    try {
      final error = await submitJoinRequestUseCase(
        circleId: state.selectedCircle!.id,
        reasonForJoining: event.reason,
        level4CategoryId: event.isOtherCategory ? 'other' : level4Id,
        isOtherCategory: event.isOtherCategory,
        otherCategoryName: event.otherCategoryName,
      );

      if (error == null) {
        emit(state.copyWith(isSubmitting: false, isSuccess: true));
      } else {
        emit(state.copyWith(isSubmitting: false, error: error));
      }
    } catch (e) {
      emit(state.copyWith(isSubmitting: false, error: e.toString()));
    }
  }
}
