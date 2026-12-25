import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../core/widgets/app_snack_bar.dart';
import '../../domain/entities/help_support_entity.dart';

extension HelpContactLauncher on HelpContactEntity {
  Uri? get _uri {
    final digits = value.replaceAll(RegExp(r'[^0-9]'), '');
    return switch (type) {
      HelpContactType.phone => Uri(
        scheme: 'tel',
        path: value.startsWith('+') ? '+$digits' : digits,
      ),
      HelpContactType.whatsapp => Uri.https('wa.me', '/$digits'),
      HelpContactType.email => Uri(scheme: 'mailto', path: value),
      HelpContactType.website => Uri.tryParse(value),
      HelpContactType.address => Uri.https('www.google.com', '/maps/search/', {
        'api': '1',
        'query': value,
      }),
    };
  }

  /// Opens the right app, or copies the details when there is none.
  Future<void> open(BuildContext context) async {
    var isOpen = false;
    try {
      final uri = _uri;
      isOpen =
          uri != null &&
          await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      // No app for it on this phone.
    }
    if (!isOpen && context.mounted) await copy(context);
  }

  Future<void> copy(BuildContext context) async {
    await Clipboard.setData(ClipboardData(text: value));
    if (context.mounted) AppSnackBar.showInfo(context, 'Copied $value');
  }
}
