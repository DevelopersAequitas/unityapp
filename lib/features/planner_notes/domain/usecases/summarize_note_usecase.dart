import '../repositories/planner_notes_repository.dart';

class SummarizeNoteUseCase {
  final PlannerNotesRepository repository;

  const SummarizeNoteUseCase(this.repository);

  Future<String> call({required String title, required String text}) =>
      repository.summarize(title: title, text: text);
}
