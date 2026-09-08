import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/features/settings/domain/entities/app_settings.dart';
import 'package:unity/features/settings/domain/usecases/update_setting_usecase.dart';
import 'package:unity/features/settings/presentation/bloc/settings_bloc.dart';
import 'package:unity/features/settings/presentation/bloc/settings_event.dart';
import 'package:unity/features/settings/presentation/widgets/settings_section_card.dart';
import 'package:unity/features/settings/presentation/widgets/settings_switch_tile.dart';

/// Card widget for managing notification categories & alert types.
class SettingsNotificationCategoriesCard extends StatelessWidget {
  final AppSettings settings;

  const SettingsNotificationCategoriesCard({
    super.key,
    required this.settings,
  });

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<SettingsBloc>();
    final isPushActive = settings.pushEnabled;

    return SettingsSectionCard(
      title: 'Alert Categories',
      subtitle: 'Customize which specific activities you want alerts for',
      children: [
        SettingsSwitchTile(
          icon: Icons.chat_bubble_outline_rounded,
          title: 'Chat & Direct Messages',
          subtitle: 'Alerts for one-on-one peer chats, replies & messages',
          value: isPushActive ? settings.chatEnabled : false,
          onChanged: isPushActive
              ? (v) => bloc.add(
                    UpdateSettingEvent(
                      key: SettingKey.chatEnabled,
                      value: v,
                    ),
                  )
              : null,
        ),
        SettingsSwitchTile(
          icon: Icons.hub_outlined,
          title: 'Circles & Chapter Updates',
          subtitle: 'Notifications for circle activities, discussions & join requests',
          value: isPushActive ? settings.circleEnabled : false,
          onChanged: isPushActive
              ? (v) => bloc.add(
                    UpdateSettingEvent(
                      key: SettingKey.circleEnabled,
                      value: v,
                    ),
                  )
              : null,
        ),
        SettingsSwitchTile(
          icon: Icons.handshake_outlined,
          title: 'Business Deals & Referrals',
          subtitle: 'Alerts for incoming referrals, testimonials & business deals',
          value: isPushActive ? settings.businessEnabled : false,
          onChanged: isPushActive
              ? (v) => bloc.add(
                    UpdateSettingEvent(
                      key: SettingKey.businessEnabled,
                      value: v,
                    ),
                  )
              : null,
        ),
        SettingsSwitchTile(
          icon: Icons.event_available_outlined,
          title: 'Events & Meetups',
          subtitle: 'Reminders and updates for upcoming networking events & passes',
          value: isPushActive ? settings.eventEnabled : false,
          onChanged: isPushActive
              ? (v) => bloc.add(
                    UpdateSettingEvent(
                      key: SettingKey.eventEnabled,
                      value: v,
                    ),
                  )
              : null,
        ),
        SettingsSwitchTile(
          icon: Icons.campaign_outlined,
          title: 'Announcements & Spotlights',
          subtitle: 'Community updates, member spotlights & feature announcements',
          value: isPushActive ? settings.campaignEnabled : false,
          onChanged: isPushActive
              ? (v) => bloc.add(
                    UpdateSettingEvent(
                      key: SettingKey.campaignEnabled,
                      value: v,
                    ),
                  )
              : null,
        ),
      ],
    );
  }
}
