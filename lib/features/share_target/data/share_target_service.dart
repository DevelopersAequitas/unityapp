import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import '../domain/entities/shared_item_entity.dart';

class ShareTargetException implements Exception {
  const ShareTargetException(this.message);
  final String message;
}

/// Hears from Android when something is shared with Peers.
class ShareTargetService {
  ShareTargetService({MethodChannel? channel})
    : _channel =
          channel ?? const MethodChannel('com.peers.peersunity/share_target');
  final MethodChannel _channel;

  /// The one listening now. A new Home starts before the old one is gone.
  static ShareTargetService? _active;

  void listen(VoidCallback onShared) {
    if (!Platform.isAndroid) return;
    _active = this;
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'shared') onShared();
    });
  }

  void dispose() {
    if (_active != this) return;
    _active = null;
    _channel.setMethodCallHandler(null);
  }

  /// The shared item, once. Null when there is none.
  Future<SharedItemEntity?> take() async {
    if (!Platform.isAndroid) return null;
    final item = await _channel.invokeMapMethod<String, String?>('take');
    return item == null ? null : parse(item);
  }

  @visibleForTesting
  static SharedItemEntity parse(Map<String, String?> item) {
    if (item['error'] case final error?) {
      throw ShareTargetException(
        error == 'too_large'
            ? 'That file is over 100 MB. Share a smaller one.'
            : 'We couldn’t open that file. Try sharing it again.',
      );
    }
    final mime = item['mime'] ?? '';
    return SharedItemEntity(
      text: item['text'] ?? '',
      path: item['path'],
      kind: item['path'] == null
          ? SharedItemKind.text
          : mime.startsWith('image/')
          ? SharedItemKind.image
          : mime.startsWith('video/')
          ? SharedItemKind.video
          : SharedItemKind.file,
    );
  }
}
