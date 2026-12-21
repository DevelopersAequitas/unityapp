import 'dart:io';
import 'package:flutter_contacts/flutter_contacts.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../domain/entities/business_card_entity.dart';
import '../../domain/entities/card_details.dart';
import 'card_image_capture.dart';

/// What the member can do with a card: reach the person, keep them in the
/// phone's contacts, or pass the card on. Each returns false when it could not
/// be done, so the caller can say so.
class CardActions {
  const CardActions._();

  static Future<bool> call(String phone) =>
      _open(Uri(scheme: 'tel', path: phone.replaceAll(RegExp(r'\s'), '')));

  static Future<bool> email(String address) =>
      _open(Uri(scheme: 'mailto', path: address.trim()));

  static Future<bool> website(String url) {
    final text = url.trim();
    final uri = Uri.tryParse(text.contains('://') ? text : 'https://$text');
    return uri == null ? Future.value(false) : _open(uri);
  }

  static Future<bool> _open(Uri uri) async {
    try {
      return await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      return false;
    }
  }

  /// Opens the phone's own "new contact" screen, filled in. It needs no
  /// permission, and the member decides whether to save.
  static Future<bool> saveToContacts(CardDetails d) async {
    try {
      final words = d.name.trim().split(RegExp(r'\s+'));
      final id = await FlutterContacts.native.showCreator(
        contact: Contact(
          name: Name(
            first: words.first,
            last: words.length > 1 ? words.skip(1).join(' ') : null,
          ),
          phones: [
            if (d.phone.trim().isNotEmpty) Phone(number: d.phone.trim()),
          ],
          emails: [
            if (d.email.trim().isNotEmpty) Email(address: d.email.trim()),
          ],
          websites: [
            if (d.website.trim().isNotEmpty) Website(url: d.website.trim()),
          ],
          addresses: [
            if (d.address.trim().isNotEmpty)
              Address(formatted: d.address.trim()),
          ],
          organizations: [
            if (d.company.trim().isNotEmpty || d.jobTitle.trim().isNotEmpty)
              Organization(name: d.company.trim(), jobTitle: d.jobTitle.trim()),
          ],
        ),
      );
      return id != null;
    } catch (_) {
      return false;
    }
  }

  /// The words that go with the shared card. Your own card says who you are
  /// and links to its page. Someone else's card lists their details, with the
  /// link if it has one.
  static String message(BusinessCardEntity c) {
    final d = c.details;
    final link = c.shareUrl.trim();
    if (c.isMine) {
      final who = d.headline.isEmpty ? d.name : '${d.name}, ${d.headline}';
      return link.isEmpty
          ? 'Hi, I am $who.'
          : 'Hi, I am $who. Save my card: $link';
    }
    return [
      d.name,
      d.headline,
      d.phone,
      d.email,
      d.website,
      if (link.isNotEmpty) link,
    ].where((s) => s.trim().isNotEmpty).join('\n');
  }

  /// Shares the card's words, and its picture when [imagePath] is given.
  static Future<void> share(BusinessCardEntity c, {String? imagePath}) async {
    await SharePlus.instance.share(
      ShareParams(
        text: message(c),
        subject: '${c.details.name} - business card',
        files: imagePath == null ? null : [XFile(imagePath)],
      ),
    );
  }

  /// Draws the card on screen into a picture and shares it with the words. If
  /// the picture cannot be made, the words are shared alone.
  static Future<void> shareWithPicture(
    BusinessCardEntity c,
    CardImageController picture,
  ) async {
    final path = await picture.saveToFile();
    try {
      await share(c, imagePath: path);
    } finally {
      if (path != null) File(path).delete().ignore();
    }
  }
}
