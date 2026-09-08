import 'package:unity/features/settings/domain/entities/app_settings.dart';
import 'package:unity/features/settings/domain/repositories/settings_repository.dart';

/// Single-responsibility UseCase to update Quiet Hours (Do Not Disturb) settings.
class UpdateQuietHoursUseCase {
  final SettingsRepository repository;

  UpdateQuietHoursUseCase(this.repository);

  Future<void> call({
    required String? startTime,
    required String? endTime,
    required AppSettings currentSettings,
  }) async {
    await repository.updateQuietHours(
      startTime: startTime,
      endTime: endTime,
      currentSettings: currentSettings,
    );
  }
}
