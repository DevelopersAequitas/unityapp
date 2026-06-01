import 'package:flutter/material.dart';

import 'package:unity/shared_widgets/shared_app_bar.dart';

BoxDecoration get profileSettingsGradientDecoration => const BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFFEDE8F5), Color(0xFFF7F2FB), Color(0xFFFFF8F1)],
        stops: [0.0, 0.42, 1.0],
      ),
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
