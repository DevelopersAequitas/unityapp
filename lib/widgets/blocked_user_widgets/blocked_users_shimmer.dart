import 'package:flutter/material.dart';
import 'package:unity/widgets/shimmer_widget.dart';

class BlockedUsersShimmer extends StatelessWidget {
  const BlockedUsersShimmer({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: 5,
      itemBuilder: (context, index) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 8.0),
        child: Row(
          children: const [
            ShimmerContainer(width: 48, height: 48, borderRadius: 24),
            SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ShimmerContainer(width: 150, height: 16, borderRadius: 8),
                  SizedBox(height: 8),
                  ShimmerContainer(width: 100, height: 12, borderRadius: 6),
                ],
              ),
            ),
            ShimmerContainer(width: 80, height: 32, borderRadius: 8),
          ],
        ),
      ),
    );
  }
}
