import 'package:equatable/equatable.dart';
import 'package:unity/features/settings/domain/entities/app_settings.dart';

abstract class SettingsState extends Equatable {
  const SettingsState();

  @override
  List<Object?> get props => [];
}

class SettingsInitialState extends SettingsState {
  const SettingsInitialState();
}

class SettingsLoadingState extends SettingsState {
  const SettingsLoadingState();
}

class SettingsLoadedState extends SettingsState {
  final AppSettings settings;

  const SettingsLoadedState(this.settings);

  @override
  List<Object?> get props => [settings];
}

class SettingsErrorState extends SettingsState {
  final String message;

  const SettingsErrorState(this.message);

  @override
  List<Object?> get props => [message];
}
