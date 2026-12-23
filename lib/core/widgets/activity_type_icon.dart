import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

class ActivityTypeIcon extends StatelessWidget {
  final String type;
  final double size;
  const ActivityTypeIcon(this.type, {super.key, this.size = 24});

  @override
  Widget build(BuildContext context) {
    final asset = switch (type) {
      'p2p_meeting' ||
      'business_deal' ||
      'testimonial' ||
      'referral' ||
      'coins_stack' ||
      'register_visitor' => type,
      'speed_networking' || 'speed_collaboration' => 'speed_networking',
      _ => 'life_impact',
    };
    if (type == 'admin_adjustment') {
      return const Icon(Icons.tune_outlined, size: 20);
    }
    return Center(
      widthFactor: 1,
      heightFactor: 1,
      child: SvgPicture.asset(
        'assets/icons-svg/${asset}_2d.svg',
        width: size,
        height: size,
      ),
    );
  }
}
