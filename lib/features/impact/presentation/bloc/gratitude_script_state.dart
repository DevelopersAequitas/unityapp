import 'package:equatable/equatable.dart';
import 'package:unity/features/impact/data/models/impact_script_model.dart';

abstract class GratitudeScriptState extends Equatable {
  const GratitudeScriptState();

  @override
  List<Object?> get props => [];
}

class GratitudeScriptInitial extends GratitudeScriptState {}

class GratitudeScriptLoading extends GratitudeScriptState {}

class GratitudeScriptLoaded extends GratitudeScriptState {
  final ImpactScriptModel scriptModel;

  const GratitudeScriptLoaded(this.scriptModel);

  @override
  List<Object?> get props => [scriptModel];
}

class GratitudeScriptError extends GratitudeScriptState {
  final String message;

  const GratitudeScriptError(this.message);

  @override
  List<Object?> get props => [message];
}
