import 'package:flutter/material.dart';
import 'package:unity/core/constants/app_environment.dart';
import 'package:unity/services/app_config_service.dart';

/// FeatureGuard is a wrapper widget that checks if a feature is enabled
/// in the [AppConfigService] before rendering its child.
///
/// If the feature is disabled, it will render the [fallback] widget.
/// If no [fallback] is provided, it defaults to a standard placeholder screen or [SizedBox.shrink()].
class FeatureGuard extends StatelessWidget {
  final String featureKey;
  final Widget child;
  final Widget? fallback;
  final bool showPlaceholderScreen;

  const FeatureGuard({
    super.key,
    required this.featureKey,
    required this.child,
    this.fallback,
    this.showPlaceholderScreen = false,
  });

  @override
  Widget build(BuildContext context) {
    final isEnabled = AppConfigService.instance.isFeatureEnabled(featureKey);

    if (isEnabled) {
      return child;
    }

    if (fallback != null) {
      return fallback!;
    }

    if (showPlaceholderScreen) {
      return Scaffold(
        appBar: AppBar(
          title: Text(
            AppConfigService.instance.translate(
              'app_name',
              AppEnvironment.appName,
            ),
          ),
        ),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(
                  Icons.construction_rounded,
                  size: 64,
                  color: Colors.grey,
                ),
                const SizedBox(height: 16),
                Text(
                  'Feature Coming Soon',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: Colors.grey.shade700,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'This module is temporarily unavailable or undergoing maintenance.',
                  textAlign: TextAlign.center,
                  style: Theme.of(
                    context,
                  ).textTheme.bodyMedium?.copyWith(color: Colors.grey.shade500),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return const SizedBox.shrink();
  }
}
