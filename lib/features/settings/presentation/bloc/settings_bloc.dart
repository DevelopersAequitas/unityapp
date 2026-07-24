import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/features/settings/domain/usecases/get_settings_usecase.dart';
import 'package:unity/features/settings/domain/usecases/update_setting_usecase.dart';
import 'package:unity/features/settings/presentation/bloc/settings_event.dart';
import 'package:unity/features/settings/presentation/bloc/settings_state.dart';

class SettingsBloc extends Bloc<SettingsEvent, SettingsState> {
  final GetSettingsUseCase getSettingsUseCase;
  final UpdateSettingUseCase updateSettingUseCase;

  SettingsBloc({
    required this.getSettingsUseCase,
    required this.updateSettingUseCase,
  }) : super(const SettingsInitialState()) {
    on<LoadSettingsEvent>(_onLoadSettings);
    on<UpdateSettingEvent>(_onUpdateSetting);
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
      // Optimistic update
      final updatedSettings = _applyOptimisticUpdate(
        currentState.settings,
        event.key,
        event.value,
      );
      emit(SettingsLoadedState(updatedSettings));

      try {
        await updateSettingUseCase(event.key, event.value);
        // Refresh settings from storage to guarantee sync
        final freshSettings = await getSettingsUseCase();
        emit(SettingsLoadedState(freshSettings));
      } catch (e) {
        // Rollback on error
        emit(SettingsLoadedState(currentState.settings));
        emit(SettingsErrorState('Failed to update setting: $e'));
      }
    }
  }

  dynamic _applyOptimisticUpdate(
    dynamic settings,
    SettingKey key,
    bool value,
  ) {
    switch (key) {
      case SettingKey.notificationSound:
        return settings.copyWith(notificationSound: value);
      case SettingKey.requirementAlerts:
        return settings.copyWith(requirementAlerts: value);
      case SettingKey.timelineAlerts:
        return settings.copyWith(timelineAlerts: value);
      case SettingKey.chatAlerts:
        return settings.copyWith(chatAlerts: value);
      case SettingKey.mobileNumberPrivacy:
        return settings.copyWith(mobileNumberPrivacy: value);
      case SettingKey.emailIdPrivacy:
        return settings.copyWith(emailIdPrivacy: value);
      case SettingKey.autoUpdateApp:
        return settings.copyWith(
          autoUpdateApp: value,
          allowUpdatesOverAnyNetwork: value ? settings.allowUpdatesOverAnyNetwork : false,
        );
      case SettingKey.allowUpdatesOverAnyNetwork:
        return settings.copyWith(allowUpdatesOverAnyNetwork: value);
      case SettingKey.notifyUpdateAvailable:
        return settings.copyWith(notifyUpdateAvailable: value);
    }
  }
}
