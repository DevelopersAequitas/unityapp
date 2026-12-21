import 'package:flutter_test/flutter_test.dart';
import 'package:unity_app/features/activity_planner/domain/entities/planner_task_entity.dart';
import 'package:unity_app/features/activity_planner/domain/entities/save_planner_task_params.dart';
import 'package:unity_app/features/activity_planner/domain/repositories/planner_repository.dart';
import 'package:unity_app/features/activity_planner/domain/usecases/create_planner_task_usecase.dart';
import 'package:unity_app/features/activity_planner/presentation/bloc/planner_capture_cubit.dart';
import 'package:unity_app/features/activity_planner/presentation/capture/planner_capture_models.dart';
import 'package:unity_app/features/planner_notes/domain/entities/planner_note_entity.dart';
import 'package:unity_app/features/planner_notes/domain/entities/save_planner_note_params.dart';
import 'package:unity_app/features/planner_notes/domain/repositories/planner_notes_repository.dart';
import 'package:unity_app/features/planner_notes/domain/usecases/create_planner_note_usecase.dart';

class _NoTasks implements PlannerRepository {
  @override
  dynamic noSuchMethod(Invocation i) => throw UnimplementedError();
}

class _NoNotes implements PlannerNotesRepository {
  @override
  dynamic noSuchMethod(Invocation i) => throw UnimplementedError();
}

class _Tasks extends CreatePlannerTaskUseCase {
  final List<SavePlannerTaskParams> saved = [];
  bool fails = false;
  _Tasks() : super(_NoTasks());

  @override
  Future<PlannerTaskEntity> call(SavePlannerTaskParams params) async {
    if (fails) throw Exception('offline');
    saved.add(params);
    return PlannerTaskEntity(id: '1', title: params.title);
  }
}

class _Notes extends CreatePlannerNoteUseCase {
  final List<SavePlannerNoteParams> saved = [];
  _Notes() : super(_NoNotes());

  @override
  Future<PlannerNoteEntity> call(SavePlannerNoteParams params) async {
    saved.add(params);
    return PlannerNoteEntity(id: '1', title: params.title);
  }
}

void main() {
  late _Tasks tasks;
  late _Notes notes;

  PlannerCaptureCubit make({PlannerCaptureType? start}) {
    tasks = _Tasks();
    notes = _Notes();
    return PlannerCaptureCubit(
      createTask: tasks,
      createNote: notes,
      start: start,
    );
  }

  test('a dated line becomes an all-day task', () async {
    final c = make()..textChanged('Send proposal tomorrow');
    expect(c.state.type, PlannerCaptureType.task);
    expect(c.state.canSave, isTrue);
    await c.submit();
    expect(tasks.saved.single.title, 'Send proposal');
    expect(tasks.saved.single.isAllDay, isTrue);
    expect(tasks.saved.single.dueAt, isNotNull);
    expect(c.state.outcome!.saved, isTrue);
  });

  test('removing the date saves a task with none', () async {
    final c = make()..textChanged('Send proposal tomorrow');
    c.whenChosen(null, hasTime: false);
    await c.submit();
    expect(tasks.saved.single.dueAt, isNull);
    expect(tasks.saved.single.isAllDay, isFalse);
  });

  test('a plain thought is kept as a note without any setup', () async {
    final c = make()..textChanged('Pricing thoughts for the retreat');
    expect(c.state.isGuess, isTrue);
    await c.submit();
    expect(notes.saved.single.title, 'Pricing thoughts for the retreat');
    expect(notes.saved.single.body, isEmpty);
    expect(tasks.saved, isEmpty);
  });

  test('a long note keeps all its text as the body', () async {
    final text = 'Idea: ${'AI assistant for busy owners ' * 4}';
    final c = make()..textChanged(text);
    await c.submit();
    expect(notes.saved.single.title.length, lessThanOrEqualTo(60));
    expect(notes.saved.single.body, isNotEmpty);
  });

  test('a reminder needs a date and a time', () {
    final c = make()..textChanged('Remind me to call Ravi');
    expect(c.state.type, PlannerCaptureType.reminder);
    expect(c.state.needsTime, isTrue);
    expect(c.state.canSave, isFalse);
    c.whenChosen(DateTime(2030, 1, 1, 9), hasTime: true);
    expect(c.state.canSave, isTrue);
  });

  test('a reminder is saved with an alert at the due time', () async {
    final c = make()..textChanged('Remind me to call Ravi tomorrow at 5pm');
    await c.submit();
    expect(tasks.saved.single.reminderOffsets, [0]);
    expect(tasks.saved.single.isAllDay, isFalse);
  });

  test('goals and milestones hand over instead of saving', () async {
    final c = make()..textChanged('Goal: reach 50 customers');
    await c.submit();
    expect(c.state.outcome!.saved, isFalse);
    expect(c.state.outcome!.type, PlannerCaptureType.goal);
    expect(c.state.outcome!.title, 'reach 50 customers');
    expect(tasks.saved, isEmpty);
    expect(notes.saved, isEmpty);
  });

  test('the open tab decides only when the text gives no clue', () {
    final c = make(start: PlannerCaptureType.goal)..textChanged('Grow sales');
    expect(c.state.type, PlannerCaptureType.goal);
    expect(c.state.isGuess, isFalse);
    c.textChanged('Call Ravi tomorrow');
    expect(c.state.type, PlannerCaptureType.task);
  });

  test('a manual type beats the detected one', () {
    final c = make()..textChanged('Call Ravi tomorrow');
    c.typeChosen(PlannerCaptureType.note);
    expect(c.state.type, PlannerCaptureType.note);
    c.textChanged('Call Ravi tomorrow at 5pm');
    expect(c.state.type, PlannerCaptureType.note);
  });

  test('a failed save stays open with the error', () async {
    final c = make()..textChanged('Call Ravi tomorrow');
    tasks.fails = true;
    await c.submit();
    expect(c.state.status, PlannerCaptureStatus.failed);
    expect(c.state.error, isNotNull);
    expect(c.state.canSave, isTrue);
  });

  test('empty text cannot be saved', () async {
    final c = make();
    expect(c.state.canSave, isFalse);
    await c.submit();
    expect(tasks.saved, isEmpty);
  });
}
