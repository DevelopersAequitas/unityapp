import '../entities/help_support_entity.dart';
import '../repositories/help_support_repository.dart';

class GetHelpSupportUseCase {
  const GetHelpSupportUseCase(this._repository);
  final HelpSupportRepository _repository;

  Future<HelpSupportEntity> call() => _repository.getHelpSupport();
}
