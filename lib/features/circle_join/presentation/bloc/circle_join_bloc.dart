import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/features/circle_join/domain/entities/circle_category.dart';
import 'package:unity/features/circle_join/domain/repositories/circle_join_repository.dart';

// Events
abstract class CircleJoinEvent {}

class FetchCategoriesEvent extends CircleJoinEvent {
  final String circleId;
  final String? defaultSectorName;
  final int? defaultSectorId;
  FetchCategoriesEvent(
    this.circleId, {
    this.defaultSectorName,
    this.defaultSectorId,
  });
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
  final int? circleCategoryId; // the real circle base category ID to send as category_id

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
    this.circleCategoryId,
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
    int? circleCategoryId,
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
      selectedIndustry: clearIndustry
          ? null
          : (selectedIndustry ?? this.selectedIndustry),
      selectedRole: clearRole ? null : (selectedRole ?? this.selectedRole),
      isSectorLocked: isSectorLocked ?? this.isSectorLocked,
      circleBaseCategory: circleBaseCategory ?? this.circleBaseCategory,
      circleCategoryId: circleCategoryId ?? this.circleCategoryId,
    );
  }
}

class CircleJoinBloc extends Bloc<CircleJoinEvent, CircleJoinState> {
  final CircleJoinRepository _repository;

  CircleJoinBloc(this._repository) : super(CircleJoinState()) {
    on<FetchCategoriesEvent>((event, emit) async {
      emit(
        state.copyWith(
          isLoading: true,
          selectedSector: null,
          clearIndustry: true,
          clearRole: true,
        ),
      );

      List<CircleCategoryEntity> categories = [];
      CircleCategoryEntity? selectedSector;

      // 1. If we have a specific category ID from the circle, fetch its details/children directly
      if (event.defaultSectorId != null) {
        final subCats = await _repository.getSubCategories(
          event.defaultSectorId!,
        );
        if (subCats.isNotEmpty) {
          // If the API returned Level 4s directly, we use them
          if (subCats.first.level == 4) {
            categories = subCats;
          } else {
            // Otherwise, we treat them as the top level for this circle
            categories = subCats;
          }

          // Try to find the sector in the returned list or use the list as children
          try {
            selectedSector = categories.firstWhere(
              (s) => s.id == event.defaultSectorId,
            );
          } catch (_) {
            // If not found in list, maybe the list IS the children of the sector
            // We create a dummy sector to hold these children
            selectedSector = CircleCategoryEntity(
              id: event.defaultSectorId!,
              name: event.defaultSectorName ?? 'Category',
              level: 1,
              children: categories,
            );
          }
        }
      }

      // 2. Fallback to global categories if needed or to find the sector object
      if (categories.isEmpty) {
        categories = await _repository.getAvailableCategories(event.circleId);

        // Try matching by ID
        if (selectedSector == null && event.defaultSectorId != null) {
          try {
            selectedSector = categories.firstWhere(
              (s) => s.id == event.defaultSectorId,
            );
          } catch (_) {}
        }

        // Try matching by Name
        if (selectedSector == null &&
            event.defaultSectorName != null &&
            event.defaultSectorName!.isNotEmpty) {
          final query = event.defaultSectorName!.toLowerCase();
          try {
            selectedSector = categories.firstWhere(
              (s) =>
                  s.name.toLowerCase().contains(query) ||
                  query.contains(s.name.toLowerCase()) ||
                  s.slug?.toLowerCase() == query ||
                  s.circleKey?.toLowerCase() == query,
            );
          } catch (_) {}
        }
      }

      emit(
        state.copyWith(
          isLoading: false,
          sectors: categories,
          selectedSector: selectedSector,
          isSectorLocked: selectedSector != null,
          circleBaseCategory: event.defaultSectorName,
          circleCategoryId: event.defaultSectorId,
          clearIndustry: true,
          clearRole: true,
        ),
      );
    });

    on<SelectSectorEvent>((event, emit) {
      emit(
        state.copyWith(
          selectedSector: event.sector,
          clearIndustry: true,
          clearRole: true,
        ),
      );
    });

    on<SelectIndustryEvent>((event, emit) {
      emit(state.copyWith(selectedIndustry: event.industry, clearRole: true));
    });

    on<SelectRoleEvent>((event, emit) {
      emit(state.copyWith(selectedRole: event.role));
    });

    on<SubmitJoinEvent>((event, emit) async {
      emit(state.copyWith(isSubmitting: true, error: null));

      // Determine the deepest selected category ID as level4_category_id
      final int? deepestCategoryId =
          state.selectedRole?.id ??
          state.selectedIndustry?.id;

      // Use the original circle base category ID as category_id.
      // Fall back to selectedSector?.id only if circleCategoryId is unavailable.
      final int? categoryId =
          state.circleCategoryId ?? state.selectedSector?.id;

      final error = await _repository.submitJoinRequest(
        circleId: event.circleId,
        reasonForJoining: event.reason,
        categoryId: categoryId,
        level4CategoryId: deepestCategoryId,
      );
      if (error == null) {
        emit(state.copyWith(isSubmitting: false, isSuccess: true));
      } else {
        emit(state.copyWith(isSubmitting: false, error: error));
      }
    });
  }
}
