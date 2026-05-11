import 'package:equatable/equatable.dart';

abstract class GratitudeScriptEvent extends Equatable {
  const GratitudeScriptEvent();

  @override
  List<Object?> get props => [];
}

class FetchGratitudeScript extends GratitudeScriptEvent {}

class SaveGratitudeScript extends GratitudeScriptEvent {
  final Map<String, dynamic> data;

  const SaveGratitudeScript(this.data);

  @override
  List<Object?> get props => [data];
}

class ShareGratitudeScript extends GratitudeScriptEvent {
  final String text;

  const ShareGratitudeScript(this.text);

  @override
  List<Object?> get props => [text];
}
