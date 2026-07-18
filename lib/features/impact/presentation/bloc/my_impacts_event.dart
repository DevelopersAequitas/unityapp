import 'package:equatable/equatable.dart';

abstract class MyImpactsEvent extends Equatable {
  const MyImpactsEvent();

  @override
  List<Object?> get props => [];
}

class FetchImpactActionsEvent extends MyImpactsEvent {
  const FetchImpactActionsEvent();
}

class FetchMyImpactsEvent extends MyImpactsEvent {
  final bool silent;

  const FetchMyImpactsEvent({this.silent = false});

  @override
  List<Object?> get props => [silent];
}

class SubmitImpactEvent extends MyImpactsEvent {
  final String dateIso;
  final String action;
  final String impactedPeerId;
  final String? storyToShare;
  final String? additionalRemarks;

  const SubmitImpactEvent({
    required this.dateIso,
    required this.action,
    required this.impactedPeerId,
    this.storyToShare,
    this.additionalRemarks,
  });

  @override
  List<Object?> get props => [
        dateIso,
        action,
        impactedPeerId,
        storyToShare,
        additionalRemarks,
      ];
}
