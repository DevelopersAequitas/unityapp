import 'package:equatable/equatable.dart';
import 'package:unity/features/settings/domain/usecases/update_setting_usecase.dart';

abstract class SettingsEvent extends Equatable {
  const SettingsEvent();

  @override
  List<Object?> get props => [];
}

class LoadSettingsEvent extends SettingsEvent {
  const LoadSettingsEvent();
}

class UpdateSettingEvent extends SettingsEvent {
  final SettingKey key;
  final bool value;

  const UpdateSettingEvent({required this.key, required this.value});

  @override
  List<Object?> get props => [key, value];
}

class UpdateQuietHoursEvent extends SettingsEvent {
  final String? startTime;
  final String? endTime;

  const UpdateQuietHoursEvent({
    required this.startTime,
    required this.endTime,
  });

  @override
  List<Object?> get props => [startTime, endTime];
}

