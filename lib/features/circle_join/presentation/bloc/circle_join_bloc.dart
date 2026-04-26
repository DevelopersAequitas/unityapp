import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:unity/features/circle_join/domain/entities/circle_category.dart';
import 'package:unity/features/circle_join/domain/repositories/circle_join_repository.dart';

// Events
abstract class CircleJoinEvent {}

class FetchCategoriesEvent extends CircleJoinEvent {
  final String circleId;
  final String? defaultSectorName;
  final int? defaultSectorId;
  FetchCategoriesEvent(this.circleId, {this.defaultSectorName, this.defaultSectorId});
}

class SelectSectorEvent extends CircleJoinEvent {
  final CircleCategoryEntity? sector;
  SelectSectorEvent(this.sector);
}

class SelectIndustryEvent extends CircleJoinEvent {
  final CircleCategoryEntity? industry;
  SelectIndustryEvent(this.industry);
}

class SelectRoleEvent extends CircleJoinEvent {
  final CircleCategoryEntity? role;
  SelectRoleEvent(this.role);
}

class SubmitJoinEvent extends CircleJoinEvent {
  final String circleId;
  final String reason;
  SubmitJoinEvent({required this.circleId, required this.reason});
}

// States
class CircleJoinState {
  final bool isLoading;
  final bool isSubmitting;
  final bool isSuccess;
  final String? error;
  final List<CircleCategoryEntity> sectors;
  final CircleCategoryEntity? selectedSector;
  final CircleCategoryEntity? selectedIndustry;
  final CircleCategoryEntity? selectedRole;
  final bool isSectorLocked;
  final String? circleBaseCategory;

  CircleJoinState({
    this.isLoading = false,
    this.isSubmitting = false,
    this.isSuccess = false,
    this.error,
    this.sectors = const [],
    this.selectedSector,
    this.selectedIndustry,
    this.selectedRole,
    this.isSectorLocked = false,
    this.circleBaseCategory,
  });

  CircleJoinState copyWith({
    bool? isLoading,
    bool? isSubmitting,
    bool? isSuccess,
    String? error,
    List<CircleCategoryEntity>? sectors,
    CircleCategoryEntity? selectedSector,
    CircleCategoryEntity? selectedIndustry,
    CircleCategoryEntity? selectedRole,
    bool? isSectorLocked,
    String? circleBaseCategory,
    bool clearIndustry = false,
    bool clearRole = false,
  }) {
    return CircleJoinState(
      isLoading: isLoading ?? this.isLoading,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      isSuccess: isSuccess ?? this.isSuccess,
      error: error,
      sectors: sectors ?? this.sectors,
      selectedSector: selectedSector ?? this.selectedSector,
      selectedIndustry: clearIndustry ? null : (selectedIndustry ?? this.selectedIndustry),
      selectedRole: clearRole ? null : (selectedRole ?? this.selectedRole),
      isSectorLocked: isSectorLocked ?? this.isSectorLocked,
      circleBaseCategory: circleBaseCategory ?? this.circleBaseCategory,
    );
  }
}

class CircleJoinBloc extends Bloc<CircleJoinEvent, CircleJoinState> {
  final CircleJoinRepository _repository;

  CircleJoinBloc(this._repository) : super(CircleJoinState()) {
    on<FetchCategoriesEvent>((event, emit) async {
      emit(state.copyWith(isLoading: true));
      final categories = await _repository.getAvailableCategories(event.circleId);
      
      CircleCategoryEntity? selectedSector;
      
      // 1. Try matching by ID if provided
      if (event.defaultSectorId != null) {
        try {
          selectedSector = categories.firstWhere((s) => s.id == event.defaultSectorId);
        } catch (_) {}
      }

      // 2. Try matching by Name if no ID match found
      if (selectedSector == null && event.defaultSectorName != null && event.defaultSectorName!.isNotEmpty) {
        final query = event.defaultSectorName!.toLowerCase();
        try {
          selectedSector = categories.firstWhere(
            (s) => s.name.toLowerCase().contains(query) ||
                   query.contains(s.name.toLowerCase()) ||
                   s.slug?.toLowerCase() == query ||
                   s.circleKey?.toLowerCase() == query,
          );
        } catch (_) {
          // No match found
        }
      }

      emit(state.copyWith(
        isLoading: false, 
        sectors: categories,
        selectedSector: selectedSector,
        isSectorLocked: selectedSector != null,
        circleBaseCategory: event.defaultSectorName,
      ));
    });

    on<SelectSectorEvent>((event, emit) {
      emit(state.copyWith(
        selectedSector: event.sector,
        clearIndustry: true,
        clearRole: true,
      ));
    });

    on<SelectIndustryEvent>((event, emit) {
      emit(state.copyWith(
        selectedIndustry: event.industry,
        clearRole: true,
      ));
    });

    on<SelectRoleEvent>((event, emit) {
      emit(state.copyWith(selectedRole: event.role));
    });

    on<SubmitJoinEvent>((event, emit) async {
      emit(state.copyWith(isSubmitting: true));
      final success = await _repository.submitJoinRequest(
        circleId: event.circleId,
        reasonForJoining: event.reason,
        level4CategoryId: state.selectedRole?.id,
      );
      if (success) {
        emit(state.copyWith(isSubmitting: false, isSuccess: true));
      } else {
        emit(state.copyWith(isSubmitting: false, error: 'Failed to submit join request.'));
      }
    });
  }
}
