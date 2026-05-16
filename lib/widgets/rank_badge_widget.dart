import 'package:flutter/material.dart';
// import 'package:unity/utils/rank_utils.dart';

class RankBadgeWidget extends StatelessWidget {
  final dynamic rank;
  final double size;
  final double padding;

  const RankBadgeWidget({
    super.key,
    this.rank,
    this.size = 32.0,
    this.padding = 4.0,
  });

  @override
  Widget build(BuildContext context) {
    return const SizedBox.shrink(); // Temporarily hidden for next update
/*
    if (rank == null || rank.toString().isEmpty) {
      return const SizedBox.shrink();
    }
*/

    // final assetPath = RankUtils.getRankAsset(rank);
    // final rankName = RankUtils.getRankName(rank) ?? rank.toString();

    // Widget badge;
    // if (assetPath == null) {
    //   // Fallback design if asset is missing but rank exists
    //   badge = Container(
    //     padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
    //     decoration: BoxDecoration(
    //       color: Colors.grey.shade100,
    //       borderRadius: BorderRadius.circular(12),
    //       border: Border.all(color: Colors.grey.shade300, width: 0.5),
    //     ),
    //     child: Text(
    //       rankName.substring(0, 1).toUpperCase(),
    //       style: TextStyle(
    //         fontSize: size * 0.45,
    //         fontWeight: FontWeight.bold,
    //         color: Colors.grey.shade700,
    //       ),
    //     ),
    //   );
    // } else {
    //   badge = Image.asset(
    //     assetPath,
    //     width: size,
    //     height: size,
    //     fit: BoxFit.contain,
    //   );
    // }

    // return Padding(
    //   padding: EdgeInsets.only(left: padding),
    //   child: Tooltip(
    //     message: rankName,
    //     child: Align(
    //       alignment: Alignment.center,
    //       heightFactor: 1.0,
    //       child: badge,
    //     ),
    //   ),
    // );
  }
}
