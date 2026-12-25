import 'package:equatable/equatable.dart';

enum HelpContactType { phone, whatsapp, email, website, address }

class HelpContactEntity extends Equatable {
  const HelpContactEntity({
    required this.type,
    required this.label,
    required this.value,
  });

  final HelpContactType type;
  final String label, value;

  @override
  List<Object?> get props => [type, label, value];
}

/// The Help & Support screen, as admins set it up.
class HelpSupportEntity extends Equatable {
  const HelpSupportEntity({
    required this.title,
    required this.subtitle,
    this.hoursTime = '',
    this.hoursDays = '',
    this.contacts = const [],
  });

  final String title, subtitle, hoursTime, hoursDays;
  final List<HelpContactEntity> contacts;

  bool get hasHours => hoursTime.isNotEmpty || hoursDays.isNotEmpty;

  @override
  List<Object?> get props => [title, subtitle, hoursTime, hoursDays, contacts];
}
