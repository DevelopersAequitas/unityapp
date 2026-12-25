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
              // Colours only, so it can stretch to any shape. The Peers are a
              // picture of their own, which is never cut.
              image: AssetImage('assets/images/open_mic_background.webp'),
              fit: BoxFit.fill,
              filterQuality: FilterQuality.medium,
            ),
            color: AppColor.primaryBlue,
          ),
          child: InkWell(
            onTap: onTap,
            child: LayoutBuilder(
              builder: (context, bounds) {
                final width = bounds.maxWidth;
                final peopleWidth = (width * .5).clamp(0.0, 360.0);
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
                      style: text.titleLarge?.copyWith(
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
                    if (joinable) ...[
                      const SizedBox(height: 8),
                      JoinOpenMicButton(onJoin),
                    ],
                  ],
                );
                // Grows with the text, so nothing is cut at large text sizes.
                return ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 96),
                  child: Stack(
                    children: [
                      Positioned(
                        right: 0,
                        bottom: 0,
                        width: peopleWidth,
                        child: Image.asset(
                          'assets/images/open_mic_people.webp',
                          fit: BoxFit.fitWidth,
                          excludeFromSemantics: true,
                          cacheWidth:
                              (peopleWidth *
                                      MediaQuery.devicePixelRatioOf(context))
                                  .round(),
                        ),
                      ),
                      Positioned(top: 12, right: 12, child: badge),
                      Align(
                        alignment: Alignment.topLeft,
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
                          child: ConstrainedBox(
                            constraints: BoxConstraints(maxWidth: width * .48),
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
