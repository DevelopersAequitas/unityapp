import '../../domain/entities/planner_task_details.dart';
import '../../domain/entities/save_planner_task_params.dart';
import 'planner_task_editor_event.dart';

class PlannerEditorDetailsChanged extends PlannerTaskEditorEvent {
  final PlannerTaskDetails details;

  const PlannerEditorDetailsChanged(this.details);

  @override
  List<Object?> get props => [details];
}

/// Shows or hides the optional detail sections.
class PlannerEditorDetailsToggled extends PlannerTaskEditorEvent {
  const PlannerEditorDetailsToggled();
}

class PlannerEditorScopeChanged extends PlannerTaskEditorEvent {
  final PlannerRepeatScope scope;

  const PlannerEditorScopeChanged(this.scope);

  @override
  List<Object?> get props => [scope];
}

/// A file chosen from the device. The bloc uploads it, then attaches it.
class PlannerEditorAttachmentPicked extends PlannerTaskEditorEvent {
  final String path;

  const PlannerEditorAttachmentPicked(this.path);

  @override
  List<Object?> get props => [path];
}
