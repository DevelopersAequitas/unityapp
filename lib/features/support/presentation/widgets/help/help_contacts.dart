import 'package:flutter/material.dart';
import '../../../domain/entities/help_support_entity.dart';
import '../../utils/help_contact_launcher.dart';
import 'help_group.dart';
import 'help_tile.dart';

/// Tap to open, hold to copy.
class HelpContacts extends StatelessWidget {
  const HelpContacts(this.contacts, {super.key});
  final List<HelpContactEntity> contacts;

  static String _icon(HelpContactType type) => switch (type) {
    HelpContactType.phone => 'support_call_2d',
    HelpContactType.whatsapp => 'support_whatsapp_2d',
    HelpContactType.email => 'support_email_2d',
    HelpContactType.website => 'support_website_2d',
    HelpContactType.address => 'support_address_2d',
  };

  /// "https://" says nothing to a reader.
  static String _shown(HelpContactEntity contact) =>
      contact.type == HelpContactType.website
      ? contact.value
            .replaceFirst(RegExp('^https?://'), '')
            .replaceFirst(RegExp(r'/$'), '')
      : contact.value;

  @override
  Widget build(BuildContext context) => HelpGroup(
    label: 'Get in touch',
    children: [
      for (final contact in contacts)
        HelpTile(
          icon: _icon(contact.type),
          title: contact.label.isEmpty ? _shown(contact) : contact.label,
          caption: contact.label.isEmpty ? '' : _shown(contact),
          onTap: () => contact.open(context),
          onLongPress: () => contact.copy(context),
        ),
    ],
  );
}
