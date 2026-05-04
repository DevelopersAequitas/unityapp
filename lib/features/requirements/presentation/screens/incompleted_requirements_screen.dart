import 'package:flutter/material.dart';
import 'package:unity/shared_widgets/shared_app_bar.dart';
import 'package:unity/theme/color/app_color.dart';
import '../widgets/latest_requirements_widget.dart';

class IncompletedRequirementsScreen extends StatelessWidget {
  const IncompletedRequirementsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColor.backgroundLight,
      appBar: SharedAppBar(title: const Text('Open Requirements')),
      body: const SingleChildScrollView(
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: LatestRequirementsWidget(),
        ),
      ),
    );
  }
}
