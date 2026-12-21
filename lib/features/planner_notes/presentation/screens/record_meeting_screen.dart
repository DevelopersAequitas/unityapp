import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:wakelock_plus/wakelock_plus.dart';
import '../../../../core/di/app_dependencies.dart';
import '../../../../core/theme/app_color.dart';
import '../../../../core/voice/voice_recorder_cubit.dart';
import '../../../../core/voice/voice_recording_service.dart';
import '../../../../core/widgets/app_snack_bar.dart';
import '../../../../core/widgets/responsive_container.dart';
import '../../../activity_planner/presentation/templates/planner_template.dart';
import '../../../activity_planner/presentation/utils/planner_formatters.dart';
import '../../../activity_planner/presentation/utils/planner_surfaces.dart';
import '../../domain/entities/meeting_draft.dart';
import '../../domain/entities/planner_note_extras.dart';
import '../bloc/meeting_draft_cubit.dart';
import '../bloc/planner_note_editor_bloc.dart';
import '../bloc/planner_note_editor_state.dart';
import '../bloc/planner_note_extras_events.dart';
import '../utils/meeting_draft_sync.dart';
import '../widgets/record_meeting_bar.dart';
import '../widgets/record_meeting_clips.dart';
import '../widgets/record_meeting_header.dart';
import '../widgets/record_meeting_notes.dart';
import '../widgets/record_meeting_resume.dart';
import '../widgets/record_meeting_shell.dart';
import '../widgets/record_meeting_save_button.dart';
import '../widgets/record_meeting_status.dart';

/// Record a meeting: a title that is already written, the people in it, a
/// voice recording, and room to write. It is saved as a meeting note, so it
/// appears under Notes. Until then everything is kept on the phone as a
/// draft, and it is still there whenever the member comes back.
class RecordMeetingScreen extends StatefulWidget {
  const RecordMeetingScreen({super.key});

  @override
  State<RecordMeetingScreen> createState() => _RecordMeetingScreenState();
}

class _RecordMeetingScreenState extends State<RecordMeetingScreen> {
  static const int _partSeconds = 1800;

  late final MeetingDraftCubit _draft;
  late final VoiceRecorderCubit _voice;

  @override
  void initState() {
    super.initState();
    final deps = context.read<AppDependencies>().planner.notes;
    final now = DateTime.now();
    _draft = MeetingDraftCubit(
      load: deps.loadMeetingDraft,
      save: deps.saveMeetingDraft,
      clear: deps.clearMeetingDraft,
      upload: context.read<AppDependencies>().planner.uploadAttachment,
      fresh: MeetingDraft(
        title:
            'Meeting - ${PlannerFormatters.fullDate(now)}, '
            '${PlannerFormatters.time(now)}',
        startedAt: now,
      ),
    )..load();
    // Recordings go in a folder that stays, not the system's temporary one.
    // A meeting has no time limit. It is recorded in parts of thirty minutes,
    // each kept on the phone as soon as it is finished, so a long meeting is
    // never one file that can be lost.
    _voice = VoiceRecorderCubit(
      RecordVoiceService(folder: deps.meetingDraft.recordingsFolder),
      maxSeconds: null,
      segmentSeconds: _partSeconds,
      onSegment: _draft.clipRecorded,
    );
  }

  @override
  void dispose() {
    WakelockPlus.disable();
    _draft.close();
    _voice.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider.value(value: _draft),
        BlocProvider.value(value: _voice),
      ],
      child: BlocBuilder<MeetingDraftCubit, MeetingDraftState>(
        buildWhen: (a, b) => a.loaded != b.loaded || a.old != b.old,
        builder: (context, d) {
          if (!d.loaded) {
            return const PlannerBackdrop(
              child: Scaffold(
                backgroundColor: AppColor.transparent,
                body: Center(child: CircularProgressIndicator()),
              ),
            );
          }
          // An unsaved meeting from before: the member decides.
          final old = d.old;
          if (old != null) {
            return RecordMeetingShell(
              record: RecordMeetingResume(
                old: old,
                onContinue: _draft.resume,
                onStartNew: _draft.startNew,
              ),
            );
          }
          return _Editor(draft: d);
        },
      ),
    );
  }
}

