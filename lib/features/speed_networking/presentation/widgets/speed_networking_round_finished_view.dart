import 'package:flutter/material.dart';
import '../../../../core/theme/app_color.dart';
import '../../../../core/widgets/primary_pill_button.dart';
import '../../domain/entities/peer_profile_entity.dart';
import '../../services/speed_networking_pip_service.dart';

class SpeedNetworkingRoundFinishedView extends StatelessWidget {
  final PeerProfileEntity? lastMetPeer;
  final int currentRound;
  final int totalRounds;
  final VoidCallback onFindNextMatch;
  final void Function(int durationMinutes) onTakeBreak;
  final VoidCallback onLeave;

  const SpeedNetworkingRoundFinishedView({
    super.key,
    required this.lastMetPeer,
    required this.currentRound,
    required this.totalRounds,
    required this.onFindNextMatch,
    required this.onTakeBreak,
    required this.onLeave,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surfaceColor = isDark ? const Color(0xFF1E2230) : AppColor.white;
    final borderColor = isDark
        ? const Color(0xFF2C3246)
        : const Color(0xFFE2E8F0);
    final textPrimary = isDark ? AppColor.white : AppColor.darkBackground;
    final textSecondary = isDark
        ? const Color(0xFF94A3B8)
        : const Color(0xFF64748B);

    final media = MediaQuery.sizeOf(context);
    final isMiniWindow =
        SpeedNetworkingPipService.instance.isInPip ||
        (media.height < 520 && media.width < 340);

    if (isMiniWindow) {
      // Clean, compact, perfectly-scaled mini view for Picture-in-Picture mode
      return Scaffold(
        backgroundColor: const Color(0xFF0F172A),
        body: Center(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: AppColor.primaryBlue.withValues(alpha: 0.15),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: AppColor.primaryBlue.withValues(alpha: 0.35),
                        width: 1.5,
                      ),
                    ),
                    child: const Center(
                      child: Icon(
                        Icons.check_circle_rounded,
                        color: AppColor.primaryBlue,
                        size: 24,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Round $currentRound Complete!',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                      letterSpacing: -0.2,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 3),
                  Text(
                    lastMetPeer != null && lastMetPeer!.name.isNotEmpty
                        ? 'Met with ${lastMetPeer!.name}'
                        : 'Great pitch!',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w400,
                      color: textSecondary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    height: 34,
                    child: ElevatedButton.icon(
                      onPressed: onFindNextMatch,
                      icon: const Icon(Icons.bolt_rounded, size: 14),
                      label: const Text(
                        'Next Peer',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColor.primaryPink,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(18),
                        ),
                        elevation: 0,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: isDark
          ? AppColor.darkBackground
          : const Color(0xFFF8FAFC),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // Celebration / Completion Icon Badge
                  Container(
                    width: 72,
                    height: 72,
                    decoration: BoxDecoration(
                      color: AppColor.primaryBlue.withValues(alpha: 0.12),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: AppColor.primaryBlue.withValues(alpha: 0.3),
                        width: 2,
                      ),
                    ),
                    child: const Center(
                      child: Icon(
                        Icons.handshake_rounded,
                        color: AppColor.primaryBlue,
                        size: 36,
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    'Round Complete!',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      color: textPrimary,
                      letterSpacing: -0.3,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    totalRounds > 0
                        ? 'You completed Round $currentRound of $totalRounds'
                        : 'Great pitch! Ready to meet your next peer?',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w400,
                      color: textSecondary,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 24),

                  // Preview of Peer Just Met
                  if (lastMetPeer != null && lastMetPeer!.name.isNotEmpty) ...[
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: surfaceColor,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: borderColor),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(
                              alpha: isDark ? 0.2 : 0.04,
                            ),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 26,
                            backgroundColor: AppColor.primaryBlue.withValues(
                              alpha: 0.15,
                            ),
                            backgroundImage: lastMetPeer!.avatarUrl.isNotEmpty
                                ? NetworkImage(lastMetPeer!.avatarUrl)
                                : null,
                            child: lastMetPeer!.avatarUrl.isEmpty
                                ? Text(
                                    lastMetPeer!.name.isNotEmpty
                                        ? lastMetPeer!.name[0].toUpperCase()
                                        : 'P',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: AppColor.primaryBlue,
                                      fontSize: 18,
                                    ),
                                  )
                                : null,
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  lastMetPeer!.name,
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w600,
                                    color: textPrimary,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                if (lastMetPeer!.designation.isNotEmpty ||
                                    lastMetPeer!.company.isNotEmpty) ...[
                                  const SizedBox(height: 2),
                                  Text(
                                    [
                                      if (lastMetPeer!.designation.isNotEmpty)
                                        lastMetPeer!.designation,
                                      if (lastMetPeer!.company.isNotEmpty)
                                        lastMetPeer!.company,
                                    ].join(' • '),
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: textSecondary,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 28),
                  ],

                  // Option 1: Find Next Peer
                  PrimaryPillButton(
                    label: 'Find Next Peer',
                    iconData: Icons.bolt_rounded,
                    height: 52,
                    onPressed: onFindNextMatch,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Instantly matches with any available peer or late joiner.',
                    style: TextStyle(fontSize: 12, color: textSecondary),
                  ),
                  const SizedBox(height: 22),

                  /* Commented out break flow for now
                  // Option 2: Take a Break
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: surfaceColor,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: borderColor),
                    ),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.coffee_rounded,
                                size: 20, color: Color(0xFFEAB308)),
                            const SizedBox(width: 8),
                            Text(
                              'Need a Breather?',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: textPrimary,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'You can pause for 5 or 10 minutes. If an unmatched peer seeks to connect, we\'ll notify you.',
                          style: TextStyle(
                            fontSize: 12,
                            color: textSecondary,
                            height: 1.3,
                          ),
                        ),
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: () => onTakeBreak(5),
                                icon: const Icon(Icons.timer_outlined, size: 16),
                                label: const Text('5 Min Break'),
                                style: OutlinedButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(vertical: 12),
                                  side: BorderSide(color: borderColor),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: () => onTakeBreak(10),
                                icon: const Icon(Icons.timer_outlined, size: 16),
                                label: const Text('10 Min Break'),
                                style: OutlinedButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(vertical: 12),
                                  side: BorderSide(color: borderColor),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  */

                  // Option 3: Leave Speed Networking
                  TextButton.icon(
                    onPressed: onLeave,
                    icon: const Icon(Icons.logout_rounded, size: 18),
                    label: const Text('Leave & View Summary'),
                    style: TextButton.styleFrom(
                      foregroundColor: textSecondary,
                      textStyle: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
