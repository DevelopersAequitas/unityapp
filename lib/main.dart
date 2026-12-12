import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:unity_app/core/utils/secret_redactor.dart';
import 'package:firebase_core/firebase_core.dart';
import 'app.dart';
import 'app/app_config.dart';
import 'app/configs/peers_global_config.dart';
import 'core/cache/app_cache_keys.dart';
import 'core/di/app_dependencies.dart';
import 'features/maintenance/services/maintenance_service.dart';
import 'firebase_options.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);

  // Initialize Firebase
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  } catch (e) {
    debugPrint('[Firebase] Initialization note/warning: $e');
  }

  // Default to Peers Global configuration
  if (!AppConfig.isInitialized) {
    AppConfig.set(peersGlobalConfig);
  }

  final dependencies = await AppDependencies.initialize();

  // Initialize Maintenance Service
  await MaintenanceService.instance.initialize(
    dioClient: dependencies.dioClient,
  );

  // Debug-only session diagnostics. The raw token must never be logged:
  // debugPrint still reaches logcat in release builds.
  if (kDebugMode) {
    try {
      final token = await dependencies.cacheStore.get<String>(
        AppCacheBoxes.authBox,
        AppCacheKeys.authToken,
      );
      debugPrint(
        '🔑 [AUTH] Session token on startup: ${SecretRedactor.mask(token)}',
      );
    } catch (_) {}
  }

  runApp(MyApp(dependencies: dependencies, config: AppConfig.current));
}
