import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../../../core/router/app_router.dart';
import '../../domain/entities/scanned_card.dart';
import '../screens/card_review_screen.dart';

/// The steps around a card photo that need no state: choosing one from the
/// gallery, opening the review, and going where the review says.
class CardScanFlow {
  const CardScanFlow._();

  /// A smaller copy is enough to read a card, is quicker to send, and costs
  /// fewer AI tokens.
  static Future<String?> pickFromGallery() async {
    final file = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 1280,
      imageQuality: 80,
    );
    return file?.path;
  }

  static Future<CardReviewResult?> review(
    BuildContext context,
    String? path,
    ScannedCard scanned,
  ) async {
    final result = await Navigator.pushNamed<Object?>(
      context,
      AppRoutes.scanCardReview,
      arguments: CardReviewArgs(imagePath: path, scanned: scanned),
    );
    return result as CardReviewResult?;
  }

  /// Another scan or a retake stays here. With [onSaved], the scanner is in a
  /// tab, so saving leaves the screen where it is; without it, saving leaves
  /// the screen.
  static void leave(
    BuildContext context,
    CardReviewResult result, {
    VoidCallback? onSaved,
  }) {
    switch (result.outcome) {
      case CardReviewOutcome.view:
        if (onSaved == null) {
          Navigator.pushReplacementNamed(
            context,
            AppRoutes.scanCardDetail,
            arguments: result.card,
          );
        } else {
          onSaved();
          Navigator.pushNamed(
            context,
            AppRoutes.scanCardDetail,
            arguments: result.card,
          );
        }
      case CardReviewOutcome.done:
        if (onSaved == null) {
          Navigator.pop(context, true);
        } else {
          onSaved();
        }
      case CardReviewOutcome.scanAnother || CardReviewOutcome.retake:
        break;
    }
  }
}
