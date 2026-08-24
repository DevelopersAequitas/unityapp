import 'package:flutter/material.dart';
import 'package:iconsax/iconsax.dart';
import 'package:unity/features/maintenance/data/models/maintenance_model.dart';
import 'package:unity/features/maintenance/domain/entities/maintenance_entity.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:url_launcher/url_launcher.dart';

/// ScheduledMaintenanceDialog - Modal popup dialog displaying full scheduled maintenance info
class ScheduledMaintenanceDialog extends StatelessWidget {
  final MaintenanceEntity entity;

  const ScheduledMaintenanceDialog({
    super.key,
    required this.entity,
  });

  static Future<void> show(BuildContext context, MaintenanceEntity entity) {
    return showDialog(
      context: context,
      barrierDismissible: true,
      builder: (_) => ScheduledMaintenanceDialog(entity: entity),
    );
  }

  Future<void> _contactSupport(String email) async {
    final uri = Uri.parse(
      'mailto:$email?subject=Peers%20Global%20Maintenance%20Inquiry',
    );
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    }
  }

  @override
  Widget build(BuildContext context) {
    final supportEmail = entity.supportEmail ?? 'support@peersunity.com';
    String timeWindow = '';
    String durationText = '';

    if (entity is MaintenanceModel) {
      final model = entity as MaintenanceModel;
      timeWindow = model.formattedTimeWindow;
      durationText = model.formattedDuration;
    } else if (entity.startTime != null) {
      timeWindow =
          '${entity.startTime!.hour.toString().padLeft(2, '0')}:${entity.startTime!.minute.toString().padLeft(2, '0')}';
      if (entity.expectedDurationMinutes != null &&
          entity.expectedDurationMinutes! > 0) {
        durationText = '${entity.expectedDurationMinutes} minutes';
      }
    }

    if (durationText.isEmpty &&
        entity.expectedDurationMinutes != null &&
        entity.expectedDurationMinutes! > 0) {
      durationText = '${entity.expectedDurationMinutes} minutes';
    }

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      backgroundColor: Colors.white,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: Padding(
        padding: const EdgeInsets.all(22.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // Top Badge Icon
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFFFEF3C7),
                shape: BoxShape.circle,
                border: Border.all(
                  color: const Color(0xFFFDE68A),
                  width: 2,
                ),
              ),
              child: const Icon(
                Iconsax.timer_1,
                size: 32,
                color: Color(0xFFD97706),
              ),
            ),
            const SizedBox(height: 16),

            // Title
            Text(
              entity.title.isNotEmpty
                  ? entity.title
                  : "We’re under maintenance",
              style: AppTypography.title.copyWith(
                fontSize: 19,
                fontWeight: FontWeight.w800,
                color: const Color(0xFF1E293B),
                letterSpacing: -0.2,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),

            // Message
            Text(
              entity.message.isNotEmpty
                  ? entity.message
                  : "We’re making a few improvements to the platform. The app will be back shortly. Thanks for waiting with us ❤️",
              style: AppTypography.body.copyWith(
                fontSize: 13.5,
                color: const Color(0xFF64748B),
                height: 1.45,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 18),

            // Info Card Details Box
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: const Color(0xFFE2E8F0),
                  width: 1,
                ),
              ),
              child: Column(
                children: [
                  if (timeWindow.isNotEmpty) ...[
                    _buildInfoRow(
                      icon: Iconsax.calendar_1,
                      label: 'Window',
                      value: timeWindow,
                    ),
                  ],
                  if (durationText.isNotEmpty) ...[
                    if (timeWindow.isNotEmpty) const Divider(height: 16),
                    _buildInfoRow(
                      icon: Iconsax.clock,
                      label: 'Duration',
                      value: durationText,
                    ),
                  ],
                  const Divider(height: 16),
                  _buildInfoRow(
                    icon: Icons.support_agent_rounded,
                    label: 'Support',
                    value: supportEmail,
                    isLink: true,
                    onTap: () => _contactSupport(supportEmail),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Action Button
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => Navigator.of(context).pop(),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColor.primary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(100),
                  ),
                  elevation: 0,
                ),
                child: const Text(
                  'Got It',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow({
    required IconData icon,
    required String label,
    required String value,
    bool isLink = false,
    VoidCallback? onTap,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Icon(icon, size: 16, color: const Color(0xFF64748B)),
        const SizedBox(width: 8),
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: Color(0xFF94A3B8),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: GestureDetector(
            onTap: isLink ? onTap : null,
            child: Text(
              value,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: isLink ? AppColor.primary : const Color(0xFF1E293B),
                decoration: isLink ? TextDecoration.underline : null,
              ),
              textAlign: TextAlign.end,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ),
      ],
    );
  }
}
