import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/core/constants/app_environment.dart';
import 'package:unity/features/maintenance/domain/entities/maintenance_entity.dart';
import 'package:unity/features/maintenance/presentation/bloc/maintenance_bloc.dart';
import 'package:unity/features/maintenance/presentation/bloc/maintenance_event.dart';
import 'package:unity/features/maintenance/presentation/bloc/maintenance_state.dart';
import 'package:unity/features/maintenance/presentation/widgets/maintenance_illustration.dart';
import 'package:unity/features/maintenance/presentation/widgets/maintenance_timer_card.dart';
import 'package:unity/screen/splash_screen.dart';
import 'package:unity/services/maintenance_service.dart';
import 'package:unity/shared_widgets/app_snackbar.dart';
import 'package:unity/shared_widgets/primary_pill_button.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:url_launcher/url_launcher.dart';

/// MaintenanceScreen - Full-screen non-dismissible screen compliant with Clean Architecture Rulebook
class MaintenanceScreen extends StatefulWidget {
  const MaintenanceScreen({super.key});

  @override
  State<MaintenanceScreen> createState() => _MaintenanceScreenState();
}

class _MaintenanceScreenState extends State<MaintenanceScreen> {
  Timer? _countdownTicker;
  Duration _remaining = Duration.zero;

  @override
  void initState() {
    super.initState();
    MaintenanceService.instance.setScreenOpen(true);
    _initCountdown();
  }

  void _initCountdown() {
    final entity = MaintenanceService.instance.maintenanceEntityNotifier.value;
    _remaining = entity.timeRemainingUntilEnd ?? const Duration(hours: 1);

    _countdownTicker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      final currentEntity =
          MaintenanceService.instance.maintenanceEntityNotifier.value;
      final currentRem = currentEntity.timeRemainingUntilEnd;
      if (currentRem != null && !currentRem.isNegative) {
        setState(() {
          _remaining = currentRem;
        });
      } else {
        context.read<MaintenanceBloc>().add(
              const CheckMaintenanceStatusEvent(isSilent: true),
            );
      }
    });
  }

  @override
  void dispose() {
    _countdownTicker?.cancel();
    MaintenanceService.instance.setScreenOpen(false);
    super.dispose();
  }

  Future<void> _contactSupport(String email) async {
    final uri = Uri.parse('mailto:$email?subject=Peers%20Global%20Maintenance%20Inquiry');
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    }
  }

  void _restoreAppAccess() {
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const SplashScreen()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      child: BlocConsumer<MaintenanceBloc, MaintenanceState>(
        listener: (context, state) {
          if (state is MaintenanceLoadedState) {
            if (state.entity.isCompleted) {
              AppSnackBar.showSuccess(
                context,
                'Maintenance is complete! Welcome back to Peers Global.',
              );
              _restoreAppAccess();
            } else if (state.entity.isActive) {
              AppSnackBar.showInfo(
                context,
                'Platform upgrade is still in progress. Please check back shortly.',
              );
            }
          } else if (state is MaintenanceErrorState) {
            AppSnackBar.showError(context, state.message);
          }
        },
        builder: (context, state) {
          final entity = state.entity.status != MaintenanceStatus.none
              ? state.entity
              : MaintenanceService.instance.maintenanceEntityNotifier.value;
          final isLoading = state is MaintenanceLoadingState;
          final isDark = Theme.of(context).brightness == Brightness.dark;
          final appName = AppEnvironment.appName;
          final supportEmail = entity.supportEmail ?? 'support@peersunity.com';

          final defaultMessage =
              "We're upgrading the $appName platform to deliver an even faster, smoother collaboration experience across your Circles. We'll be back shortly. Thank you for your partnership ❤️";

          return Scaffold(
            backgroundColor: isDark
                ? const Color(0xFF0F172A)
                : AppColor.background,
            body: SafeArea(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  return SingleChildScrollView(
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        minHeight: constraints.maxHeight,
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 24.0),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const SizedBox(height: 16),

                            // Top & Center Content
                            Column(
                              children: [
                                // Animated Core Lottie Illustration
                                const MaintenanceIllustration(size: 230),
                                const SizedBox(height: 12),

                                // Title Heading
                                Text(
                                  entity.title.isNotEmpty
                                      ? entity.title
                                      : "We’re under maintenance",
                                  style: AppTypography.title.copyWith(
                                    fontSize: 22,
                                    fontWeight: FontWeight.w800,
                                    color: isDark
                                        ? Colors.white
                                        : AppColor.textPrimary,
                                    letterSpacing: -0.3,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                                const SizedBox(height: 8),

                                // Subtitle / Description Message
                                Text(
                                  entity.message.isNotEmpty
                                      ? entity.message
                                      : defaultMessage,
                                  style: AppTypography.body.copyWith(
                                    fontSize: 14,
                                    color: isDark
                                        ? Colors.white70
                                        : AppColor.textSecondary,
                                    height: 1.45,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                                const SizedBox(height: 20),

                                // Live Countdown & Status Card
                                MaintenanceTimerCard(
                                  entity: entity,
                                  remaining: _remaining,
                                ),
                              ],
                            ),

                            const SizedBox(height: 24),

                            // Bottom Actions
                            Column(
                              children: [
                                // Action Button (PrimaryPillButton)
                                PrimaryPillButton(
                                  label: 'Check Status',
                                  isLoading: isLoading,
                                  onPressed: () {
                                    context.read<MaintenanceBloc>().add(
                                          const CheckMaintenanceStatusEvent(),
                                        );
                                  },
                                ),
                                const SizedBox(height: 12),

                                // Member Support Link
                                GestureDetector(
                                  onTap: () => _contactSupport(supportEmail),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 8.0,
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Icon(
                                          Icons.support_agent_rounded,
                                          size: 16,
                                          color: AppColor.textSecondary,
                                        ),
                                        const SizedBox(width: 6),
                                        Flexible(
                                          child: Text(
                                            'Need help? Contact Member Support',
                                            style:
                                                AppTypography.caption.copyWith(
                                              color: AppColor.textSecondary,
                                              fontWeight: FontWeight.w600,
                                            ),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 12),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          );
        },
      ),
    );
  }
}
