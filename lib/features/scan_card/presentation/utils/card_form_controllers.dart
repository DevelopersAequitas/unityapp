import 'package:flutter/material.dart';
import '../../domain/entities/card_details.dart';

/// The text controllers of the card form, built from a card and read back
/// into card details.
class CardFormControllers {
  final TextEditingController name;
  final TextEditingController jobTitle;
  final TextEditingController company;
  final TextEditingController phone;
  final TextEditingController email;
  final TextEditingController website;
  final TextEditingController address;
  final TextEditingController note;

  CardFormControllers([CardDetails? d, String note = ''])
    : name = TextEditingController(text: d?.name),
      jobTitle = TextEditingController(text: d?.jobTitle),
      company = TextEditingController(text: d?.company),
      phone = TextEditingController(text: d?.phone),
      email = TextEditingController(text: d?.email),
      website = TextEditingController(text: d?.website),
      address = TextEditingController(text: d?.address),
      note = TextEditingController(text: note);

  CardDetails get details => CardDetails(
    name: name.text,
    jobTitle: jobTitle.text,
    company: company.text,
    phone: phone.text,
    email: email.text,
    website: website.text,
    address: address.text,
  );

  void dispose() {
    for (final c in [
      name,
      jobTitle,
      company,
      phone,
      email,
      website,
      address,
      note,
    ]) {
      c.dispose();
    }
  }
}
