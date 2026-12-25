import '../../domain/entities/help_support_entity.dart';
import '../../domain/repositories/help_support_repository.dart';
import '../datasources/help_support_remote_datasource.dart';

class HelpSupportRepositoryImpl implements HelpSupportRepository {
  const HelpSupportRepositoryImpl(this._dataSource);
  final HelpSupportRemoteDataSource _dataSource;

  @override
  Future<HelpSupportEntity> getHelpSupport() async =>
      (await _dataSource.getHelpSupport()).toEntity();
}
