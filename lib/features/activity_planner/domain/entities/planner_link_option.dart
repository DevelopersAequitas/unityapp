import 'package:equatable/equatable.dart';

/// A row in a "link to" picker: a goal, task, note or milestone.
class PlannerLinkOption extends Equatable {
  final String id;
  final String label;
  final String? subtitle;

  const PlannerLinkOption({
    required this.id,
    required this.label,
    this.subtitle,
  });

  @override
  List<Object?> get props => [id, label, subtitle];
}
