import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/features/settings/domain/entities/app_settings.dart';
import 'package:unity/features/settings/domain/usecases/update_setting_usecase.dart';
import 'package:unity/features/settings/presentation/bloc/settings_bloc.dart';
import 'package:unity/features/settings/presentation/bloc/settings_event.dart';
import 'package:unity/features/settings/presentation/widgets/settings_section_card.dart';
import 'package:unity/features/settings/presentation/widgets/settings_switch_tile.dart';

/// Card widget for app update downloads & network preferences.
class SettingsAppUpdatesCard extends StatelessWidget {
  final AppSettings settings;

  const SettingsAppUpdatesCard({
    super.key,
    required this.settings,
  });

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<SettingsBloc>();

    return SettingsSectionCard(
      title: 'App Update Settings',
      subtitle: 'Configure automatic app update downloads & network preferences',
      children: [
        SettingsSwitchTile(
          icon: Icons.system_update_alt_outlined,
          title: 'Auto-update Unity App',
          subtitle: 'Automatically download latest feature patches in background',
          value: settings.autoUpdateApp,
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
          subtitle: 'Use mobile data to download updates when Wi-Fi is unavailable',
          value: settings.autoUpdateApp ? settings.allowUpdatesOverAnyNetwork : false,
          onChanged: settings.autoUpdateApp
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
          subtitle: 'Get notified as soon as a new app update is ready to install',
          value: settings.notifyUpdateAvailable,
          onChanged: (v) => bloc.add(
            UpdateSettingEvent(
              key: SettingKey.notifyUpdateAvailable,
              value: v,
            ),
          ),
        ),
      ],
    );
  }
}
