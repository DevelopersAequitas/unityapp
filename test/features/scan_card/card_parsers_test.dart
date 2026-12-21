import 'package:flutter_test/flutter_test.dart';
import 'package:unity_app/features/scan_card/domain/entities/card_details.dart';
import 'package:unity_app/features/scan_card/domain/entities/business_card_entity.dart';
import 'package:unity_app/features/scan_card/domain/utils/card_duplicates.dart';
import 'package:unity_app/features/scan_card/domain/utils/card_link.dart';
import 'package:unity_app/features/scan_card/presentation/utils/card_profile_prefill.dart';
import 'package:unity_app/features/scan_card/domain/utils/card_vcard.dart';

void main() {
  group('CardLink', () {
    test('reads the code from a share link', () {
      expect(
        CardLink.slugFrom(
          'https://peersglobal.com/app/share?type=card&id=ab12',
        ),
        'ab12',
      );
    });

    test('reads the code from a short link and strips .vcf', () {
      expect(CardLink.slugFrom('https://unity.peersglobal.com/c/xy9'), 'xy9');
      expect(CardLink.slugFrom('peersglobal.com/c/xy9.vcf'), 'xy9');
    });

    test('ignores other sites and other Peers links', () {
      expect(CardLink.slugFrom('https://example.com/c/abc'), isNull);
      expect(CardLink.slugFrom('https://evilpeersglobal.com/c/abc'), isNull);
      expect(
        CardLink.slugFrom('https://peersglobal.com/app/share?type=post&id=1'),
        isNull,
      );
      expect(CardLink.slugFrom('hello world'), isNull);
      expect(CardLink.slugFrom(''), isNull);
    });
  });

  group('CardVCard', () {
    test('reads a vCard', () {
      const raw =
          'BEGIN:VCARD\r\nVERSION:3.0\r\nN:Shah;Ravi;;;\r\n'
          'FN:Ravi Shah\r\nORG:Shah Traders;Sales\r\nTITLE:Director\r\n'
          'TEL;TYPE=CELL:+91 98765 43210\r\nEMAIL:ravi@shah.in\r\n'
          'URL:https://shah.in\r\nADR;TYPE=WORK:;;12 Ring Rd;Surat;GJ;395001;India\r\n'
          'END:VCARD';
      final d = CardVCard.parse(raw)!;
      expect(d.name, 'Ravi Shah');
      expect(d.company, 'Shah Traders');
      expect(d.jobTitle, 'Director');
      expect(d.phone, '+91 98765 43210');
      expect(d.email, 'ravi@shah.in');
      expect(d.website, 'https://shah.in');
      expect(d.address, '12 Ring Rd, Surat, GJ, 395001, India');
    });

    test('builds the name from N when FN is missing', () {
      final d = CardVCard.parse('BEGIN:VCARD\nN:Shah;Ravi\nEND:VCARD')!;
      expect(d.name, 'Ravi Shah');
    });

    test('reads a MECARD', () {
      final d = CardVCard.parse(
        'MECARD:N:Shah,Ravi;TEL:98765;EMAIL:r@s.in;ORG:Shah Traders;;',
      )!;
      expect(d.name, 'Ravi Shah');
      expect(d.phone, '98765');
      expect(d.company, 'Shah Traders');
    });

    test('rejects text that is not a card or has no name', () {
      expect(CardVCard.parse('https://peersglobal.com'), isNull);
      expect(CardVCard.parse('BEGIN:VCARD\nTEL:1\nEND:VCARD'), isNull);
      expect(CardVCard.looksLike('hello'), isFalse);
    });
  });

  group('CardDetails', () {
    test('headline and initials', () {
      const d = CardDetails(
        name: 'ravi kumar shah',
        jobTitle: 'CEO',
        company: 'Shah',
      );
      expect(d.headline, 'CEO, Shah');
      expect(d.initials, 'RK');
      expect(const CardDetails(name: ' ').isValid, isFalse);
      expect(const CardDetails(name: 'A', company: 'X').headline, 'X');
    });
  });

  group('CardDuplicates', () {
    BusinessCardEntity saved(CardDetails d, {String slug = 's'}) =>
        BusinessCardEntity(
          id: '1',
          slug: slug,
          details: d,
          source: CardSource.scanned,
        );

    final list = [
      saved(
        const CardDetails(
          name: 'Ravi Shah',
          company: 'Shah Traders',
          phone: '+91 98765 43210',
          email: 'Ravi@Shah.in',
        ),
      ),
    ];

    test('the same email matches whatever the case', () {
      expect(
        CardDuplicates.find(
          const CardDetails(name: 'R', email: ' ravi@shah.IN '),
          list,
        ),
        isNotNull,
      );
    });

    test('a phone number matches in a different format', () {
      expect(
        CardDuplicates.find(
          const CardDetails(name: 'R', phone: '098765-43210'),
          list,
        ),
        isNotNull,
      );
      expect(
        CardDuplicates.find(
          const CardDetails(name: 'R', phone: '9876543210'),
          list,
        ),
        isNotNull,
      );
    });

    test('the same name at the same company matches', () {
      expect(
        CardDuplicates.find(
          const CardDetails(name: 'ravi  SHAH', company: 'shah traders'),
          list,
        ),
        isNotNull,
      );
    });

    test('the same card code matches', () {
      expect(
        CardDuplicates.find(const CardDetails(name: 'Other'), list, slug: 's'),
        isNotNull,
      );
    });

    test('a different person does not match', () {
      expect(
        CardDuplicates.find(
          const CardDetails(name: 'Ravi Shah', company: 'Other Co'),
          list,
        ),
        isNull,
      );
      expect(
        CardDuplicates.find(
          const CardDetails(name: 'Mina', phone: '12345'),
          list,
        ),
        isNull,
      );
      expect(
        CardDuplicates.find(const CardDetails(name: 'Mina'), list),
        isNull,
      );
    });

    test('empty fields never match each other', () {
      final empty = [saved(const CardDetails(name: 'Ravi'))];
      expect(
        CardDuplicates.find(const CardDetails(name: 'Mina'), empty),
        isNull,
      );
    });
  });

  group('CardProfilePrefill', () {
    test('fills the card from the profile', () {
      final d = CardProfilePrefill.build(
        displayName: ' Ravi Shah ',
        designation: 'Director',
        company: 'Shah Traders',
        phone: '+91 98765 43210',
        email: 'ravi@shah.in',
        website: 'https://shah.in',
        addressParts: ['12 Ring Road', 'Surat', 'Gujarat', '395001', 'India'],
      );
      expect(d.name, 'Ravi Shah');
      expect(d.headline, 'Director, Shah Traders');
      expect(d.email, 'ravi@shah.in');
      expect(d.address, '12 Ring Road, Surat, Gujarat, 395001, India');
    });

    test('uses first and last name when there is no display name', () {
      final d = CardProfilePrefill.build(firstName: 'Ravi', lastName: 'Shah');
      expect(d.name, 'Ravi Shah');
    });

    test('leaves out what is missing and repeats nothing', () {
      final d = CardProfilePrefill.build(
        displayName: 'Ravi',
        addressParts: ['Surat', null, ' ', 'surat', 'India'],
      );
      expect(d.phone, isEmpty);
      expect(d.website, isEmpty);
      expect(d.address, 'Surat, India');
    });
  });
}
