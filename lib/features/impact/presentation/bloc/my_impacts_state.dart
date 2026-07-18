import 'package:equatable/equatable.dart';
import 'package:unity/features/impact/domain/entities/submitted_impact.dart';

class MyImpactsState extends Equatable {
  final bool isLoadingActions;
  final List<String> actions;
  final String? actionsError;

  final bool isLoadingImpacts;
  final List<SubmittedImpact> myImpacts;
  final int totalLifeImpacted;
  final String? impactsError;

  final bool isSubmitting;
  final bool submitSuccess;
  final String? submitError;
  final String? submitMessage;

  const MyImpactsState({
    this.isLoadingActions = false,
    this.actions = const [],
    this.actionsError,
    this.isLoadingImpacts = false,
    this.myImpacts = const [],
    this.totalLifeImpacted = 0,
    this.impactsError,
    this.isSubmitting = false,
    this.submitSuccess = false,
    this.submitError,
    this.submitMessage,
  });

  MyImpactsState copyWith({
    bool? isLoadingActions,
    List<String>? actions,
    String? actionsError,
    bool? isLoadingImpacts,
    List<SubmittedImpact>? myImpacts,
    int? totalLifeImpacted,
    String? impactsError,
    bool? isSubmitting,
    bool? submitSuccess,
    String? submitError,
    String? submitMessage,
  }) {
    return MyImpactsState(
      isLoadingActions: isLoadingActions ?? this.isLoadingActions,
      actions: actions ?? this.actions,
      actionsError: actionsError, // reset when not provided
      isLoadingImpacts: isLoadingImpacts ?? this.isLoadingImpacts,
      myImpacts: myImpacts ?? this.myImpacts,
      totalLifeImpacted: totalLifeImpacted ?? this.totalLifeImpacted,
      impactsError: impactsError, // reset when not provided
      isSubmitting: isSubmitting ?? this.isSubmitting,
      submitSuccess: submitSuccess ?? this.submitSuccess,
      submitError: submitError, // reset when not provided
      submitMessage: submitMessage, // reset when not provided
    );
  }

  @override
  List<Object?> get props => [
        isLoadingActions,
        actions,
        actionsError,
        isLoadingImpacts,
        myImpacts,
        totalLifeImpacted,
        impactsError,
        isSubmitting,
        submitSuccess,
        submitError,
        submitMessage,
      ];
}
