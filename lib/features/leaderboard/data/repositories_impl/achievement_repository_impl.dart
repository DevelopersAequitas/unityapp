import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/rendering.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:unity/features/leaderboard/domain/repositories/achievement_repository.dart';

class AchievementRepositoryImpl implements AchievementRepository {
  @override
  Future<bool> shareAchievement({
    required RenderRepaintBoundary boundary,
    required String text,
  }) async {
    try {
      final image = await boundary.toImage(pixelRatio: 3.0);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      if (byteData != null) {
        final buffer = byteData.buffer.asUint8List();
        final tempDir = await getTemporaryDirectory();
        final file = await File('${tempDir.path}/achievement.png').create();
        await file.writeAsBytes(buffer);
        final result = await SharePlus.instance.share(
          ShareParams(
            text: text,
            files: [XFile(file.path)],
          ),
        );
        return result.status == ShareResultStatus.success;
      }
      return false;
    } catch (e) {
      return false;
    }
  }
}
