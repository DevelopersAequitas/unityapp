import 'package:flutter/material.dart';

class PlannerTaskCheckButton extends StatelessWidget {
  final bool done;
  final Color color;
  final Color idle;
  final VoidCallback onPressed;

  const PlannerTaskCheckButton({
    super.key,
    required this.done,
    required this.color,
    required this.idle,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 44,
      height: 44,
      child: IconButton(
        tooltip: done ? 'Mark as to do' : 'Mark as completed',
        onPressed: onPressed,
        icon: AnimatedSwitcher(
          duration: const Duration(milliseconds: 200),
          transitionBuilder: (child, animation) =>
              ScaleTransition(scale: animation, child: child),
          child: Icon(
            done ? Icons.check_circle : Icons.circle_outlined,
            key: ValueKey(done),
            size: 24,
            color: done ? color : idle,
          ),
        ),
      ),
    );
  }
}
