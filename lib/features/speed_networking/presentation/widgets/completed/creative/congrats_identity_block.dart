import 'package:flutter/material.dart';
import '../../../../../../core/theme/app_color.dart';
import 'congrats_text.dart';

/// Name, company and category written into the template's blank band.
/// Each line shrinks to fit rather than wrapping or overflowing.
class CongratsIdentityBlock extends StatelessWidget {
  final String name;
  final String? company;
  final String? category;

  const CongratsIdentityBlock({
    super.key,
    required this.name,
    this.company,
    this.category,
  });

  static Widget _line(Widget text) =>
      FittedBox(fit: BoxFit.scaleDown, child: text);

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _line(Text(name.toUpperCase(), maxLines: 1, style: CongratsText.name)),
        if ((company ?? '').isNotEmpty)
          _line(Text(company!, maxLines: 1, style: CongratsText.company)),
        if ((category ?? '').isNotEmpty)
          _line(
            ShaderMask(
              blendMode: BlendMode.srcIn,
              shaderCallback: AppColor.creativeHeadlineGradient.createShader,
              // Right padding keeps the italic overhang inside the mask.
              child: Padding(
                padding: const EdgeInsets.only(right: 3),
                child: Text(category!, maxLines: 1, style: CongratsText.category),
              ),
            ),
          ),
      ],
    );
  }
}
