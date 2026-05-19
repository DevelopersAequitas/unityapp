import 'dart:async';
import 'package:flutter/material.dart';

/// A widget that automatically scrolls its text content horizontally
/// when the text exceeds the available width.
class MarqueeText extends StatefulWidget {
  final String text;
  final TextStyle style;
  final Duration scrollDuration;
  final Duration pauseDuration;
  final double stepOffset;

  const MarqueeText({
    super.key,
    required this.text,
    required this.style,  
    this.scrollDuration = const Duration(milliseconds: 3000),
    this.pauseDuration = const Duration(milliseconds: 1500),
    this.stepOffset = 50.0,
  });

  @override
  State<MarqueeText> createState() => _MarqueeTextState();
}

class _MarqueeTextState extends State<MarqueeText> {
  late ScrollController _scrollController;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController();
    WidgetsBinding.instance.addPostFrameCallback((_) => _startScrolling());
  }

  @override
  void didUpdateWidget(MarqueeText oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.text != widget.text) {
      _stopScrolling();
      _scrollController.jumpTo(0);
      WidgetsBinding.instance.addPostFrameCallback((_) => _startScrolling());
    }
  }

  @override
  void dispose() {
    _stopScrolling();
    _scrollController.dispose();
    super.dispose();
  }

  void _startScrolling() {
    if (!_scrollController.hasClients) return;

    final maxScroll = _scrollController.position.maxScrollExtent;
    if (maxScroll <= 0) return;

    // Start the first cycle immediately
    _runCycle();

    // Then continue with periodic timer
    _timer = Timer.periodic(
      widget.scrollDuration + widget.pauseDuration * 2 + const Duration(milliseconds: 500),
      (timer) => _runCycle(),
    );
  }

  Future<void> _runCycle() async {
    if (!_scrollController.hasClients) return;

    // Wait before start
    await Future.delayed(widget.pauseDuration);
    if (!_scrollController.hasClients) return;

    // Scroll to end
    await _scrollController.animateTo(
      _scrollController.position.maxScrollExtent,
      duration: widget.scrollDuration,
      curve: Curves.easeInOut,
    );

    // Wait at end
    await Future.delayed(widget.pauseDuration);
    if (!_scrollController.hasClients) return;

    // Scroll back to start
    await _scrollController.animateTo(
      0,
      duration: const Duration(milliseconds: 500),
      curve: Curves.easeOut,
    );
  }

  void _stopScrolling() {
    _timer?.cancel();
    _timer = null;
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      controller: _scrollController,
      scrollDirection: Axis.horizontal,
      physics: const NeverScrollableScrollPhysics(),
      child: Text(
        widget.text,
        style: widget.style,
        maxLines: 1,
        overflow: TextOverflow.visible,
      ),
    );
  }
}
