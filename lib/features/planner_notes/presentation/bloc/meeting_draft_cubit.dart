import 'dart:async';
import 'dart:io';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/voice/recorded_voice.dart';
import '../../../activity_planner/domain/usecases/upload_planner_attachment_usecase.dart';
import '../../domain/entities/meeting_draft.dart';
import '../../domain/usecases/clear_meeting_draft_usecase.dart';
import '../../domain/usecases/load_meeting_draft_usecase.dart';
import '../../domain/usecases/save_meeting_draft_usecase.dart';

class MeetingDraftState extends Equatable {
  /// False until the draft on the phone has been read.
  final bool loaded;

  /// True when the member chose to continue an earlier, unsaved meeting.
  final bool restored;
  final MeetingDraft draft;

  /// An unsaved meeting from an earlier visit, waiting for the member to
  /// choose: continue it, or start a new one. Null when there is none.
  final MeetingDraft? old;

  /// A recording is on its way to the server.
  final bool isUploading;

  /// Counts uploads that failed, so the screen can tell the member once each.
  final int uploadFailures;

  const MeetingDraftState({
    required this.draft,
    this.old,
    this.loaded = false,
    this.restored = false,
    this.isUploading = false,
    this.uploadFailures = 0,
  });

  List<DraftClip> get pending => [
    for (final c in draft.clips)
      if (!c.isUploaded) c,
  ];

  MeetingDraftState withDraft(MeetingDraft d) => MeetingDraftState(
    draft: d,
    old: old,
    loaded: loaded,
    restored: restored,
    isUploading: isUploading,
    uploadFailures: uploadFailures,
  );

  MeetingDraftState uploading({bool? isUploading, int? failures}) =>
      MeetingDraftState(
        draft: draft,
        old: old,
        loaded: loaded,
        restored: restored,
        isUploading: isUploading ?? this.isUploading,
        uploadFailures: failures ?? uploadFailures,
      );

  @override
  List<Object?> get props => [
    loaded,
    restored,
    draft,
    old,
    isUploading,
    uploadFailures,
  ];
}

/// Keeps an unsaved meeting on the phone as it is typed and recorded, so
/// nothing is lost if the app is closed, however long ago it was started.
class MeetingDraftCubit extends Cubit<MeetingDraftState> {
  static const Duration _delay = Duration(milliseconds: 600);

  final LoadMeetingDraftUseCase _load;
  final SaveMeetingDraftUseCase _save;
  final ClearMeetingDraftUseCase _clear;
  final UploadPlannerAttachmentUseCase _upload;
  Timer? _timer;
  Future<void>? _running;

  MeetingDraftCubit({
    required LoadMeetingDraftUseCase load,
    required SaveMeetingDraftUseCase save,
    required ClearMeetingDraftUseCase clear,
    required UploadPlannerAttachmentUseCase upload,
    required MeetingDraft fresh,
  }) : _load = load,
       _save = save,
       _clear = clear,
       _upload = upload,
       super(MeetingDraftState(draft: fresh));

  /// Opens a new meeting. An unsaved one from an earlier visit is not opened
  /// for the member: it waits for their choice, [resume] or [startNew].
  Future<void> load() async {
    MeetingDraft? saved;
    try {
      saved = await _load();
    } catch (_) {}
    emit(
      MeetingDraftState(
        draft: state.draft,
        old: saved != null && saved.hasContent ? saved : null,
        loaded: true,
      ),
    );
  }

  /// Continue the earlier meeting.
  void resume() {
    final old = state.old;
    if (old == null) return;
    emit(
      MeetingDraftState(
        draft: old.copyWith(
          title: old.title.trim().isEmpty ? state.draft.title : old.title,
        ),
        loaded: true,
        restored: true,
      ),
    );
  }

  /// Throw the earlier meeting away and start a new one.
  Future<void> startNew() async {
    try {
      await _clear();
    } catch (_) {}
    emit(MeetingDraftState(draft: state.draft, loaded: true));
  }

  /// Called on every keystroke; the phone is written to a moment later.
  void textChanged({required String title, required String body}) {
    final d = state.draft;
    if (d.title == title && d.body == body) return;
    emit(state.withDraft(d.copyWith(title: title, body: body)));
    _timer?.cancel();
    _timer = Timer(_delay, flush);
  }

  /// A finished recording is part of the draft at once, and goes up to the
  /// server in the background, one at a time, in the order it was made.
  Future<void> clipRecorded(RecordedVoice v) async {
    final d = state.draft;
    emit(
      state.withDraft(
        d.copyWith(
          clips: [
            ...d.clips,
            DraftClip(path: v.path, seconds: v.seconds),
          ],
        ),
      ),
    );
    await flush();
    unawaited(uploadPending());
  }

  /// Sends every recording that is still only on the phone. Returns true when
  /// nothing is left to send. A failure leaves the recording where it is.
  Future<bool> uploadPending() async {
    _running ??= _drain().whenComplete(() => _running = null);
    await _running;
    return state.pending.isEmpty;
  }

  Future<void> _drain() async {
    emit(state.uploading(isUploading: true));
    while (!isClosed) {
      final next = state.pending.firstOrNull;
      if (next == null) break;
      try {
        final file = await _upload(next.path);
        final clips = [
          for (final c in state.draft.clips)
            c.path == next.path ? c.uploaded(file.url) : c,
        ];
        emit(state.withDraft(state.draft.copyWith(clips: clips)));
        await flush();
      } catch (_) {
        emit(state.uploading(failures: state.uploadFailures + 1));
        break;
      }
    }
    if (!isClosed) emit(state.uploading(isUploading: false));
  }

  Future<void> clipRemoved(DraftClip clip) async {
    emit(
      state.withDraft(
        state.draft.copyWith(
          clips: [
            for (final c in state.draft.clips)
              if (c.path != clip.path) c,
          ],
        ),
      ),
    );
    try {
      final f = File(clip.path);
      if (f.existsSync()) await f.delete();
    } catch (_) {}
    await flush();
  }

  Future<void> flush() async {
    _timer?.cancel();
    try {
      await _save(state.draft);
    } catch (_) {}
  }

  /// The meeting was saved: nothing is left to keep.
  Future<void> clear() async {
    _timer?.cancel();
    try {
      await _clear();
    } catch (_) {}
  }

  @override
  Future<void> close() async {
    // Whatever was typed last is written before the screen goes.
    if (_timer?.isActive ?? false) await flush();
    return super.close();
  }
}
