import 'dart:io';
import 'package:share_plus/share_plus.dart';
import '../../../../core/utils/invite_share_helper.dart';
import '../../domain/entities/business_card_entity.dart';
import 'card_actions.dart';
import 'card_image_capture.dart';
import 'peers_global_card.dart';

/// The two ways to give out one of the member's cards: its QR code, or the
/// whole card. The Peers Global card goes through the app's common invite
/// sharing, so it carries the same Peers message, link and invite code as
/// every other invite. The member's own cards share their card page link.
class MyCardShare {
  const MyCardShare._();

  /// The QR code alone, with the words that go with it.
  static Future<void> qr(
    BusinessCardEntity card,
    CardImageController qr,
  ) async {
    if (PeersGlobalCard.isPeers(card)) {
      return InviteShareHelper.shareWithQrCard(
        code: PeersGlobalCard.codeOf(card),
        referralUrl: card.shareUrl,
        displayName: card.details.name,
      );
    }
    final path = await qr.saveToFile();
    try {
      await CardActions.share(card, imagePath: path);
    } finally {
      if (path != null) File(path).delete().ignore();
    }
  }

  /// The card as a picture, with the words that go with it.
  static Future<void> card(
    BusinessCardEntity card,
    CardImageController picture,
  ) async {
    if (!PeersGlobalCard.isPeers(card)) {
      return CardActions.shareWithPicture(card, picture);
    }
    final path = await picture.saveToFile();
    try {
      await InviteShareHelper.shareInvite(
        code: PeersGlobalCard.codeOf(card),
        referralUrl: card.shareUrl,
        displayName: card.details.name,
        files: path == null ? null : [XFile(path)],
      );
    } finally {
      if (path != null) File(path).delete().ignore();
    }
  }
}
