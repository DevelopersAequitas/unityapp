import '../entities/help_support_entity.dart';

abstract class HelpSupportRepository {
  Future<HelpSupportEntity> getHelpSupport();
}
