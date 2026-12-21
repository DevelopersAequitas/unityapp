import 'dart:async';

import '../../../activity_planner/data/services/local_planner_reminder_scheduler.dart';
import '../../../activity_planner/domain/entities/planner_task_entity.dart';
import '../../../activity_planner/domain/services/planner_reminder_plans.dart';
import '../../../activity_planner/domain/services/planner_reminder_scheduler.dart';
import '../../domain/entities/planner_note_entity.dart';
import '../../domain/entities/planner_note_page_entity.dart';
import '../../domain/entities/save_planner_note_params.dart';
import '../../domain/repositories/planner_notes_repository.dart';
import '../datasources/planner_notes_remote_datasource.dart';
import '../models/planner_note_request_model.dart';

class PlannerNotesRepositoryImpl implements PlannerNotesRepository {
  final PlannerNotesRemoteDataSource remoteDataSource;

  final PlannerReminderScheduler reminders;

  const PlannerNotesRepositoryImpl({
    required this.remoteDataSource,
    this.reminders = const LocalPlannerReminderScheduler(),
  });

  Future<void> _sync(Iterable<PlannerNoteEntity> notes) async {
    final now = DateTime.now();
    for (final n in notes) {
      await reminders.replace(
        kind: PlannerReminderKind.note,
        id: n.id,
        title: n.title,
        slots: PlannerReminderPlans.forNote(n, now),
      );
    }
  }

  PlannerNoteEntity _scheduled(PlannerNoteEntity note) {
    unawaited(_sync([note]));
    return note;
  }

  @override
  Future<PlannerNotePageEntity> getNotes({
    required PlannerNoteFilter filter,
    String query = '',
    int page = 1,
  }) async {
    final model = await remoteDataSource.getNotes(
      filter: filter.name,
      query: query.trim(),
      page: page,
    );
    final result = model.toEntity();
    unawaited(_sync(result.items));
    return result;
  }

  @override
  Future<PlannerNoteEntity> createNote(SavePlannerNoteParams params) async {
    final model = await remoteDataSource.createNote(
      PlannerNoteRequestModel.toJson(params),
    );
    return _scheduled(model.toEntity());
  }

  @override
  Future<PlannerNoteEntity> updateNote(
    String id,
    SavePlannerNoteParams params,
  ) async {
    final model = await remoteDataSource.updateNote(
      id,
      PlannerNoteRequestModel.toJson(params),
    );
    return _scheduled(model.toEntity());
  }

  @override
  Future<void> deleteNote(String id) async {
    await remoteDataSource.deleteNote(id);
    await reminders.cancel(PlannerReminderKind.note, id);
  }

  @override
  Future<String> summarize({required String title, required String text}) =>
      remoteDataSource.summarize(title: title, text: text);

  @override
  Future<PlannerTaskEntity> createTaskFromActionItem(
    String noteId,
    String itemId,
  ) async {
    final model = await remoteDataSource.createTaskFromActionItem(
      noteId,
      itemId,
    );
    return model.toEntity();
  }
}
