import 'package:flutter_test/flutter_test.dart';
import 'package:unity_app/features/planner_notes/domain/usecases/summarize_note_usecase.dart';
import 'package:unity_app/features/planner_notes/data/models/planner_ai_text.dart';
import 'package:unity_app/features/planner_notes/presentation/bloc/planner_note_ai_events.dart';
import '../activity_planner/planner_fakes.dart';
import 'package:unity_app/features/activity_planner/domain/usecases/upload_planner_attachment_usecase.dart';
import 'package:unity_app/features/planner_notes/domain/entities/planner_note_extras.dart';
import 'package:unity_app/features/planner_notes/presentation/bloc/planner_note_extras_events.dart';
import 'package:unity_app/features/activity_planner/domain/entities/planner_person_entity.dart';
import 'package:unity_app/features/activity_planner/domain/entities/planner_task_entity.dart';
import 'package:unity_app/features/planner_notes/data/models/planner_note_model.dart';
import 'package:unity_app/features/planner_notes/domain/entities/planner_action_item_entity.dart';
import 'package:unity_app/features/planner_notes/domain/entities/planner_note_entity.dart';
import 'package:unity_app/features/planner_notes/domain/entities/planner_note_page_entity.dart';
import 'package:unity_app/features/planner_notes/domain/entities/save_planner_note_params.dart';
import 'package:unity_app/features/planner_notes/domain/repositories/planner_notes_repository.dart';
import 'package:unity_app/features/planner_notes/domain/usecases/create_planner_note_usecase.dart';
import 'package:unity_app/features/planner_notes/domain/usecases/create_task_from_action_item_usecase.dart';
import 'package:unity_app/features/planner_notes/domain/usecases/delete_planner_note_usecase.dart';
import 'package:unity_app/features/planner_notes/domain/usecases/get_planner_notes_usecase.dart';
import 'package:unity_app/features/planner_notes/domain/usecases/update_planner_note_usecase.dart';
import 'package:unity_app/features/planner_notes/presentation/bloc/planner_note_action_events.dart';
import 'package:unity_app/features/planner_notes/presentation/bloc/planner_note_editor_bloc.dart';
import 'package:unity_app/features/planner_notes/presentation/bloc/planner_note_editor_event.dart';
import 'package:unity_app/features/planner_notes/presentation/bloc/planner_note_editor_state.dart';
import 'package:unity_app/features/planner_notes/presentation/bloc/planner_notes_bloc.dart';
import 'package:unity_app/features/planner_notes/presentation/bloc/planner_notes_event.dart';
import 'package:unity_app/features/planner_notes/presentation/bloc/planner_notes_state.dart';

/// Test double that records calls and can be told to fail.
class FakeNotesRepository implements PlannerNotesRepository {
  final List<SavePlannerNoteParams> created = [];
  final List<String> deleted = [];
  final List<String> taskRequests = [];
  PlannerNotePageEntity page = const PlannerNotePageEntity();
  Object? failWith;

  String? aiText = 'Hello text';

  @override
  Future<String> summarize({
    required String title,
    required String text,
  }) async {
    if (failWith != null) throw failWith!;
    return 'Short: $text';
  }

  @override
  Future<PlannerNotePageEntity> getNotes({
    required PlannerNoteFilter filter,
    String query = '',
    int page = 1,
  }) async {
    if (failWith != null) throw failWith!;
    return this.page;
  }

  @override
  Future<PlannerNoteEntity> createNote(SavePlannerNoteParams params) async {
    if (failWith != null) throw failWith!;
    created.add(params);
    return PlannerNoteEntity(id: 'n1', title: params.title);
  }

  @override
  Future<PlannerNoteEntity> updateNote(
    String id,
    SavePlannerNoteParams params,
  ) async {
    if (failWith != null) throw failWith!;
    return PlannerNoteEntity(id: id, title: params.title);
  }

  @override
  Future<void> deleteNote(String id) async {
    if (failWith != null) throw failWith!;
    deleted.add(id);
  }

  @override
  Future<PlannerTaskEntity> createTaskFromActionItem(
    String noteId,
    String itemId,
  ) async {
    if (failWith != null) throw failWith!;
    taskRequests.add('$noteId/$itemId');
    return const PlannerTaskEntity(id: 'task9', title: 'from item');
  }
}

