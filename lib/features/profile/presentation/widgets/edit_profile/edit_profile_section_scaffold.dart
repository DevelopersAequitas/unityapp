import 'package:flutter/material.dart';

import 'package:unity/shared_widgets/shared_app_bar.dart';

import 'package:unity/theme/color/app_color.dart';

BoxDecoration get profileSettingsGradientDecoration => const BoxDecoration(
      gradient: AppColor.screenGradient,
    );

class EditProfileSectionScaffold extends StatelessWidget {
  final String title;
  final Widget child;
  final Widget bottomBar;

  const EditProfileSectionScaffold({
    super.key,
    required this.title,
    required this.child,
    required this.bottomBar,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: profileSettingsGradientDecoration,
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SharedAppBar(titleText: title),
              Expanded(child: child),
              bottomBar,
            ],
          ),
        ),
      ),
    );
  }
}
