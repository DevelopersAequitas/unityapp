import 'package:flutter/material.dart';
import 'package:unity/widgets/shimmer_widget.dart';

class InvoiceDetailShimmer extends StatelessWidget {
  const InvoiceDetailShimmer({super.key});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: const [
          ShimmerContainer(width: double.infinity, height: 160, borderRadius: 16),
          SizedBox(height: 20),
          ShimmerContainer(width: double.infinity, height: 200, borderRadius: 16),
          SizedBox(height: 20),
          ShimmerContainer(width: double.infinity, height: 150, borderRadius: 16),
        ],
      ),
    );
  }
}
