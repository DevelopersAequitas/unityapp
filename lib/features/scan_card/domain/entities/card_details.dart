import 'package:equatable/equatable.dart';

/// What is written on a business card. Only the name is required.
class CardDetails extends Equatable {
  final String name;
  final String jobTitle;
  final String company;
  final String phone;
  final String email;
  final String website;
  final String address;

  const CardDetails({
    required this.name,
    this.jobTitle = '',
    this.company = '',
    this.phone = '',
    this.email = '',
    this.website = '',
    this.address = '',
  });

  bool get isValid => name.trim().isNotEmpty;

  /// "Title, Company", leaving out whichever is missing.
  String get headline =>
      [jobTitle, company].where((s) => s.trim().isNotEmpty).join(', ');

  /// Up to two capital letters for an avatar.
  String get initials {
    final words = name.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty);
    return words.take(2).map((w) => w[0].toUpperCase()).join();
  }

  @override
  List<Object?> get props => [
    name,
    jobTitle,
    company,
    phone,
    email,
    website,
    address,
  ];
}
