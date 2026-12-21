import 'package:flutter_test/flutter_test.dart';
import 'package:unity_app/features/activity_planner/domain/entities/planner_person_entity.dart';
import 'package:unity_app/features/activity_planner/domain/entities/planner_task_entity.dart';
import 'package:unity_app/features/activity_planner/domain/usecases/create_planner_task_usecase.dart';
import 'package:unity_app/features/activity_planner/domain/usecases/delete_planner_task_usecase.dart';
import 'package:unity_app/features/activity_planner/domain/usecases/get_planner_tasks_usecase.dart';
import 'package:unity_app/features/activity_planner/domain/usecases/update_planner_task_status_usecase.dart';
import 'package:unity_app/features/activity_planner/domain/usecases/reschedule_planner_task_usecase.dart';
import 'package:unity_app/features/activity_planner/domain/usecases/snooze_planner_task_usecase.dart';
import 'package:unity_app/features/activity_planner/domain/usecases/update_planner_task_usecase.dart';
import 'package:unity_app/features/activity_planner/domain/usecases/upload_planner_attachment_usecase.dart';
import 'package:unity_app/features/activity_planner/domain/entities/planner_task_details.dart';
import 'package:unity_app/features/activity_planner/presentation/bloc/planner_task_editor_bloc.dart';
import 'package:unity_app/features/activity_planner/presentation/bloc/planner_task_editor_event.dart';
import 'package:unity_app/features/activity_planner/presentation/bloc/planner_task_editor_state.dart';
import 'package:unity_app/features/activity_planner/presentation/bloc/planner_tasks_bloc.dart';
import 'package:unity_app/features/activity_planner/presentation/bloc/planner_tasks_event.dart';
import 'package:unity_app/features/activity_planner/presentation/bloc/planner_tasks_state.dart';

import 'planner_fakes.dart';

PlannerTaskEditorBloc _editor(FakePlannerRepository repo) =>
    PlannerTaskEditorBloc(
      createTask: CreatePlannerTaskUseCase(repo),
      updateTask: UpdatePlannerTaskUseCase(repo),
      deleteTask: DeletePlannerTaskUseCase(repo),
      uploadAttachment: UploadPlannerAttachmentUseCase(repo),
    );

Future<void> _settle() => Future<void>.delayed(Duration.zero);

