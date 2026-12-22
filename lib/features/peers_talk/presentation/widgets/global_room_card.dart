import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'room_status_badge.dart';

import '../../../../core/theme/app_color.dart';

class GlobalRoomCard extends StatelessWidget {
  const GlobalRoomCard({
    super.key,
    required this.status,
    required this.live,
    required this.onTap,
  });

  final String status;
  final bool live;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        borderRadius: BorderRadius.circular(16),
        clipBehavior: Clip.antiAlias,
        child: Ink(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
              colors: [
                AppColor.primaryBlue,
                AppColor.creativeHeadlineGradient.colors[1],
                AppColor.primaryPink,
              ],
            ),
          ),
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
              child: LayoutBuilder(
                builder: (context, bounds) {
                  final width = bounds.maxWidth;
                  final artWidth = (width * .32).clamp(0.0, 148.0);
                  final scale = MediaQuery.textScalerOf(context).scale(12) / 12;
                  final compact =
                      width < 268 || width < 268 * scale || status.length > 16;
                  final badge = RoomStatusBadge(
                    status,
                    live: live,
                    onGradient: true,
                  );
                  final copy = Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Global Room',
                        style: text.headlineSmall?.copyWith(
                          color: AppColor.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Open to all Peers',
                        style: text.titleMedium?.copyWith(
                          color: AppColor.white,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Share business ideas with Peers.',
                        style: text.bodySmall?.copyWith(color: AppColor.white),
                      ),
                    ],
                  );
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      if (compact) ...[badge, const SizedBox(height: 8)],
                      Row(
                        children: [
                          Expanded(child: copy),
                          const SizedBox(width: 8),
                          ConstrainedBox(
                            constraints: BoxConstraints(
                              minWidth: artWidth,
                              maxWidth: compact ? artWidth : width * .48,
                            ),
                            child: Column(
                              children: [
                                if (!compact) ...[
                                  badge,
                                  const SizedBox(height: 8),
                                ],
                                SvgPicture.asset(
                                  'assets/icons-svg/discussion_network.svg',
                                  width: artWidth,
                                  height: artWidth * .7,
                                  excludeFromSemantics: true,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}
