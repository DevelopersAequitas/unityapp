import 'package:equatable/equatable.dart';
import '../../domain/entities/roadmap_entities.dart';
import '../utils/roadmap_question.dart';

class RoadmapFlowState extends Equatable {
  const RoadmapFlowState({
    this.roadmap,
    this.index = 0,
    this.draft = '',
    this.isBusy = false,
    this.isAtEnd = false,
    this.isClosing = false,
    this.loadError,
    this.actionError,
  });

  final RoadmapEntity? roadmap;
  final int index;

  /// The words typed for a text question, not saved yet.
  final String draft;
  final bool isBusy;

  /// After the last question, and once the member has left it.
  final bool isAtEnd, isClosing;
  final String? loadError;

  /// One-shot. Every emission resets it.
  final String? actionError;

  List<RoadmapQuestion> get questions =>
      roadmap == null ? const [] : RoadmapQuestion.all(roadmap!);
  RoadmapQuestion? get question {
    final all = questions;
    return index < all.length ? all[index] : null;
  }

  RoadmapFlowState copyWith({
    RoadmapEntity? roadmap,
    int? index,
    String? draft,
    bool? isBusy,
    bool? isAtEnd,
    bool? isClosing,
    String? actionError,
  }) => RoadmapFlowState(
    roadmap: roadmap ?? this.roadmap,
    index: index ?? this.index,
    draft: draft ?? this.draft,
    isBusy: isBusy ?? this.isBusy,
    isAtEnd: isAtEnd ?? this.isAtEnd,
    isClosing: isClosing ?? this.isClosing,
    actionError: actionError,
  );

  @override
  List<Object?> get props => [
    roadmap,
    index,
    draft,
    isBusy,
    isAtEnd,
    isClosing,
    loadError,
    actionError,
  ];
}
