import 'package:share_plus/share_plus.dart';
import '../../../core/constants/app_environment.dart';

Future<void> shareDiscussion({required String id, required String name}) async {
  final link =
      '${AppEnvironment.deepLinkBaseUrl}/peers-talk/room/${Uri.encodeComponent(id)}';
  await SharePlus.instance.share(
    ShareParams(
      subject: name,
      text:
          'Join my Group Discussion "$name" on Peers Global. Come say hi!\n$link',
    ),
  );
}
