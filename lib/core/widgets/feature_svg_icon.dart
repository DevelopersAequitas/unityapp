import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// Displays one of the existing feature SVGs from assets/icons-svg.
class FeatureSvgIcon extends StatelessWidget {
  final String assetName;
  final double size;

  const FeatureSvgIcon({super.key, required this.assetName, this.size = 20});

  @override
  Widget build(BuildContext context) => SvgPicture.asset(
    'assets/icons-svg/$assetName.svg',
    width: size,
    height: size,
    fit: BoxFit.contain,
  );
}
