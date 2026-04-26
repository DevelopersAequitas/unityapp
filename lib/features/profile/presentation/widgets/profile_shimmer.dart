import 'package:flutter/material.dart';
import 'package:unity/widgets/shimmer_widget.dart';

class ProfileShimmer extends StatelessWidget {
  final double Function(double) scaleFor;

  const ProfileShimmer({super.key, required this.scaleFor});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Shimmer
          ShimmerContainer(
            width: double.infinity,
            height: scaleFor(120),
          ),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: scaleFor(20)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(height: scaleFor(16)),
                // Avatar Shimmer
                Transform.translate(
                  offset: Offset(0, scaleFor(-40)),
                  child: ShimmerContainer(
                    width: scaleFor(80),
                    height: scaleFor(80),
                  ),
                ),
                // Name & Subtitle
                ShimmerContainer(width: scaleFor(200), height: scaleFor(24)),
                SizedBox(height: scaleFor(8)),
                ShimmerContainer(width: scaleFor(150), height: scaleFor(16)),
                SizedBox(height: scaleFor(32)),
                // Stats
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: List.generate(3, (index) => 
                    ShimmerContainer(width: scaleFor(80), height: scaleFor(60)),
                  ),
                ),
                SizedBox(height: scaleFor(32)),
                // Sections
                ShimmerContainer(width: double.infinity, height: scaleFor(80)),
                SizedBox(height: scaleFor(16)),
                ShimmerContainer(width: double.infinity, height: scaleFor(50)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
