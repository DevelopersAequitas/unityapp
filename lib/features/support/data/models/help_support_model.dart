import '../../domain/entities/help_support_entity.dart';

class HelpSupportModel {
  const HelpSupportModel(this._json);
  final Map<String, dynamic> _json;

  String _text(Map<dynamic, dynamic> json, String key) =>
      json[key]?.toString().trim() ?? '';

  HelpSupportEntity toEntity() {
    final contacts = _json['contacts'];
    return HelpSupportEntity(
      title: _text(_json, 'title'),
      subtitle: _text(_json, 'subtitle'),
      hoursTime: _text(_json, 'hours_time'),
      hoursDays: _text(_json, 'hours_days'),
      contacts: [
        if (contacts is List)
          for (final contact in contacts.whereType<Map>())
            // A type this version does not know is left out.
            if (HelpContactType.values.asNameMap()[contact['type']]
                case final type?)
              if (_text(contact, 'value').isNotEmpty)
                HelpContactEntity(
                  type: type,
                  label: _text(contact, 'label'),
                  value: _text(contact, 'value'),
                ),
      ],
    );
  }
}
