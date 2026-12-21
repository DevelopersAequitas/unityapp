import 'package:flutter/material.dart';
import '../../../../core/theme/app_typography.dart';
import '../templates/planner_template.dart';
import '../utils/planner_palette.dart';
import 'planner_add_choices.dart';
import 'planner_sheet_frame.dart';
import 'planner_template_chip.dart';

/// What the Add sheet hands back: a typed line, a kind, or a suggestion.
class PlannerAddResult {
  final PlannerAddKind? kind;
  final String text;
  final PlannerTemplate? template;

  const PlannerAddResult({this.kind, this.text = '', this.template});
}

/// The one place to add anything: write a line, pick what to add, or start
/// from a task suggestion. It does not save anything
/// itself. It pops with the choice, and the planner does the rest.
class PlannerAddSheet extends StatefulWidget {
  /// Task suggestions from the admin panel. None means none are shown.
  final List<PlannerTemplate> templates;

  const PlannerAddSheet({super.key, required this.templates});

  static Future<PlannerAddResult?> show(
    BuildContext context, {
    required List<PlannerTemplate> templates,
  }) {
    final p = PlannerPalette.of(context);
    return showModalBottomSheet<PlannerAddResult>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: p.surface,
      shape: PlannerSheetFrame.shape,
      builder: (_) => PlannerAddSheet(templates: templates),
    );
  }

  @override
  State<PlannerAddSheet> createState() => _PlannerAddSheetState();
}

class _PlannerAddSheetState extends State<PlannerAddSheet> {
  final TextEditingController _text = TextEditingController();

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _send() {
    final text = _text.text.trim();
    if (text.isEmpty) return;
    Navigator.pop(context, PlannerAddResult(text: text));
  }

  @override
  Widget build(BuildContext context) {
    final p = PlannerPalette.of(context);
    final templates = widget.templates;
    final label = AppTypography.bodySmall.copyWith(color: p.textSecondary);
    return Padding(
      padding: const EdgeInsets.only(top: 24),
      child: PlannerSheetFrame(
        title: 'Add',
        icon: Icons.add_circle_outline,
        children: [
          TextField(
            controller: _text,
            textInputAction: TextInputAction.send,
            textCapitalization: TextCapitalization.sentences,
            onSubmitted: (_) => _send(),
            style: AppTypography.bodyMedium.copyWith(color: p.textPrimary),
            decoration: InputDecoration(
              hintText: 'Type it here, e.g. Call Ravi tomorrow 5pm',
              hintStyle: AppTypography.bodyMedium.copyWith(
                color: p.textDisabled,
              ),
              filled: true,
              fillColor: p.subtle,
              contentPadding: const EdgeInsets.fromLTRB(16, 12, 4, 12),
              suffixIcon: IconButton(
                tooltip: 'Continue',
                constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                icon: Icon(Icons.arrow_upward, size: 24, color: p.accent),
                onPressed: _send,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(24),
                borderSide: BorderSide.none,
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text('Or choose what to add', style: label),
          const SizedBox(height: 8),
          PlannerAddChoices(
            onPick: (k) => Navigator.pop(context, PlannerAddResult(kind: k)),
          ),
          if (templates.isNotEmpty) ...[
            const SizedBox(height: 16),
            Text('Suggestions', style: label),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final t in templates)
                  PlannerTemplateChip(
                    template: t,
                    onTap: () =>
                        Navigator.pop(context, PlannerAddResult(template: t)),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
