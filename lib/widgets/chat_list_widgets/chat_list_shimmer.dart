import 'package:flutter/material.dart';
import 'package:unity/widgets/shimmer_widget.dart';

class ChatListShimmer extends StatelessWidget {
  const ChatListShimmer({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      padding: const EdgeInsets.symmetric(vertical: 8),
      itemCount: 8,
      itemBuilder: (context, index) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            const ShimmerContainer(width: 56, height: 56, borderRadius: 28),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: const [
                  ShimmerContainer(width: 120, height: 16, borderRadius: 8),
                  SizedBox(height: 8),
                  ShimmerContainer(width: 200, height: 12, borderRadius: 6),
                ],
              ),
            ),
            const ShimmerContainer(width: 40, height: 12, borderRadius: 6),
          ],
        ),
      ),
    );
  }
}
