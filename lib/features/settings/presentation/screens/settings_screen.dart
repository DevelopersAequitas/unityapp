import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/shared_widgets/shared_app_bar.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/features/settings/data/datasources/settings_local_data_source.dart';
import 'package:unity/features/settings/data/repositories_impl/settings_repository_impl.dart';
import 'package:unity/features/settings/domain/usecases/get_settings_usecase.dart';
import 'package:unity/features/settings/domain/usecases/update_setting_usecase.dart';
import 'package:unity/features/settings/presentation/bloc/settings_bloc.dart';
import 'package:unity/features/settings/presentation/bloc/settings_event.dart';
import 'package:unity/features/settings/presentation/bloc/settings_state.dart';
import 'package:unity/features/settings/presentation/widgets/settings_section_card.dart';
import 'package:unity/features/settings/presentation/widgets/settings_switch_tile.dart';

/// Settings screen built using BLoC & Clean Architecture.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final localDataSource = SettingsLocalDataSource();
    final repository = SettingsRepositoryImpl(localDataSource);
    final getSettingsUseCase = GetSettingsUseCase(repository);
    final updateSettingUseCase = UpdateSettingUseCase(repository);

    return BlocProvider<SettingsBloc>(
      create: (context) => SettingsBloc(
        getSettingsUseCase: getSettingsUseCase,
        updateSettingUseCase: updateSettingUseCase,
      )..add(const LoadSettingsEvent()),
      child: const _SettingsView(),
    );
  }
}

class _SettingsView extends StatelessWidget {
  const _SettingsView();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColor.backgroundSecondary,
      appBar: SharedAppBar(
        title: Text(
          'Settings',
          style: AppTypography.bodyLarge.copyWith(
            color: AppColor.headingtext,
            fontWeight: FontWeight.w700,
          ),
        ),
        backgroundColor: AppColor.background,
        elevation: 0,
      ),
      body: BlocBuilder<SettingsBloc, SettingsState>(
        builder: (context, state) {
          if (state is SettingsLoadingState || state is SettingsInitialState) {
            return const Center(child: CircularProgressIndicator());
          }

          if (state is SettingsErrorState) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24.0),
                child: Text(
                  state.message,
                  style: AppTypography.bodyMedium.copyWith(
                    color: AppColor.textSecondary,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }

          if (state is SettingsLoadedState) {
            final s = state.settings;
            final bloc = context.read<SettingsBloc>();

            return ListView(
              padding: const EdgeInsets.fromLTRB(16.0, 8.0, 16.0, 32.0),
              children: [
                SettingsSectionCard(
                  title: 'General Settings',
                  // subtitle: 'Manage notification sounds and alert preferences',
                  children: [
                    SettingsSwitchTile(
                      icon: Icons.volume_up_outlined,
                      title: 'Notification Sound',
                      subtitle:
                          'Play sound effect for incoming notifications & alerts',
                      value: s.notificationSound,
                      onChanged: (v) => bloc.add(
                        UpdateSettingEvent(
                          key: SettingKey.notificationSound,
                          value: v,
                        ),
                      ),
                    ),
                    SettingsSwitchTile(
                      icon: Icons.assignment_outlined,
                      title: 'Requirement Alerts',
                      subtitle:
                          'Get notified when new requirement posts & leads are published',
                      value: s.requirementAlerts,
                      onChanged: (v) => bloc.add(
                        UpdateSettingEvent(
                          key: SettingKey.requirementAlerts,
                          value: v,
                        ),
                      ),
                    ),
                    SettingsSwitchTile(
                      icon: Icons.timeline_outlined,
                      title: 'Timeline Alerts',
                      subtitle:
                          'Receive notifications for network timeline posts & updates',
                      value: s.timelineAlerts,
                      onChanged: (v) => bloc.add(
                        UpdateSettingEvent(
                          key: SettingKey.timelineAlerts,
                          value: v,
                        ),
                      ),
                    ),
                    SettingsSwitchTile(
                      icon: Icons.chat_bubble_outline,
                      title: 'Chat Alerts',
                      subtitle:
                          'Get instant notifications for direct peer messages & replies',
                      value: s.chatAlerts,
                      onChanged: (v) => bloc.add(
                        UpdateSettingEvent(
                          key: SettingKey.chatAlerts,
                          value: v,
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 16.0),
                SettingsSectionCard(
                  title: 'App Update Settings',
                  // subtitle:
                  //     'Configure automatic app update downloads & network preferences',
                  children: [
                    SettingsSwitchTile(
                      icon: Icons.system_update_alt_outlined,
                      title: 'Auto-update Unity App',
                      subtitle:
                          'Automatically download latest feature patches in background',
                      value: s.autoUpdateApp,
                      onChanged: (v) => bloc.add(
                        UpdateSettingEvent(
                          key: SettingKey.autoUpdateApp,
                          value: v,
                        ),
                      ),
                    ),
                    SettingsSwitchTile(
                      icon: Icons.wifi_tethering_outlined,
                      title: 'Allow Updates Over Any Network',
                      subtitle:
                          'Use mobile data to download updates when Wi-Fi is unavailable',
                      value: s.autoUpdateApp
                          ? s.allowUpdatesOverAnyNetwork
                          : false,
                      onChanged: s.autoUpdateApp
                          ? (v) => bloc.add(
                              UpdateSettingEvent(
                                key: SettingKey.allowUpdatesOverAnyNetwork,
                                value: v,
                              ),
                            )
                          : null,
                    ),
                    SettingsSwitchTile(
                      icon: Icons.notifications_active_outlined,
                      title: 'Update Available Notifications',
                      subtitle:
                          'Get notified as soon as a new app update is ready to install',
                      value: s.notifyUpdateAvailable,
                      onChanged: (v) => bloc.add(
                        UpdateSettingEvent(
                          key: SettingKey.notifyUpdateAvailable,
                          value: v,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            );
          }

          return const SizedBox.shrink();
        },
      ),
    );
  }
}
