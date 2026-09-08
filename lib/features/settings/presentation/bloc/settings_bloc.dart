import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/features/settings/domain/entities/app_settings.dart';
import 'package:unity/features/settings/domain/usecases/get_settings_usecase.dart';
import 'package:unity/features/settings/domain/usecases/update_quiet_hours_usecase.dart';
import 'package:unity/features/settings/domain/usecases/update_setting_usecase.dart';
import 'package:unity/features/settings/presentation/bloc/settings_event.dart';
import 'package:unity/features/settings/presentation/bloc/settings_state.dart';

class SettingsBloc extends Bloc<SettingsEvent, SettingsState> {
  final GetSettingsUseCase getSettingsUseCase;
  final UpdateSettingUseCase updateSettingUseCase;
  final UpdateQuietHoursUseCase updateQuietHoursUseCase;

  SettingsBloc({
    required this.getSettingsUseCase,
    required this.updateSettingUseCase,
    required this.updateQuietHoursUseCase,
  }) : super(const SettingsInitialState()) {
    on<LoadSettingsEvent>(_onLoadSettings);
    on<UpdateSettingEvent>(_onUpdateSetting);
    on<UpdateQuietHoursEvent>(_onUpdateQuietHours);
  }

  Future<void> _onLoadSettings(
    LoadSettingsEvent event,
    Emitter<SettingsState> emit,
  ) async {
    emit(const SettingsLoadingState());
    try {
      final settings = await getSettingsUseCase();
      emit(SettingsLoadedState(settings));
    } catch (e) {
      emit(SettingsErrorState('Failed to load settings: $e'));
    }
  }

  Future<void> _onUpdateSetting(
    UpdateSettingEvent event,
    Emitter<SettingsState> emit,
  ) async {
    final currentState = state;
    if (currentState is SettingsLoadedState) {
      // 1. Optimistic UI update
      final updatedSettings = _applyOptimisticUpdate(
        currentState.settings,
        event.key,
        event.value,
      );
      emit(SettingsLoadedState(updatedSettings));

      try {
        // 2. Persist to API / Local storage
        await updateSettingUseCase(
          key: event.key,
          value: event.value,
          currentSettings: currentState.settings,
        );
      } catch (e) {
        // 3. Rollback on error
        emit(SettingsLoadedState(currentState.settings));
        emit(SettingsErrorState('Failed to update setting: $e'));
      }
    }
  }

  Future<void> _onUpdateQuietHours(
    UpdateQuietHoursEvent event,
    Emitter<SettingsState> emit,
  ) async {
    final currentState = state;
    if (currentState is SettingsLoadedState) {
      // 1. Optimistic UI update
      final updatedSettings = currentState.settings.copyWith(
        quietHoursStart: event.startTime,
        quietHoursEnd: event.endTime,
        clearQuietHours: event.startTime == null && event.endTime == null,
      );
      emit(SettingsLoadedState(updatedSettings));

      try {
        // 2. Persist to API
        await updateQuietHoursUseCase(
          startTime: event.startTime,
          endTime: event.endTime,
          currentSettings: currentState.settings,
        );
      } catch (e) {
        // 3. Rollback on error
        emit(SettingsLoadedState(currentState.settings));
        emit(SettingsErrorState('Failed to update quiet hours: $e'));
      }
    }
  }

  AppSettings _applyOptimisticUpdate(
    AppSettings s,
    SettingKey key,
    bool value,
  ) {
    switch (key) {
      case SettingKey.pushEnabled:
        return s.copyWith(pushEnabled: value);
      case SettingKey.emailEnabled:
        return s.copyWith(emailEnabled: value);
      case SettingKey.chatEnabled:
        return s.copyWith(chatEnabled: value);
      case SettingKey.eventEnabled:
        return s.copyWith(eventEnabled: value);
      case SettingKey.circleEnabled:
        return s.copyWith(circleEnabled: value);
      case SettingKey.businessEnabled:
        return s.copyWith(businessEnabled: value);
      case SettingKey.campaignEnabled:
        return s.copyWith(campaignEnabled: value);
      case SettingKey.notificationSound:
        return s.copyWith(notificationSound: value);
      case SettingKey.autoUpdateApp:
        return s.copyWith(
          autoUpdateApp: value,
          allowUpdatesOverAnyNetwork: value ? s.allowUpdatesOverAnyNetwork : false,
        );
      case SettingKey.allowUpdatesOverAnyNetwork:
        return s.copyWith(allowUpdatesOverAnyNetwork: value);
      case SettingKey.notifyUpdateAvailable:
        return s.copyWith(notifyUpdateAvailable: value);
    }
  }
}
