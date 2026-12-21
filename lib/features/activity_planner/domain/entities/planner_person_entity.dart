import 'package:equatable/equatable.dart';

/// A person linked to a planner item. Linking is private to the owner: it
/// adds context to the owner's history and never notifies the person.
///
/// A Peers member has an [id]. A person picked from the phone or typed in by
/// hand has no id ([isExternal]) and is stored only as a name and details.
class PlannerPersonEntity extends Equatable {
  final String id;
  final String name;
  final String? company;
  final String? photoUrl;
  final String? phone;

  const PlannerPersonEntity({
    required this.id,
    required this.name,
    this.company,
    this.photoUrl,
    this.phone,
  });

  bool get isExternal => id.isEmpty;

  /// Identifies the person in lists, including those without an id.
  String get key =>
      isExternal ? 'ext:${name.toLowerCase()}:${phone ?? ''}' : id;

  @override
  List<Object?> get props => [id, name, company, photoUrl, phone];
}
