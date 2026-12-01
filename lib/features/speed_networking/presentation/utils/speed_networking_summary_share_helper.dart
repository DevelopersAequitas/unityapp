import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../../../../core/utils/invite_share_helper.dart';
import '../../../profile/domain/entities/profile_entity.dart';

/// Shares the Speed Collaboration celebration creative with the approved
/// Peers Global message and the current user's referral link.
/// The creative image carries the achievement; the text stays brief.
class SpeedNetworkingSummaryShareHelper {
  SpeedNetworkingSummaryShareHelper._();

  /// Brand name used in shared text. Not `AppEnvironment.appName`, which
  /// carries flavor suffixes such as "Unity Dev".
  static const String _brand = 'Peers Global';

  /// Approved share copy. `*...*` renders bold in WhatsApp.
  static String buildMessage({
    required ProfileEntity? profile,
    required int meetingsCount,
  }) {
    final code = InviteShareHelper.resolveReferralCode(profile: profile);
    final link = InviteShareHelper.getReferralUrl(code, fallbackId: profile?.id);
    return [
      'Proud to be part of $_brand!',
      '',
      'Successfully completed *$meetingsCount Peer-to-Peer Business Meetings* '
          'through Speed Networking.',
      '',
      'Every meeting is a new opportunity to connect, collaborate and grow '
          'together.',
      '',
      'Want to experience it? Join through my referral link:',
      '',
      '*$link*',
      '',
      '#PeersGlobal #SpeedNetworking #GrowTogether',
    ].join('\n');
  }

  /// Captures the widget under [cardKey] (a [RepaintBoundary]) as a PNG.
  static Future<XFile?> captureCard(GlobalKey cardKey) async {
    try {
      await WidgetsBinding.instance.endOfFrame;
      final boundary =
          cardKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
      if (boundary == null) return null;
      final ui.Image image = await boundary.toImage(pixelRatio: 3);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      if (bytes == null) return null;
      final dir = await getTemporaryDirectory();
      final file = File(
        '${dir.path}/peers_speed_collab_${DateTime.now().millisecondsSinceEpoch}.png',
      );
      await file.writeAsBytes(bytes.buffer.asUint8List(), flush: true);
      return XFile(
        file.path,
        mimeType: 'image/png',
        name: 'peers_speed_collaboration_achievement.png',
      );
    } catch (e) {
      debugPrint('[SpeedNetworkingSummaryShare] Capture failed: $e');
      return null;
    }
  }

  static Future<void> share({
    required GlobalKey cardKey,
    required ProfileEntity? profile,
    required int meetingsCount,
  }) async {
    final image = await captureCard(cardKey);
    await SharePlus.instance.share(
      ShareParams(
        text: buildMessage(profile: profile, meetingsCount: meetingsCount),
        subject: 'My Speed Collaboration on $_brand',
        files: image == null ? null : [image],
      ),
    );
  }
}
