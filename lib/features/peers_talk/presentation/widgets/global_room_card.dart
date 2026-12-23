import 'package:flutter/material.dart';
import 'room_status_badge.dart';

import '../../../../core/theme/app_color.dart';

class GlobalRoomCard extends StatelessWidget {
  const GlobalRoomCard({
    super.key,
    required this.status,
    required this.live,
    required this.onTap,
    this.onJoin,
  });

  final String status;
  final bool live;
  final VoidCallback? onTap;
  final VoidCallback? onJoin;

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
            image: const DecorationImage(
              image: AssetImage('assets/images/open_mic_banner_background.png'),
              fit: BoxFit.cover,
            ),
          ),
          child: InkWell(
            onTap: onTap,
            child: LayoutBuilder(
              builder: (context, bounds) {
                final width = bounds.maxWidth;
                final textScale =
                    MediaQuery.textScalerOf(context).scale(12) / 12;
                final height = (width * (live ? .42 : .36) * textScale)
                    .clamp(live ? 156.0 : 124.0, 220.0)
                    .toDouble();
                final badge = RoomStatusBadge(
                  status,
                  live: live,
                  onGradient: true,
                );
                final copy = Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Open Mic',
                      style: text.headlineSmall?.copyWith(
                        color: AppColor.white,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Open for all Peers',
                      style: text.titleSmall?.copyWith(color: AppColor.white),
                    ),
                    const SizedBox(height: 6),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'Come share what’s happening.',
                        maxLines: 1,
                        softWrap: false,
                        style: text.bodySmall?.copyWith(
                          color: AppColor.white,
                          height: 1.1,
                        ),
                      ),
                    ),
                    if (live) ...[
                      const SizedBox(height: 9),
                      FilledButton(
                        onPressed: onJoin,
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColor.white,
                          foregroundColor: AppColor.primaryBlue,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 12,
                          ),
                          minimumSize: const Size(136, 48),
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(999),
                          ),
                          textStyle: text.titleSmall?.copyWith(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        child: const Text(
                          'Join Open Mic',
                          maxLines: 1,
                          softWrap: false,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ],
                );
                return SizedBox(
                  height: height,
                  child: Stack(
                    children: [
                      Positioned(top: 10, right: 10, child: badge),
                      Align(
                        alignment: Alignment.topLeft,
                        child: Padding(
                          padding: const EdgeInsets.only(
                            left: 16,
                            top: 12,
                            right: 8,
                          ),
                          child: ConstrainedBox(
                            constraints: BoxConstraints(maxWidth: width * .5),
                            child: copy,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
