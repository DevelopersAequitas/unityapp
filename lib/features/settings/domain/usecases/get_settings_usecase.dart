import 'package:unity/features/settings/domain/entities/app_settings.dart';
import 'package:unity/features/settings/domain/repositories/settings_repository.dart';

/// Single-responsibility UseCase to fetch current app settings.
class GetSettingsUseCase {
  final SettingsRepository repository;

  GetSettingsUseCase(this.repository);

  Future<AppSettings> call() async {
    return await repository.getSettings();
  }
}
