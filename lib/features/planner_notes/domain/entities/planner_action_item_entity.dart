import 'package:equatable/equatable.dart';

/// A checklist line inside a note. [taskId] is set once the line has been
/// turned into a task; finishing that task checks the line off.
class PlannerActionItemEntity extends Equatable {
  /// Items not yet saved carry a `new_` prefixed local id.
  final String id;
  final String text;
  final bool isDone;
  final String? taskId;

  const PlannerActionItemEntity({
    required this.id,
    required this.text,
    this.isDone = false,
    this.taskId,
  });

  bool get isSaved => !id.startsWith('new_') && id.isNotEmpty;

  PlannerActionItemEntity copyWith({
    String? text,
    bool? isDone,
    String? taskId,
  }) {
    return PlannerActionItemEntity(
      id: id,
      text: text ?? this.text,
      isDone: isDone ?? this.isDone,
      taskId: taskId ?? this.taskId,
    );
  }

  @override
  List<Object?> get props => [id, text, isDone, taskId];
}
