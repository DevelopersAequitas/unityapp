import 'package:flutter/material.dart';
import 'join_circle_inner_tab_bar.dart';
import 'join_circle_list.dart';

/// Renders the "Join a Circle" tab content with two inner sub-tabs:
///   • Industry Specific
///   • Interest Specific
class JoinCircleTabView extends StatefulWidget {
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
  State<JoinCircleTabView> createState() => _JoinCircleTabViewState();
}

class _JoinCircleTabViewState extends State<JoinCircleTabView>
    with SingleTickerProviderStateMixin {
  late TabController _innerTabController;

  @override
  void initState() {
    super.initState();
    _innerTabController = TabController(length: 2, vsync: this);
    _innerTabController.addListener(() {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _innerTabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // ── Inner segmented tab bar ──────────────────────────────────────
        JoinCircleInnerTabBar(
          tabController: _innerTabController,
          scaleFor: widget.scaleFor,
          horizontalPadding: widget.horizontalPadding,
        ),
        // ── Tab content ──────────────────────────────────────────────────
        Expanded(
          child: TabBarView(
            controller: _innerTabController,
            children: [
              JoinCircleList(
                scaleFor: widget.scaleFor,
                horizontalPadding: widget.horizontalPadding,
                verticalPadding: widget.verticalPadding,
                searchController: widget.searchController,
                filterType: JoinCircleFilterType.industry,
              ),
              JoinCircleList(
                scaleFor: widget.scaleFor,
                horizontalPadding: widget.horizontalPadding,
                verticalPadding: widget.verticalPadding,
                searchController: widget.searchController,
                filterType: JoinCircleFilterType.interest,
              ),
            ],
          ),
        ),
      ],
    );
  }
}
