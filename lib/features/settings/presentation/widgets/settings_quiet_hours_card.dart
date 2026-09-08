import 'package:flutter/material.dart';
import 'package:iconsax/iconsax.dart';
import 'package:unity/features/settings/domain/entities/app_settings.dart';
import 'package:unity/features/settings/presentation/widgets/settings_quiet_hours_time_chip.dart';
import 'package:unity/features/settings/presentation/widgets/settings_section_card.dart';
import 'package:unity/features/settings/presentation/widgets/settings_switch_tile.dart';

/// Card widget for managing Quiet Hours (Do Not Disturb) settings.
class SettingsQuietHoursCard extends StatelessWidget {
  final AppSettings settings;
  final void Function(String? start, String? end) onUpdateQuietHours;

  const SettingsQuietHoursCard({
    super.key,
    required this.settings,
    required this.onUpdateQuietHours,
  });

  bool get _isEnabled =>
      settings.quietHoursStart != null && settings.quietHoursEnd != null;

  @override
  Widget build(BuildContext context) {
    return SettingsSectionCard(
      title: 'Quiet Hours (Do Not Disturb)',
      subtitle: 'Automatically mute notifications during scheduled sleep hours',
      children: [
        SettingsSwitchTile(
          icon: Iconsax.moon,
          title: 'Enable Quiet Hours',
          subtitle: _isEnabled
              ? 'Active — notifications will be muted during set times'
              : 'Disabled — receive notifications at all times',
          value: _isEnabled,
          onChanged: (val) {
            if (val) {
              onUpdateQuietHours('22:00', '07:00');
            } else {
              onUpdateQuietHours(null, null);
            }
          },
        ),
        if (_isEnabled)
          Container(
            padding: const EdgeInsets.fromLTRB(16.0, 4.0, 16.0, 14.0),
            child: Row(
              children: [
                Expanded(
                  child: SettingsQuietHoursTimeChip(
                    label: 'From (Start)',
                    timeString: settings.quietHoursStart ?? '22:00',
                    onTimeSelected: (start) {
                      onUpdateQuietHours(
                        start,
                        settings.quietHoursEnd ?? '07:00',
                      );
                    },
                  ),
                ),
                const SizedBox(width: 12.0),
                Expanded(
                  child: SettingsQuietHoursTimeChip(
                    label: 'To (End)',
                    timeString: settings.quietHoursEnd ?? '07:00',
                    onTimeSelected: (end) {
                      onUpdateQuietHours(
                        settings.quietHoursStart ?? '22:00',
                        end,
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
