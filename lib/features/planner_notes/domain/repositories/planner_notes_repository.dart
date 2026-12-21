import '../../../activity_planner/domain/entities/planner_task_entity.dart';
import '../entities/planner_note_entity.dart';
import '../entities/planner_note_page_entity.dart';
import '../entities/save_planner_note_params.dart';

abstract class PlannerNotesRepository {
  Future<PlannerNotePageEntity> getNotes({
    required PlannerNoteFilter filter,
    String query = '',
    int page = 1,
  });

  Future<PlannerNoteEntity> createNote(SavePlannerNoteParams params);

  Future<PlannerNoteEntity> updateNote(String id, SavePlannerNoteParams params);

  Future<void> deleteNote(String id);

  /// Turns an uploaded voice clip into text.

  /// A short summary of a note's text.
  Future<String> summarize({required String title, required String text});

  Future<PlannerTaskEntity> createTaskFromActionItem(
    String noteId,
    String itemId,
  );
}
