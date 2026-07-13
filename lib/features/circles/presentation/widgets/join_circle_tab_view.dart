import 'package:flutter/material.dart';
import 'join_circle_list.dart';

/// Renders the "Join a Circle" tab content showing Industry Specific and Interest Specific categories in one page.
class JoinCircleTabView extends StatelessWidget {
  final double Function(double) scaleFor;
  final double horizontalPadding;
  final double verticalPadding;
  final TextEditingController searchController;

  const JoinCircleTabView({
    super.key,
    required this.scaleFor,
    required this.horizontalPadding,
    required this.verticalPadding,
    required this.searchController,
  });

  @override
  Widget build(BuildContext context) {
    return JoinCircleList(
      scaleFor: scaleFor,
      horizontalPadding: horizontalPadding,
      verticalPadding: verticalPadding,
      searchController: searchController,
    );
  }
}
