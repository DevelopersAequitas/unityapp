import '../../../../core/cache/app_cache_keys.dart';
import '../../../../core/cache/hive_cache_store.dart';

/// The member's private notes on saved cards, kept on the phone. A note is
/// written here first, so it is never lost when the server cannot be reached.
/// The session box is cleared when the member logs out.
class ScanCardLocalNotes {
  static const String _prefix = 'scan_card_note_';
  static const String _box = AppCacheBoxes.sessionBox;

  final HiveCacheStore _store;

  ScanCardLocalNotes({HiveCacheStore? store})
    : _store = store ?? HiveCacheStore();

  /// The note saved on the phone, or null when there is none.
  Future<String?> get(String cardId) async {
    try {
      return await _store.get<String>(_box, '$_prefix$cardId');
    } catch (_) {
      return null;
    }
  }

  Future<void> set(String cardId, String note) =>
      _store.set(_box, '$_prefix$cardId', note);

  Future<void> remove(String cardId) async {
    try {
      await _store.delete(_box, '$_prefix$cardId');
    } catch (_) {}
  }
}
