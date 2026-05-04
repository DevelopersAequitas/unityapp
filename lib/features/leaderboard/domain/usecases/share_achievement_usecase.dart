import 'package:flutter/rendering.dart';
import 'package:unity/features/leaderboard/domain/repositories/achievement_repository.dart';

class ShareAchievementUseCase {
  final AchievementRepository repository;

  ShareAchievementUseCase(this.repository);

  Future<bool> execute({
    required RenderRepaintBoundary boundary,
    required String text,
  }) {
    return repository.shareAchievement(boundary: boundary, text: text);
  }
}
