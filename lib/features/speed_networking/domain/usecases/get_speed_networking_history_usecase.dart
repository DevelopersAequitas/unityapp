import '../entities/speed_networking_history_page_entity.dart';
import '../repositories/speed_networking_repository.dart';

/// Loads one page of the user's Speed Collaboration history.
class GetSpeedNetworkingHistoryUseCase {
  final SpeedNetworkingRepository repository;

  GetSpeedNetworkingHistoryUseCase(this.repository);

  Future<SpeedNetworkingHistoryPageEntity> call({
    int page = 1,
    int perPage = 15,
  }) {
    return repository.getHistory(page: page, perPage: perPage);
  }
}
