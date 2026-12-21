import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/entities/business_card_entity.dart';
import '../../domain/entities/card_details.dart';
import '../bloc/card_review_cubit.dart';
import '../widgets/card_duplicate_dialog.dart';
import '../widgets/card_saved_sheet.dart';
import 'card_follow_up.dart';

/// What the member decided on this screen.
enum CardReviewOutcome { scanAnother, view, done, retake }

class CardReviewResult {
  final CardReviewOutcome outcome;
  final BusinessCardEntity? card;

  const CardReviewResult(this.outcome, {this.card});
}

/// The member's entries on the review screen.
typedef CardReviewInput = ({
  CardDetails details,
  String note,
  CardFollowUp followUp,
  bool toPhone,
});

/// What happens after Save Contact: a repeated card is asked about, and a
/// saved one ends in the success sheet.
class CardReviewFlow {
  const CardReviewFlow._();

  /// Keep both, replace the saved card, or cancel.
  static Future<void> askAboutDuplicate(
    BuildContext context,
    BusinessCardEntity old,
    CardReviewInput Function() read,
  ) async {
    final cubit = context.read<CardReviewCubit>();
    final choice = await CardDuplicateDialog.show(context, old);
    final i = read();
    switch (choice) {
      case CardDuplicateChoice.keepBoth:
        cubit.dismissDuplicate();
        await cubit.submit(
          i.details,
          note: i.note,
          followUp: i.followUp,
          toPhone: i.toPhone,
          force: true,
        );
      case CardDuplicateChoice.replace:
        await cubit.replaceExisting(
          i.details,
          note: i.note,
          followUp: i.followUp,
          toPhone: i.toPhone,
        );
      case null:
        cubit.dismissDuplicate();
    }
  }

  /// The success sheet, then back to the scanner with what was chosen.
  static Future<void> finish(BuildContext context, CardReviewState s) async {
    final card = s.saved!;
    final step = await CardSavedSheet.show(
      context,
      name: card.details.name,
      warning: s.warning,
    );
    if (!context.mounted) return;
    Navigator.pop(
      context,
      CardReviewResult(switch (step) {
        CardNextStep.scanAnother => CardReviewOutcome.scanAnother,
        CardNextStep.view => CardReviewOutcome.view,
        CardNextStep.done => CardReviewOutcome.done,
      }, card: card),
    );
  }
}
