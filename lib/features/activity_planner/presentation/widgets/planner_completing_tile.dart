import 'dart:async';
import 'package:flutter/material.dart';
import '../../domain/entities/planner_task_entity.dart';
import 'planner_task_actions.dart';
import 'planner_task_tile.dart';

/// A task row that finishes gently. Tapping the check shows it as done (tick,
/// strike-through, softer colour), holds for a moment so the member sees it,
/// then the row fades and folds away. Only then is the change saved. Tapping
/// the check again during the hold undoes it, and nothing is sent.
///
/// Rows on a list of open work leave when finished. Rows on a list that also
/// shows finished tasks stay where they are.
class PlannerCompletingTile extends StatefulWidget {
  final PlannerTaskEntity task;
  final VoidCallback onTap;
  final PlannerTaskActions actions;
  final bool leavesWhenDone;

  const PlannerCompletingTile({
    super.key,
    required this.task,
    required this.onTap,
    required this.actions,
    this.leavesWhenDone = true,
  });

  @override
  State<PlannerCompletingTile> createState() => _PlannerCompletingTileState();
}

class _PlannerCompletingTileState extends State<PlannerCompletingTile> {
  static const _hold = Duration(milliseconds: 500);
  static const _fold = Duration(milliseconds: 250);

  Timer? _timer;
  bool _completing = false;
  bool _folded = false;
  bool _saved = false;

  @override
  void dispose() {
    _timer?.cancel();
    // Leaving the screen mid-hold must not lose the change.
    if (_completing && !_saved) _save();
    super.dispose();
  }

  void _save() {
    _saved = true;
    widget.actions.onStatus(PlannerTaskStatus.completed);
  }

  void _onStatus(PlannerTaskStatus status) {
    final finishing =
        status == PlannerTaskStatus.completed && widget.leavesWhenDone;
    if (!finishing) {
      if (_completing && !_saved) {
        // Undo during the hold: nothing was sent yet.
        _timer?.cancel();
        setState(() {
          _completing = false;
          _folded = false;
        });
        return;
      }
      widget.actions.onStatus(status);
      return;
    }
    setState(() => _completing = true);
    _timer = Timer(_hold, () {
      if (!mounted) return;
      setState(() => _folded = true);
      _timer = Timer(_fold, _save);
    });
  }

  @override
  Widget build(BuildContext context) {
    final actions = PlannerTaskActions(
      onStatus: _onStatus,
      onSnooze: widget.actions.onSnooze,
      onReschedule: widget.actions.onReschedule,
      onDelete: widget.actions.onDelete,
    );
    return AnimatedSize(
      duration: _fold,
      curve: Curves.easeOutCubic,
      alignment: Alignment.topCenter,
      child: ClipRect(
        child: Align(
          alignment: Alignment.topCenter,
          heightFactor: _folded ? 0 : 1,
          child: AnimatedOpacity(
            duration: _fold,
            opacity: _folded ? 0 : 1,
            child: Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: PlannerTaskTile(
                task: widget.task,
                onTap: widget.onTap,
                actions: actions,
                showDone: _completing,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
