import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/features/settings/domain/entities/app_settings.dart';
import 'package:unity/features/settings/domain/usecases/update_setting_usecase.dart';
import 'package:unity/features/settings/presentation/bloc/settings_bloc.dart';
import 'package:unity/features/settings/presentation/bloc/settings_event.dart';
import 'package:unity/features/settings/presentation/widgets/settings_section_card.dart';
import 'package:unity/features/settings/presentation/widgets/settings_switch_tile.dart';

/// Card widget for managing primary notification delivery channels.
class SettingsNotificationChannelsCard extends StatelessWidget {
  final AppSettings settings;

  const SettingsNotificationChannelsCard({
    super.key,
    required this.settings,
  });

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<SettingsBloc>();

    return SettingsSectionCard(
      title: 'Notification Channels',
      subtitle: 'Manage how and where you receive network notifications',
      children: [
        SettingsSwitchTile(
          icon: Icons.notifications_active_outlined,
          title: 'Push Notifications',
          subtitle: 'Receive instant push notifications on your device',
          value: settings.pushEnabled,
          onChanged: (v) => bloc.add(
            UpdateSettingEvent(
              key: SettingKey.pushEnabled,
              value: v,
            ),
          ),
        ),
        SettingsSwitchTile(
          icon: Icons.mail_outline_rounded,
          title: 'Email Notifications',
          subtitle: 'Receive important account, event & deal digests via email',
          value: settings.emailEnabled,
          onChanged: (v) => bloc.add(
            UpdateSettingEvent(
              key: SettingKey.emailEnabled,
              value: v,
            ),
          ),
        ),
        SettingsSwitchTile(
          icon: Icons.volume_up_outlined,
          title: 'Notification Sound',
          subtitle: 'Play sound effect when in-app alerts and notifications arrive',
          value: settings.notificationSound,
          onChanged: (v) => bloc.add(
            UpdateSettingEvent(
              key: SettingKey.notificationSound,
              value: v,
            ),
          ),
        ),
      ],
    );
  }
}