void main() {
  group('PlannerTaskEditorBloc', () {
    test(
      'submitting without a title shows the error and saves nothing',
      () async {
        final repo = FakePlannerRepository();
        final bloc = _editor(repo);
        bloc.add(const PlannerEditorSubmitted());
        await _settle();
        expect(bloc.state.showTitleError, isTrue);
        expect(bloc.state.status, PlannerEditorStatus.editing);
        expect(repo.created, isEmpty);
        await bloc.close();
      },
    );

    test('a titled task is created with the chosen fields', () async {
      final repo = FakePlannerRepository();
      final bloc = _editor(repo)
        ..add(const PlannerEditorTitleChanged('  Send quotation '))
        ..add(PlannerEditorDueChanged(DateTime(2027, 1, 15, 14)))
        ..add(const PlannerEditorReminderToggled(60))
        ..add(
          const PlannerEditorPersonAdded(
            PlannerPersonEntity(id: 'u1', name: 'Rajesh'),
          ),
        )
        ..add(const PlannerEditorSubmitted());
      await _settle();
      await _settle();
      expect(bloc.state.status, PlannerEditorStatus.saved);
      final saved = repo.created.single;
      expect(saved.reminderOffsets, [60]);
      expect(saved.personIds, ['u1']);
      await bloc.close();
    });

    test('removing the due date also removes its reminders', () async {
      final bloc = _editor(FakePlannerRepository())
        ..add(PlannerEditorDueChanged(DateTime(2027, 1, 15, 14)))
        ..add(const PlannerEditorReminderToggled(10))
        ..add(const PlannerEditorDueChanged(null));
      await _settle();
      expect(bloc.state.reminderOffsets, isEmpty);
      expect(bloc.state.dueAt, isNull);
      await bloc.close();
    });

    test('the same person is not linked twice', () async {
      const person = PlannerPersonEntity(id: 'u1', name: 'Rajesh');
      final bloc = _editor(FakePlannerRepository())
        ..add(const PlannerEditorPersonAdded(person))
        ..add(const PlannerEditorPersonAdded(person));
      await _settle();
      expect(bloc.state.people, hasLength(1));
      await bloc.close();
    });

    test('a failed save reports failure and can be retried', () async {
      final repo = FakePlannerRepository()..failWith = Exception('boom');
      final bloc = _editor(repo)
        ..add(const PlannerEditorTitleChanged('x'))
        ..add(const PlannerEditorSubmitted());
      await _settle();
      await _settle();
      expect(bloc.state.status, PlannerEditorStatus.failure);
      expect(bloc.state.errorMessage, isNotEmpty);
      repo.failWith = null;
      bloc.add(const PlannerEditorSubmitted());
      await _settle();
      await _settle();
      expect(bloc.state.status, PlannerEditorStatus.saved);
      await bloc.close();
    });
  });

  group('PlannerTasksBloc', () {
    PlannerTasksBloc build(FakePlannerRepository repo) => PlannerTasksBloc(
      getTasks: GetPlannerTasksUseCase(repo),
      updateTaskStatus: UpdatePlannerTaskStatusUseCase(repo),
      deleteTask: DeletePlannerTaskUseCase(repo),
      createTask: CreatePlannerTaskUseCase(repo),
      snoozeTask: SnoozePlannerTaskUseCase(repo),
      rescheduleTask: ReschedulePlannerTaskUseCase(repo),
    );

    test('loads tasks into the success state', () async {
      final bloc = build(FakePlannerRepository())
        ..add(const PlannerTasksRequested());
      await _settle();
      await _settle();
      expect(bloc.state.status, PlannerTasksStatus.success);
      expect(bloc.state.tasks, hasLength(2));
      await bloc.close();
    });

    test(
      'completing a task on the Open filter removes it from the list',
      () async {
        final repo = FakePlannerRepository();
        final bloc = build(repo)..add(const PlannerTasksRequested());
        await _settle();
        await _settle();
        bloc.add(
          const PlannerTaskStatusChanged('a', PlannerTaskStatus.completed),
        );
        await _settle();
        await _settle();
        expect(bloc.state.tasks.map((t) => t.id), ['b']);
        expect(repo.statusCalls['a'], PlannerTaskStatus.completed);
        await bloc.close();
      },
    );

    test('a failed load ends in the failure state', () async {
      final repo = FakePlannerRepository()..failWith = Exception('offline');
      final bloc = build(repo)..add(const PlannerTasksRequested());
      await _settle();
      await _settle();
      expect(bloc.state.status, PlannerTasksStatus.failure);
      expect(bloc.state.errorMessage, isNotEmpty);
      await bloc.close();
    });

    test('deleting a task removes it from the list', () async {
      final repo = FakePlannerRepository();
      final bloc = build(repo)..add(const PlannerTasksRequested());
      await _settle();
      await _settle();
      bloc.add(const PlannerTaskDeleted('b'));
      await _settle();
      await _settle();
      expect(bloc.state.tasks.map((t) => t.id), ['a']);
      expect(repo.deleted, ['b']);
      await bloc.close();
    });
  });

  group('task details and quick actions', () {
    test(
      'subtasks, repeat and tags are saved with the task; blanks dropped',
      () async {
        final repo = FakePlannerRepository();
        final bloc = _editor(repo)
          ..add(const PlannerEditorTitleChanged('Send quotation'))
          ..add(
            PlannerEditorDetailsChanged(
              PlannerTaskDetails(
                subtasks: const [
                  PlannerSubtask(title: 'Draft'),
                  PlannerSubtask(title: '  '),
                ],
                repeat: const PlannerRepeatRule(
                  frequency: PlannerRepeatFrequency.weekly,
                ),
                tags: const ['Sales', ' '],
              ),
            ),
          )
          ..add(const PlannerEditorSubmitted());
        await _settle();
        await _settle();
        final d = repo.created.single.details;
        expect(d.subtasks.map((s) => s.title), ['Draft']);
        expect(d.repeat?.frequency, PlannerRepeatFrequency.weekly);
        expect(d.tags, ['Sales']);
        await bloc.close();
      },
    );

    test('a picked file is uploaded then attached', () async {
      final bloc = _editor(FakePlannerRepository())
        ..add(const PlannerEditorAttachmentPicked('quote.pdf'));
      await _settle();
      await _settle();
      expect(bloc.state.details.attachments.single.name, 'quote.pdf');
      expect(bloc.state.isUploading, isFalse);
      await bloc.close();
    });

    test('quick add creates a task with only a title', () async {
      final repo = FakePlannerRepository();
      final bloc = PlannerTasksBloc(
        getTasks: GetPlannerTasksUseCase(repo),
        updateTaskStatus: UpdatePlannerTaskStatusUseCase(repo),
        deleteTask: DeletePlannerTaskUseCase(repo),
        createTask: CreatePlannerTaskUseCase(repo),
        snoozeTask: SnoozePlannerTaskUseCase(repo),
        rescheduleTask: ReschedulePlannerTaskUseCase(repo),
      )..add(const PlannerTaskQuickAdded('  Call supplier '));
      await _settle();
      await _settle();
      expect(repo.created.single.title, 'Call supplier');
      expect(repo.created.single.details.isEmpty, isTrue);
      await bloc.close();
    });

    test('snooze and reschedule go to the repository', () async {
      final repo = FakePlannerRepository();
      final bloc =
          PlannerTasksBloc(
              getTasks: GetPlannerTasksUseCase(repo),
              updateTaskStatus: UpdatePlannerTaskStatusUseCase(repo),
              deleteTask: DeletePlannerTaskUseCase(repo),
              createTask: CreatePlannerTaskUseCase(repo),
              snoozeTask: SnoozePlannerTaskUseCase(repo),
              rescheduleTask: ReschedulePlannerTaskUseCase(repo),
            )
            ..add(const PlannerTaskSnoozed('a'))
            ..add(PlannerTaskRescheduled('b', DateTime(2027, 2, 1, 14), false));
      await _settle();
      await _settle();
      expect(repo.snoozed, ['a']);
      expect(repo.rescheduled['b'], DateTime(2027, 2, 1, 14));
      await bloc.close();
    });
  });
}
