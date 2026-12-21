import 'dart:convert';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import '../../../../core/cache/app_cache_keys.dart';
import '../../../../core/cache/hive_cache_store.dart';
import '../../domain/entities/meeting_draft.dart';
import '../../domain/repositories/meeting_draft_repository.dart';

/// Keeps the unsaved meeting in the app's local storage, with its recordings
/// in the app's own documents folder. Neither is cleared by the system, so a
/// draft is still there after a week. Logging out clears the text; recordings
/// are deleted with it.
class MeetingDraftRepositoryImpl implements MeetingDraftRepository {
  static const String _key = 'planner_meeting_draft';

  static const String extension = 'm4a';

  /// 32 kbps is about 4,000 bytes a second, used to size a cut-short clip.
  static const int _bytesPerSecond = 4000;

  final HiveCacheStore _store;

  MeetingDraftRepositoryImpl({HiveCacheStore? store})
    : _store = store ?? HiveCacheStore();

  @override
  Future<String> recordingsFolder() async {
    final root = await getApplicationDocumentsDirectory();
    final dir = Directory('${root.path}/meeting_drafts');
    if (!dir.existsSync()) await dir.create(recursive: true);
    return dir.path;
  }

  Future<MeetingDraft?> _read() async {
    try {
      final raw = await _store.get<String>(AppCacheBoxes.sessionBox, _key);
      if (raw == null || raw.isEmpty) return null;
      return MeetingDraft.fromJson(
        Map<String, dynamic>.from(jsonDecode(raw) as Map),
      );
    } catch (_) {
      return null;
    }
  }

  /// An M4A recording that was stopped properly carries an index, "moov".
  bool _isComplete(File f) {
    try {
      final bytes = f.readAsBytesSync();
      const tag = [0x6d, 0x6f, 0x6f, 0x76];
      for (var i = 0; i < bytes.length - 4; i++) {
        if (bytes[i] == tag[0] &&
            bytes[i + 1] == tag[1] &&
            bytes[i + 2] == tag[2] &&
            bytes[i + 3] == tag[3]) {
          return true;
        }
      }
    } catch (_) {}
    return false;
  }

  @override
  Future<MeetingDraft?> load() async {
    final saved = await _read();
    final known = {...?saved?.clips.map((c) => c.path)};
    final found = <DraftClip>[];
    final dir = Directory(await recordingsFolder());
    for (final f in dir.listSync().whereType<File>()) {
      // A recording the app was closed in the middle of: not in the draft yet.
      if (!f.path.endsWith('.$extension') || known.contains(f.path)) continue;
      final bytes = f.lengthSync();
      // A recording that was never stopped has no index and cannot be played.
      if (bytes < _bytesPerSecond || !_isComplete(f)) {
        f.deleteSync();
        continue;
      }
      found.add(DraftClip(path: f.path, seconds: bytes ~/ _bytesPerSecond));
    }
    // Clips whose file is gone cannot be played or uploaded.
    final clips = [
      for (final c in [...?saved?.clips, ...found])
        if (File(c.path).existsSync()) c,
    ];
    if (saved == null && clips.isEmpty) return null;
    return (saved ?? MeetingDraft(title: '', startedAt: DateTime.now()))
        .copyWith(clips: clips);
  }

  @override
  Future<void> save(MeetingDraft draft) =>
      _store.set(AppCacheBoxes.sessionBox, _key, jsonEncode(draft.toJson()));

  @override
  Future<void> clear() async {
    try {
      await _store.delete(AppCacheBoxes.sessionBox, _key);
      final dir = Directory(await recordingsFolder());
      for (final f in dir.listSync().whereType<File>()) {
        f.deleteSync();
      }
    } catch (_) {}
  }
}
