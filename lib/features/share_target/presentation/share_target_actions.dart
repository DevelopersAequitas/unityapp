import 'package:flutter/material.dart';
import '../../../core/router/app_router.dart';
import '../../../core/services/activity_limits_service.dart';
import '../../../core/utils/paywall_gate_helper.dart';
import '../../../core/widgets/common_peer_selector_sheet.dart';
import '../../../core/widgets/offline_prompt_dialog.dart';
import '../domain/entities/shared_item_entity.dart';
import 'widgets/share_choice_sheet.dart';

/// Asks where the shared item should go and takes it there.
class ShareTargetActions {
  const ShareTargetActions._();

  static Future<void> open(BuildContext context, SharedItemEntity item) async {
    final choice = await ShareChoiceSheet.show(context, item);
    if (!context.mounted) return;
    switch (choice) {
      case ShareChoice.post:
        if (!OfflineGuard.check(context, actionName: 'create posts')) return;
        await Navigator.pushNamed(
          context,
          AppRoutes.createPost,
          arguments: item,
        );
      case ShareChoice.chat:
        await _sendInChat(context, item);
      case null:
        break;
    }
  }

  static Future<void> _sendInChat(
    BuildContext context,
    SharedItemEntity item,
  ) async {
    // The same rules as starting a chat inside the app.
    if (!OfflineGuard.check(context, actionName: 'send messages') ||
        !PaywallGateHelper.checkPro(
          context,
          message: 'Upgrade to Pro to start direct messages.',
        )) {
      return;
    }
    final peer = await CommonPeerSelectorSheet.show(
      context,
      title: 'Send to',
      requirePro: !ActivityLimitsService.instance.canChooseFreePeers('chat'),
    );
    if (peer == null || !context.mounted) return;
    // Words wait in the message box. A file goes at once, so ask first.
    if (item.path != null && !await _isSure(context, peer.displayName)) return;
    if (!context.mounted) return;
    await Navigator.pushNamed(
      context,
      AppRoutes.directChat,
      arguments: {
        'peer_id': peer.id,
        'peer_name': peer.displayName,
        'peer_avatar': peer.profilePhotoUrl,
        'initial_message': item.text,
        if (item.path != null) ...{
          'attachment_path': item.path,
          'attachment_type': item.kind.name,
        },
      },
    );
  }

  static Future<bool> _isSure(BuildContext context, String name) async =>
      await showDialog<bool>(
        context: context,
        builder: (dialog) => AlertDialog(
          title: Text('Send to $name?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialog, false),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(dialog, true),
              child: const Text('Send'),
            ),
          ],
        ),
      ) ??
      false;
}
