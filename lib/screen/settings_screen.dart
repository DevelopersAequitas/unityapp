import 'package:flutter/material.dart';
import 'package:unity/services/settings_preferences_service.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/shared_widgets/shared_app_bar.dart';

/// Settings screen:
/// - General Settings (notification sound, alerts)
/// - Privacy Settings (mobile number, email — profile visibility)
/// Permissions (camera, photos, notifications) are requested elsewhere in the app; not shown here.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _notificationSound = true;
  bool _requirementAlerts = true;
  bool _timelineAlerts = true;
  bool _chatAlerts = true;
  bool _mobileNumberPrivacy = false;
  bool _emailIdPrivacy = false;
  bool _autoUpdateApp = true;
  bool _allowUpdatesAnyNetwork = false;
  bool _notifyUpdateAvailable = true;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadAll();
  }

  Future<void> _loadAll() async {
    setState(() => _loading = true);
    _notificationSound =
        await SettingsPreferencesService.getNotificationSound();
    _requirementAlerts =
        await SettingsPreferencesService.getRequirementAlerts();
    _timelineAlerts = await SettingsPreferencesService.getTimelineAlerts();
    _chatAlerts = await SettingsPreferencesService.getChatAlerts();
    _mobileNumberPrivacy =
        await SettingsPreferencesService.getMobileNumberPrivacy();
    _emailIdPrivacy = await SettingsPreferencesService.getEmailIdPrivacy();
    _autoUpdateApp = await SettingsPreferencesService.getAutoUpdateApp();
    _allowUpdatesAnyNetwork =
        await SettingsPreferencesService.getAllowUpdatesOverAnyNetwork();
    _notifyUpdateAvailable =
        await SettingsPreferencesService.getNotifyUpdateAvailable();
    if (mounted) setState(() => _loading = false);
  }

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
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
              children: [
                _buildSectionCard(
                  title: 'GENERAL SETTINGS',
                  children: [
                    _buildSettingSwitch(
                      'Notification Sound',
                      _notificationSound,
                      (v) async {
                        setState(() => _notificationSound = v);
                        await SettingsPreferencesService.setNotificationSound(
                          v,
                        );
                      },
                    ),
                    _divider(),
                    _buildSettingSwitch(
                      'Requirement Alerts',
                      _requirementAlerts,
                      (v) async {
                        setState(() => _requirementAlerts = v);
                        await SettingsPreferencesService.setRequirementAlerts(
                          v,
                        );
                      },
                    ),
                    _divider(),
                    _buildSettingSwitch('Timeline Alerts', _timelineAlerts, (
                      v,
                    ) async {
                      setState(() => _timelineAlerts = v);
                      await SettingsPreferencesService.setTimelineAlerts(v);
                    }),
                    _divider(),
                    _buildSettingSwitch('Chat Alerts', _chatAlerts, (v) async {
                      setState(() => _chatAlerts = v);
                      await SettingsPreferencesService.setChatAlerts(v);
                    }),
                  ],
                ),
                const SizedBox(height: 16),
                _buildSectionCard(
                  title: 'PRIVACY SETTINGS',
                  children: [
                    _buildSettingSwitch(
                      'Hide mobile number from others',
                      _mobileNumberPrivacy,
                      (v) async {
                        setState(() => _mobileNumberPrivacy = v);
                        await SettingsPreferencesService.setMobileNumberPrivacy(
                          v,
                        );
                      },
                    ),
                    _divider(),
                    _buildSettingSwitch(
                      'Hide email ID from others',
                      _emailIdPrivacy,
                      (v) async {
                        setState(() => _emailIdPrivacy = v);
                        await SettingsPreferencesService.setEmailIdPrivacy(v);
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                _buildSectionCard(
                  title: 'APP UPDATE SETTINGS',
                  children: [
                    _buildSettingSwitch(
                      'Auto-update Unity App',
                      _autoUpdateApp,
                      (v) async {
                        setState(() {
                          _autoUpdateApp = v;
                          if (!v) {
                            _allowUpdatesAnyNetwork = false;
                          }
                        });
                        await SettingsPreferencesService.setAutoUpdateApp(v);
                        if (!v) {
                          await SettingsPreferencesService.setAllowUpdatesOverAnyNetwork(
                            false,
                          );
                        }
                      },
                      subtitle: 'Automatically download app updates.',
                    ),
                    _divider(),
                    _buildSettingSwitch(
                      'Allow updates over any network',
                      _autoUpdateApp ? _allowUpdatesAnyNetwork : false,
                      _autoUpdateApp
                          ? (v) async {
                              setState(() => _allowUpdatesAnyNetwork = v);
                              await SettingsPreferencesService
                                  .setAllowUpdatesOverAnyNetwork(v);
                            }
                          : null,
                      subtitle:
                          'Download updates using mobile data when Wi-Fi is not available.',
                    ),
                    _divider(),
                    _buildSettingSwitch(
                      'Unity update available',
                      _notifyUpdateAvailable,
                      (v) async {
                        setState(() => _notifyUpdateAvailable = v);
                        await SettingsPreferencesService.setNotifyUpdateAvailable(
                          v,
                        );
                      },
                      subtitle: 'Get notified when updates are available.',
                    ),
                  ],
                ),
              ],
            ),
    );
  }

  Widget _divider() => Divider(
    height: 1,
    indent: 16,
    endIndent: 16,
    color: AppColor.dividerLight,
  );

  Widget _buildSectionCard({
    required String title,
    String? subtitle,
    required List<Widget> children,
  }) {
    return Material(
      color: AppColor.background,
      borderRadius: BorderRadius.circular(12),
      elevation: 0,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: AppTypography.bodyMedium.copyWith(
                      fontWeight: FontWeight.w700,
                      color: AppColor.primary,
                      letterSpacing: 0.5,
                    ),
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: AppTypography.bodySmall.copyWith(
                        color: AppColor.textSecondary,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            ...children,
          ],
        ),
      ),
    );
  }

  Widget _buildSettingSwitch(
    String label,
    bool value,
    ValueChanged<bool>? onChanged, {
    String? subtitle,
  }) {
    final bool isEnabled = onChanged != null;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  label,
                  style: AppTypography.bodyMedium.copyWith(
                    color: isEnabled
                        ? AppColor.textPrimary
                        : AppColor.textSecondary.withValues(alpha: 0.5),
                    fontWeight: FontWeight.w500,
                  ),
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: AppTypography.bodySmall.copyWith(
                      color: isEnabled
                          ? AppColor.textSecondary
                          : AppColor.textSecondary.withValues(alpha: 0.5),
                      fontSize: 12,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 8),
          Switch(
            value: value,
            onChanged: onChanged,
            activeTrackColor: AppColor.primary.withValues(alpha: 0.5),
            activeThumbColor: AppColor.primary,
            materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
        ],
      ),
    );
  }
}
