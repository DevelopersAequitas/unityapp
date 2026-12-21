import 'package:equatable/equatable.dart';
import '../../../activity_planner/domain/entities/planner_person_entity.dart';
import '../../domain/entities/planner_action_item_entity.dart';
import '../../domain/entities/planner_note_entity.dart';
import '../../domain/entities/planner_note_extras.dart';
import '../../../activity_planner/presentation/templates/planner_template.dart';
import 'planner_note_extras_events.dart';

enum PlannerNoteEditorStatus { editing, saving, saved, deleted, failure }

class PlannerNoteEditorState extends Equatable {
  final String? noteId;
  final String title;
  final PlannerNoteTemplate template;
  final String body;
  final bool isPinned;
  final List<PlannerPersonEntity> people;
  final List<PlannerActionItemEntity> actionItems;
  final PlannerNoteEditorStatus status;
  final bool showTitleError;
  final String? errorMessage;

  /// True once the server changed, so the list refreshes on exit.
  final bool didChange;
  final String? creatingTaskFor;

  /// One-shot snackbar text. Every emission resets it.
  final String? infoMessage;
  final PlannerNoteExtras extras;
  final bool isUploading;
  final PlannerNoteInputMode mode;
  final PlannerNoteAiTask aiTask;
  final String? summary;

  /// The clip being turned into text right now.

  /// Bumped when the text is changed by code, so the text field reloads.
  final int bodyRevision;

  const PlannerNoteEditorState({
    this.noteId,
    this.title = '',
    this.template = PlannerNoteTemplate.general,
    this.body = '',
    this.isPinned = false,
    this.people = const [],
    this.actionItems = const [],
    this.status = PlannerNoteEditorStatus.editing,
    this.showTitleError = false,
    this.errorMessage,
    this.didChange = false,
    this.creatingTaskFor,
    this.infoMessage,
    this.extras = const PlannerNoteExtras(),
    this.isUploading = false,
    this.mode = PlannerNoteInputMode.write,
    this.aiTask = PlannerNoteAiTask.none,
    this.summary,
    this.bodyRevision = 0,
  });

  factory PlannerNoteEditorState.fromNote(PlannerNoteEntity? note) {
    if (note == null) return const PlannerNoteEditorState();
    return PlannerNoteEditorState(
      noteId: note.id,
      title: note.title,
      template: note.template,
      body: note.body,
      isPinned: note.isPinned,
      people: note.people,
      actionItems: note.actionItems,
      extras: note.extras,
    );
  }

  /// An existing note, a template, or a blank note, in that order.
  factory PlannerNoteEditorState.start(
    PlannerNoteEntity? note,
    PlannerTemplate? template,
  ) => template == null || note != null
      ? PlannerNoteEditorState.fromNote(note)
      : PlannerNoteEditorState.fromTemplate(template);

  /// A new note filled in from a template.
  factory PlannerNoteEditorState.fromTemplate(PlannerTemplate t) {
    return PlannerNoteEditorState(
      title: t.title,
      body: t.body,
      template: t.isMeeting
          ? PlannerNoteTemplate.meeting
          : PlannerNoteTemplate.general,
    );
  }

  bool get isEditing => noteId != null;

  PlannerNoteEditorState copyWith({
    String? title,
    PlannerNoteTemplate? template,
    String? body,
    bool? isPinned,
    List<PlannerPersonEntity>? people,
    List<PlannerActionItemEntity>? actionItems,
    PlannerNoteEditorStatus? status,
    bool? showTitleError,
    String? errorMessage,
    bool? didChange,
    String? Function()? creatingTaskFor,
    String? infoMessage,
    PlannerNoteExtras? extras,
    bool? isUploading,
    PlannerNoteInputMode? mode,
    PlannerNoteAiTask? aiTask,
    String? Function()? summary,
    int? bodyRevision,
  }) {
    return PlannerNoteEditorState(
      noteId: noteId,
      title: title ?? this.title,
      template: template ?? this.template,
      body: body ?? this.body,
      isPinned: isPinned ?? this.isPinned,
      people: people ?? this.people,
      actionItems: actionItems ?? this.actionItems,
      status: status ?? this.status,
      showTitleError: showTitleError ?? this.showTitleError,
      errorMessage: errorMessage,
      didChange: didChange ?? this.didChange,
      creatingTaskFor: creatingTaskFor != null
          ? creatingTaskFor()
          : this.creatingTaskFor,
      infoMessage: infoMessage,
      extras: extras ?? this.extras,
      isUploading: isUploading ?? this.isUploading,
      mode: mode ?? this.mode,
      aiTask: aiTask ?? this.aiTask,
      summary: summary != null ? summary() : this.summary,
      bodyRevision: bodyRevision ?? this.bodyRevision,
    );
  }

  @override
  List<Object?> get props => [
    noteId,
    title,
    template,
    body,
    isPinned,
    people,
    actionItems,
    status,
    showTitleError,
    errorMessage,
    didChange,
    creatingTaskFor,
    infoMessage,
    extras,
    isUploading,
    mode,
    aiTask,
    summary,
    bodyRevision,
  ];
}