PlannerNoteEditorBloc _editor(
  FakeNotesRepository repo, {
  PlannerNoteEntity? note,
}) => PlannerNoteEditorBloc(
  createNote: CreatePlannerNoteUseCase(repo),
  updateNote: UpdatePlannerNoteUseCase(repo),
  deleteNote: DeletePlannerNoteUseCase(repo),
  createTaskFromItem: CreateTaskFromActionItemUseCase(repo),
  uploadAttachment: UploadPlannerAttachmentUseCase(FakePlannerRepository()),
  summarizeNote: SummarizeNoteUseCase(repo),
  initialNote: note,
);

Future<void> _settle() => Future<void>.delayed(Duration.zero);

void main() {
  group('PlannerNoteModel', () {
    test('parses a note with action items and people', () {
      final note = PlannerNoteModel.fromJson({
        'id': 7,
        'title': 'Kickoff',
        'template': 'meeting',
        'body': 'Agenda',
        'is_pinned': true,
        'people': [
          {'id': 'p1', 'name': 'Asha'},
        ],
        'action_items': [
          {'id': 'a1', 'text': 'Send deck', 'is_done': false, 'task_id': 't1'},
        ],
        'updated_at': '2026-12-01T10:00:00Z',
      }).toEntity();
      expect(note.id, '7');
      expect(note.template, PlannerNoteTemplate.meeting);
      expect(note.isPinned, isTrue);
      expect(note.people.single.name, 'Asha');
      expect(note.actionItems.single.taskId, 't1');
      expect(note.openActionItems, 1);
    });
  });

  group('PlannerNoteEditorBloc', () {
    test(
      'submitting without a title shows the error and saves nothing',
      () async {
        final repo = FakeNotesRepository();
        final bloc = _editor(repo)..add(const PlannerNoteSubmitted());
        await _settle();
        expect(bloc.state.showTitleError, isTrue);
        expect(repo.created, isEmpty);
        await bloc.close();
      },
    );

    test('saves a new note with its action items', () async {
      final repo = FakeNotesRepository();
      final bloc = _editor(repo)
        ..add(const PlannerNoteTitleChanged('Weekly sync'))
        ..add(const PlannerActionItemAdded());
      await _settle();
      final itemId = bloc.state.actionItems.single.id;
      expect(itemId.startsWith('new_'), isTrue);
      bloc
        ..add(PlannerActionItemTextChanged(itemId, 'Share notes'))
        ..add(const PlannerNoteSubmitted());
      await _settle();
      await _settle();
      expect(bloc.state.status, PlannerNoteEditorStatus.saved);
      expect(repo.created.single.title, 'Weekly sync');
      expect(repo.created.single.actionItems.single.text, 'Share notes');
      await bloc.close();
    });

    test('creating a task links the action item', () async {
      final repo = FakeNotesRepository();
      const note = PlannerNoteEntity(
        id: 'n1',
        title: 'Plan',
        actionItems: [PlannerActionItemEntity(id: 'a1', text: 'Call Ravi')],
      );
      final bloc = _editor(repo, note: note)
        ..add(const PlannerActionItemTaskRequested('a1'));
      await _settle();
      await _settle();
      expect(repo.taskRequests, ['n1/a1']);
      expect(bloc.state.actionItems.single.taskId, 'task9');
      expect(bloc.state.didChange, isTrue);
      await bloc.close();
    });

    test('a failed save reports the failure', () async {
      final repo = FakeNotesRepository()..failWith = Exception('boom');
      final bloc = _editor(repo)
        ..add(const PlannerNoteTitleChanged('x'))
        ..add(const PlannerNoteSubmitted());
      await _settle();
      await _settle();
      expect(bloc.state.status, PlannerNoteEditorStatus.failure);
      expect(bloc.state.errorMessage, isNotNull);
      await bloc.close();
    });
  });

  group('PlannerNotesBloc', () {
    test('loads notes and exposes them', () async {
      final repo = FakeNotesRepository()
        ..page = const PlannerNotePageEntity(
          items: [PlannerNoteEntity(id: '1', title: 'A')],
        );
      final bloc = PlannerNotesBloc(getNotes: GetPlannerNotesUseCase(repo))
        ..add(const PlannerNotesRequested());
      await _settle();
      await _settle();
      expect(bloc.state.status, PlannerNotesStatus.success);
      expect(bloc.state.notes.single.title, 'A');
      await bloc.close();
    });

    test('a failed first load becomes a failure state', () async {
      final repo = FakeNotesRepository()..failWith = Exception('down');
      final bloc = PlannerNotesBloc(getNotes: GetPlannerNotesUseCase(repo))
        ..add(const PlannerNotesRequested());
      await _settle();
      await _settle();
      expect(bloc.state.status, PlannerNotesStatus.failure);
      await bloc.close();
    });
  });

  group('note extras', () {
    test('a recording is uploaded and added as a voice clip', () async {
      final bloc = _editor(FakeNotesRepository())
        ..add(const PlannerNoteVoiceRecorded('voice.m4a', 42));
      await _settle();
      await _settle();
      expect(bloc.state.extras.voiceClips.single.seconds, 42);
      expect(bloc.state.isUploading, isFalse);
      await bloc.close();
    });

    test(
      'the record mode and tags are kept, blank tags dropped on save',
      () async {
        final repo = FakeNotesRepository();
        final bloc = _editor(repo)
          ..add(const PlannerNoteModeChanged(PlannerNoteInputMode.record))
          ..add(const PlannerNoteTitleChanged('Call'))
          ..add(
            const PlannerNoteExtrasChanged(
              PlannerNoteExtras(tags: ['Sales', ' ']),
            ),
          )
          ..add(const PlannerNoteSubmitted());
        await _settle();
        await _settle();
        expect(bloc.state.mode, PlannerNoteInputMode.record);
        expect(repo.created.single.extras.tags, ['Sales']);
        await bloc.close();
      },
    );

    test('people typed by hand are sent separately from members', () async {
      final repo = FakeNotesRepository();
      final bloc = _editor(repo)
        ..add(const PlannerNoteTitleChanged('Met'))
        ..add(
          const PlannerNotePersonAdded(
            PlannerPersonEntity(id: 'u1', name: 'Member'),
          ),
        )
        ..add(
          const PlannerNotePersonAdded(
            PlannerPersonEntity(id: '', name: 'Rajesh', phone: '99'),
          ),
        )
        ..add(const PlannerNoteSubmitted());
      await _settle();
      await _settle();
      expect(repo.created.single.personIds, ['u1']);
      expect(repo.created.single.externalPeople.single.name, 'Rajesh');
      await bloc.close();
    });

    test('model reads tags, files, voice clips and reminder', () {
      final e = PlannerNoteModel.fromJson({
        'id': 'n1',
        'title': 'T',
        'tags': ['A'],
        'attachments': [
          {'url': 'u', 'name': 'q.pdf'},
        ],
        'voice_clips': [
          {'url': 'v', 'duration_seconds': 12},
        ],
        'remind_at': '2027-01-01T04:00:00Z',
      }).toEntity();
      expect(e.extras.tags, ['A']);
      expect(e.extras.attachments.single.name, 'q.pdf');
      expect(e.extras.voiceClips.single.seconds, 12);
      expect(e.extras.remindAt, isNotNull);
    });
  });

  group('PG Genie summary', () {
    test('a summary is shown first and only added when accepted', () async {
      final bloc = _editor(FakeNotesRepository())
        ..add(const PlannerNoteBodyChanged('Long discussion text'))
        ..add(const PlannerNoteSummarizeRequested());
      await _settle();
      await _settle();
      expect(bloc.state.summary, 'Short: Long discussion text');
      expect(bloc.state.body, 'Long discussion text');
      bloc.add(const PlannerNoteSummaryApplied());
      await _settle();
      expect(bloc.state.body, startsWith('Summary: Short:'));
      expect(bloc.state.summary, isNull);
      await bloc.close();
    });

    test('a PG Genie failure keeps the note and reports the error', () async {
      final repo = FakeNotesRepository()..failWith = Exception('down');
      final bloc = _editor(repo)
        ..add(const PlannerNoteBodyChanged('Some text'))
        ..add(const PlannerNoteSummarizeRequested());
      await _settle();
      await _settle();
      expect(bloc.state.body, 'Some text');
      expect(bloc.state.errorMessage, isNotNull);
      expect(bloc.state.aiTask, PlannerNoteAiTask.none);
      await bloc.close();
    });

    test('the reply is read from a string or nested keys', () {
      expect(PlannerAiText.read('  hi ', const ['text']), 'hi');
      expect(
        PlannerAiText.read(
          {
            'data': {'summary': 'ok'},
          },
          const ['summary'],
        ),
        'ok',
      );
      expect(
        () => PlannerAiText.read({'data': {}}, const ['text']),
        throwsFormatException,
      );
    });
  });
}
