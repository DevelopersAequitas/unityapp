import 'package:flutter/rendering.dart';

abstract class AchievementRepository {
  Future<bool> shareAchievement({
    required RenderRepaintBoundary boundary,
    required String text,
  });
}
