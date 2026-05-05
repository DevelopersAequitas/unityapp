import 'package:flutter/rendering.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/features/leaderboard/domain/usecases/share_achievement_usecase.dart';

// Events
abstract class AchievementEvent {}

class ShareAchievementEvent extends AchievementEvent {
  final RenderRepaintBoundary boundary;
  final String text;

  ShareAchievementEvent({required this.boundary, required this.text});
}

// States
abstract class AchievementState {}

class AchievementInitial extends AchievementState {}

class AchievementSharing extends AchievementState {}

class AchievementShareSuccess extends AchievementState {}

class AchievementShareError extends AchievementState {
  final String message;
  AchievementShareError(this.message);
}

// Bloc
class AchievementBloc extends Bloc<AchievementEvent, AchievementState> {
  final ShareAchievementUseCase shareUseCase;

  AchievementBloc({required this.shareUseCase}) : super(AchievementInitial()) {
    on<ShareAchievementEvent>((event, emit) async {
      emit(AchievementSharing());
      final success = await shareUseCase.execute(
        boundary: event.boundary,
        text: event.text,
      );
      if (success) {
        emit(AchievementShareSuccess());
      } else {
        emit(AchievementShareError('Failed to share achievement.'));
      }
    });
  }
}
