import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import '../../domain/entities/circle_details_entity.dart';

class CircleStickyCTA extends StatelessWidget {
  final CircleDetailsEntity circle;
  final bool hasPendingRequest;
  final VoidCallback onJoinTap;

  const CircleStickyCTA({
    super.key,
    required this.circle,
    required this.hasPendingRequest,
    required this.onJoinTap,
  });

  @override
  Widget build(BuildContext context) {
    final bool isJoined = circle.isJoined;
    final String label = isJoined
        ? 'Joined'
        : (hasPendingRequest ? 'Request Sent' : 'Request to Join');

    return Container(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.9),
        border: Border(top: BorderSide(color: AppColor.cardBorder)),
      ),
      child: ElevatedButton(
        onPressed: (isJoined || hasPendingRequest) ? null : onJoinTap,
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColor.primary,
          disabledBackgroundColor: hasPendingRequest
              ? Colors.white.withValues(alpha: 0.9)
              : (isJoined
                    ? AppColor.borderDark.withValues(alpha: 0.4)
                    : AppColor.textDisabled),
          minimumSize: const Size(double.infinity, 54),
          side: hasPendingRequest
              ? const BorderSide(color: AppColor.primary, width: 1.5)
              : null,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        child: Text(
          label,
          style: AppTypography.titleSmall.copyWith(
            fontSize: 16,
            color: hasPendingRequest
                ? AppColor.primary
                : (isJoined ? AppColor.textPrimary : AppColor.textDisabled),
          ),
        ),
      ),
    );
  }
}