class _Editor extends StatelessWidget {
  final MeetingDraftState draft;

  const _Editor({required this.draft});

  @override
  Widget build(BuildContext context) {
    final planner = context.read<AppDependencies>().planner;
    final deps = planner.notes;
    final cubit = context.read<MeetingDraftCubit>();
    final saved = draft.draft;
    return BlocProvider(
      create: (_) {
        final bloc = PlannerNoteEditorBloc(
          createNote: deps.createNote,
          updateNote: deps.updateNote,
          deleteNote: deps.deleteNote,
          createTaskFromItem: deps.createTaskFromItem,
          summarizeNote: deps.summarizeNote,
          uploadAttachment: planner.uploadAttachment,
          template: PlannerTemplate(
            kind: PlannerTemplateKind.note,
            title: saved.title,
            hint: '',
            icon: Icons.mic_none_outlined,
            isMeeting: true,
          ),
        );
        if (draft.restored) {
          bloc.add(
            PlannerNoteDraftRestored(
              title: saved.title,
              body: saved.body,
              clips: [
                for (final c in saved.clips)
                  if (c.url != null)
                    PlannerVoiceClip(url: c.url!, seconds: c.seconds),
              ],
            ),
          );
        }
        return bloc;
      },
      child: MultiBlocListener(
        listeners: [
          BlocListener<PlannerNoteEditorBloc, PlannerNoteEditorState>(
            listenWhen: (a, b) => a.status != b.status,
            listener: (context, s) async {
              if (s.status == PlannerNoteEditorStatus.saved) {
                await cubit.clear();
                if (!context.mounted) return;
                AppSnackBar.showSuccess(context, 'Meeting saved to your notes');
                Navigator.pop(context, true);
              } else if (s.status == PlannerNoteEditorStatus.failure) {
                AppSnackBar.showError(
                  context,
                  '${s.errorMessage ?? 'Try again'}. Your draft is safe.',
                );
              }
            },
          ),
          // What is typed is written to the phone as it is typed.
          BlocListener<PlannerNoteEditorBloc, PlannerNoteEditorState>(
            listenWhen: (a, b) => a.title != b.title || a.body != b.body,
            listener: (context, s) =>
                cubit.textChanged(title: s.title, body: s.body),
          ),
          // A recording that reached the server is added to the note.
          BlocListener<MeetingDraftCubit, MeetingDraftState>(
            listenWhen: (a, b) => a.draft.clips != b.draft.clips,
            listener: (context, d) => MeetingDraftSync.apply(
              context.read<PlannerNoteEditorBloc>(),
              d,
            ),
          ),
          // One that did not stays on the phone, and goes up on Save.
          BlocListener<MeetingDraftCubit, MeetingDraftState>(
            listenWhen: (a, b) => b.uploadFailures > a.uploadFailures,
            listener: (context, _) => AppSnackBar.showInfo(
              context,
              'Recording kept on your phone. It uploads when you save.',
            ),
          ),
          // The screen stays awake while recording, so the recording is not
          // interrupted by the phone going to sleep.
          BlocListener<VoiceRecorderCubit, VoiceRecorderState>(
            listenWhen: (a, b) => a.isActive != b.isActive,
            listener: (context, s) => WakelockPlus.toggle(enable: s.isActive),
          ),
        ],
        child: RecordMeetingShell(
          actions: const [RecordMeetingSaveButton()],
          bottomBar: RecordMeetingBar(onRecorded: cubit.clipRecorded),
          record: ResponsiveContainer(
            maxWidth: 640,
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                RecordMeetingHeader(
                  title: saved.title,
                  startedAt: saved.startedAt,
                ),
                const RecordMeetingStatus(),
                const RecordMeetingClips(),
                const RecordMeetingNotes(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
