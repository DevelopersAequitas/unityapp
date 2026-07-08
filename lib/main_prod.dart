import 'package:unity/main.dart' as app;
import 'package:unity/core/constants/app_environment.dart';

void main() {
  AppEnvironment.flavor = Flavor.prod;
  app.main();
}
