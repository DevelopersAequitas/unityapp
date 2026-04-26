import 'package:flutter/material.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/theme/color/app_color.dart';

class ExpandableText extends StatefulWidget {
  final String text;
  final int expandedLines;
  final TextStyle? style;
  final TextAlign? textAlign;
  final double? scaleFactorForButton;

  const ExpandableText(
    this.text, {
    super.key,
    this.expandedLines = 2,
    this.style,
    this.textAlign,
    this.scaleFactorForButton,
  });

  @override
  State<ExpandableText> createState() => _ExpandableTextState();
}

class _ExpandableTextState extends State<ExpandableText> {
  bool _isExpanded = false;
  bool _hasMoreText = false;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            // Create a text painter to measure if text will overflow
            final textPainter = TextPainter(
              text: TextSpan(
                text: widget.text,
                style:
                    widget.style ??
                    AppTypography.body.withColor(Colors.black87),
              ),
              maxLines: widget.expandedLines,
              textDirection: TextDirection.ltr,
            );

            textPainter.layout(maxWidth: constraints.maxWidth);

            // Check if text is truncated (didExceedMaxLines)
            _hasMoreText = textPainter.didExceedMaxLines;

            return Text(
              widget.text,
              maxLines: _isExpanded ? null : widget.expandedLines,
              overflow: _isExpanded
                  ? TextOverflow.visible
                  : TextOverflow.ellipsis,
              style:
                  widget.style ?? AppTypography.body.withColor(Colors.black87),
              textAlign: widget.textAlign,
            );
          },
        ),
        if (_hasMoreText)
          Padding(
            padding: const EdgeInsets.only(top: 8.0),
            child: GestureDetector(
              onTap: () {
                setState(() {
                  _isExpanded = !_isExpanded;
                });
              },
              child: Text(
                _isExpanded ? 'Hide' : 'See More',
                style: (widget.style ?? AppTypography.body).copyWith(
                  color: AppColor.buttonbackgroundcolor,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
      ],
    );
  }
}
