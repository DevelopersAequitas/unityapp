import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:unity_app/features/scan_card/data/models/card_genie_parser.dart';
import 'package:unity_app/features/scan_card/domain/entities/scanned_card.dart';

void main() {
  final vishal = {
    'is_business_card': true,
    'name': 'Vishal Parmar',
    'job_title': 'Farmer to Founder',
    'company': 'Peers Global',
    'phone': '+91 7041151714',
    'email': 'vishal.parmar@peersglobal.com',
    'website': '',
    'address': '',
  };

  test('reads a plain answer', () {
    final c = CardGenieParser.parse(vishal);
    expect(c.details.name, 'Vishal Parmar');
    expect(c.details.jobTitle, 'Farmer to Founder');
    expect(c.details.phone, '+91 7041151714');
    expect(c.details.email, 'vishal.parmar@peersglobal.com');
    expect(c.details.website, isEmpty);
  });

  test('finds the answer however the server wraps it', () {
    for (final wrapped in [
      {'data': vishal},
      {'result': vishal},
      {
        'data': {'response': vishal},
      },
      {'output': jsonEncode(vishal)},
      {'data': '```json\n${jsonEncode(vishal)}\n```'},
      'Here is the card: ${jsonEncode(vishal)}',
    ]) {
      expect(
        CardGenieParser.parse(wrapped).details.name,
        'Vishal Parmar',
        reason: '$wrapped',
      );
    }
  });

  test('keeps every phone and email, the first as the main one', () {
    final c = CardGenieParser.parse({
      'name': 'Ravi Shah',
      'phones': ['+91 98765 43210', '0261-2345678'],
      'emails': ['Ravi@Shah.in', 'sales@shah.in'],
    });
    expect(c.details.phone, '+91 98765 43210');
    expect(c.otherPhones, ['0261 2345678']);
    expect(c.details.email, 'ravi@shah.in');
    expect(c.otherEmails, ['sales@shah.in']);
  });

  test('phone formats are tidied but mean the same', () {
    final c = CardGenieParser.parse({
      'name': 'R',
      'phone': '(+91) 98765-43210',
    });
    expect(c.details.phone, '+91 98765 43210');
  });

  test('other names for the fields are understood', () {
    final c = CardGenieParser.parse({
      'full_name': 'Meera Patel',
      'designation': 'Head of Marketing',
      'company_name': 'Brightline',
      'mobile': '99887 76655',
      'email_address': 'meera@b.com',
    });
    expect(c.details.name, 'Meera Patel');
    expect(c.details.jobTitle, 'Head of Marketing');
    expect(c.details.company, 'Brightline');
    expect(c.details.phone, '99887 76655');
  });

  test('a picture that is not a card gives an empty draft', () {
    expect(
      CardGenieParser.parse({
        'is_business_card': false,
        'name': 'Table',
      }).isEmpty,
      isTrue,
    );
  });

  test('nothing readable gives an empty draft, not a crash', () {
    for (final junk in [
      null,
      42,
      '',
      'no json here',
      <String, dynamic>{},
      {'data': null},
      '{broken',
    ]) {
      expect(CardGenieParser.parse(junk).isEmpty, isTrue, reason: '$junk');
    }
  });

  test(
    'a number that is too short is not a phone, and a bad email is dropped',
    () {
      final c = CardGenieParser.parse({
        'name': 'R',
        'phone': '12',
        'email': 'not-an-email',
      });
      expect(c.details.phone, isEmpty);
      expect(c.details.email, isEmpty);
    },
  );

  test('guessed fields are marked to check, phone and email are not', () {
    final c = CardGenieParser.parse(vishal);
    expect(
      c.check,
      containsAll({CardField.name, CardField.jobTitle, CardField.company}),
    );
    expect(c.check, isNot(contains(CardField.phone)));
    expect(c.check, isNot(contains(CardField.email)));
  });
}
