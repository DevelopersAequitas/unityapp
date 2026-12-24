import 'package:flutter/material.dart';
import 'join_open_mic_button.dart';
import 'room_status_badge.dart';

import '../../../../core/theme/app_color.dart';

class GlobalRoomCard extends StatelessWidget {
  const GlobalRoomCard({
    super.key,
    required this.status,
    required this.live,
    required this.onTap,
    this.onJoin,
    bool? joinable,
    this.peopleCount = 0,
  }) : joinable = joinable ?? live;

  final String status;
  final bool live;

  /// Open Mic can be joined before anyone is in it.
  final bool joinable;
  final int peopleCount;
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
              // The original is far wider than any phone, which made it slow
              // to appear.
              image: ResizeImage(
                AssetImage('assets/images/open_mic_banner_background.png'),
                width: 1440,
              ),
              fit: BoxFit.cover,
            ),
            color: AppColor.primaryBlue,
          ),
          child: InkWell(
            onTap: onTap,
            child: LayoutBuilder(
              builder: (context, bounds) {
                final width = bounds.maxWidth;
                final textScale =
                    MediaQuery.textScalerOf(context).scale(12) / 12;
                final height = (width * (joinable ? .42 : .36) * textScale)
                    .clamp(joinable ? 156.0 : 124.0, 220.0)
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
                    const SizedBox(height: 4),
                    Text(switch (peopleCount) {
                      0 => 'Open to all Peers',
                      1 => '1 Peer here now',
                      _ => '$peopleCount Peers here now',
                    }, style: text.titleSmall?.copyWith(color: AppColor.white)),
                    const SizedBox(height: 4),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'Drop in, say hi and meet a new Peer.',
                        maxLines: 1,
                        softWrap: false,
                        style: text.bodySmall?.copyWith(
                          color: AppColor.white,
                          height: 1.1,
                        ),
                      ),
                    ),
                    if (joinable) ...[
                      const SizedBox(height: 8),
                      JoinOpenMicButton(onJoin),
                    ],
                  ],
                );
                return SizedBox(
                  height: height,
                  child: Stack(
                    children: [
                      Positioned(top: 12, right: 12, child: badge),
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
