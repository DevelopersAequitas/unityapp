import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/di/app_dependencies.dart';
import '../../../../core/theme/app_color.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/app_common_bar.dart';
import '../../../../core/widgets/app_snack_bar.dart';
import '../../../../core/widgets/responsive_container.dart';
import '../../../activity_planner/presentation/utils/planner_palette.dart';
import '../../../activity_planner/presentation/utils/planner_surfaces.dart';
import '../../domain/entities/scanned_card.dart';
import '../bloc/card_review_cubit.dart';
import '../utils/card_actions.dart';
import '../utils/card_follow_up.dart';
import '../utils/card_follow_up_tasks.dart';
import '../utils/card_form_controllers.dart';
import '../utils/card_review_flow.dart';

export '../utils/card_review_flow.dart'
    show CardReviewOutcome, CardReviewResult;
import '../widgets/card_after_save_section.dart';
import '../widgets/card_form_fields.dart';
import '../widgets/card_review_image.dart';
import '../widgets/card_save_bar.dart';

class CardReviewArgs {
  /// The photo the details were read from, or null when typed in by hand.
  final String? imagePath;
  final ScannedCard scanned;

  const CardReviewArgs({this.imagePath, this.scanned = ScannedCard.empty});
}

/// Check what was read from a card, add a note or a reminder, and save. Nothing
/// is saved without the member pressing Save Contact.
class CardReviewScreen extends StatefulWidget {
  final CardReviewArgs args;

  const CardReviewScreen({super.key, required this.args});

  @override
  State<CardReviewScreen> createState() => _CardReviewScreenState();
}

class _CardReviewScreenState extends State<CardReviewScreen> {
  late final CardFormControllers _fields;
  final ValueNotifier<CardFollowUp> _followUp = ValueNotifier(
    CardFollowUp.none,
  );
  final ValueNotifier<bool> _toPhone = ValueNotifier(false);

  @override
  void initState() {
    super.initState();
    _fields = CardFormControllers(widget.args.scanned.details);
  }

  @override
  void dispose() {
    _fields.dispose();
    _followUp.dispose();
    _toPhone.dispose();
    // The photo is only needed until the contact is saved or discarded.
    final path = widget.args.imagePath;
    if (path != null) File(path).delete().ignore();
    super.dispose();
  }

  /// What the member has entered, read at the moment it is needed.
  CardReviewInput _input() => (
    details: _fields.details,
    note: _fields.note.text,
    followUp: _followUp.value,
    toPhone: _toPhone.value,
  );

  Future<void> _submit(BuildContext context) {
    FocusScope.of(context).unfocus();
    final i = _input();
    return context.read<CardReviewCubit>().submit(
      i.details,
      note: i.note,
      followUp: i.followUp,
      toPhone: i.toPhone,
    );
  }

  @override
  Widget build(BuildContext context) {
    final scan = context.read<AppDependencies>();
    final deps = scan.scanCard;
    final planner = scan.planner;
    final p = PlannerPalette.of(context);
    final scanned = widget.args.scanned;
    final path = widget.args.imagePath;
    return BlocProvider(
      create: (_) => CardReviewCubit(
        save: deps.saveManual,
        findDuplicate: deps.findDuplicate,
        deleteSaved: deps.deleteSaved,
        followUpTask: CardFollowUpTasks.create(planner.createTask),
        phoneSave: CardActions.saveToContacts,
      ),
      child: BlocConsumer<CardReviewCubit, CardReviewState>(
        listenWhen: (a, b) => a.status != b.status || a.error != b.error,
        listener: (context, s) {
          if (s.status == CardReviewStatus.saved) {
            CardReviewFlow.finish(context, s);
          }
          if (s.status == CardReviewStatus.duplicate) {
            CardReviewFlow.askAboutDuplicate(context, s.existing!, _input);
          }
          if (s.error != null) AppSnackBar.showError(context, s.error!);
        },
        builder: (context, s) => PlannerBackdrop(
          child: Scaffold(
            backgroundColor: AppColor.transparent,
            appBar: AppCommonBar(title: 'Check details', showBack: true),
            bottomNavigationBar: CardSaveBar(
              isSaving: s.status == CardReviewStatus.saving,
              onPressed: () => _submit(context),
            ),
            body: ResponsiveContainer(
              maxWidth: 640,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  if (path != null)
                    CardReviewImage(
                      path: path,
                      onRetake: () => Navigator.pop(
                        context,
                        const CardReviewResult(CardReviewOutcome.retake),
                      ),
                    ),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Text(
                      scanned.isEmpty
                          ? 'Type the details from the card.'
                          : 'This was read from the card. Please check it, '
                                'and change anything that is wrong.',
                      style: AppTypography.bodyLarge.copyWith(
                        color: p.textSecondary,
                      ),
                    ),
                  ),
                  CardFormFields(
                    c: _fields,
                    showNameError: false,
                    withNote: true,
                    noteLabel: 'Where did you meet?',
                    check: scanned.check,
                    errors: s.errors,
                  ),
                  if (scanned.otherPhones.isNotEmpty ||
                      scanned.otherEmails.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Text(
                        'Also on the card: '
                        '${[...scanned.otherPhones, ...scanned.otherEmails].join(', ')}',
                        style: AppTypography.bodySmall.copyWith(
                          color: p.textSecondary,
                        ),
                      ),
                    ),
                  CardAfterSaveSection(followUp: _followUp, toPhone: _toPhone),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
