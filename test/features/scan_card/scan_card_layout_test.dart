import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:unity_app/features/scan_card/domain/entities/business_card_entity.dart';
import 'package:unity_app/features/scan_card/domain/entities/card_details.dart';
import 'package:unity_app/features/scan_card/presentation/utils/card_form_controllers.dart';
import 'package:unity_app/features/scan_card/presentation/widgets/business_card_view.dart';
import 'package:unity_app/features/scan_card/presentation/widgets/card_action_bar.dart';
import 'package:unity_app/features/scan_card/presentation/widgets/card_form_fields.dart';
import 'package:unity_app/features/scan_card/presentation/widgets/card_list_tile.dart';
import 'package:unity_app/features/scan_card/presentation/widgets/card_qr.dart';
import 'package:unity_app/features/scan_card/presentation/widgets/card_viewfinder.dart';

const _long = CardDetails(
  name: 'Dr. Venkatasubramanian Ramachandran Iyer-Subramaniam',
  jobTitle: 'Senior Vice President, Strategic Partnerships and Alliances',
  company: 'International Association of Manufacturers and Exporters Ltd',
  phone: '+91 98765 43210',
  email:
      'venkatasubramanian.ramachandran@manufacturers-and-exporters.example.com',
  website:
      'https://www.manufacturers-and-exporters.example.com/leadership/team',
  address:
      'Plot 12, Industrial Estate, Phase 3, Near Ring Road, Surat, Gujarat 395001',
);

final _card = BusinessCardEntity(
  id: '1',
  slug: 'abc',
  details: _long,
  source: CardSource.scanned,
  shareUrl: 'https://peersglobal.com/app/share?type=card&id=abc',
);

Future<void> _pump(WidgetTester t, Widget child, {bool dark = false}) {
  t.view.physicalSize = const Size(320, 640);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  return t.pumpWidget(
    MaterialApp(
      theme: dark ? ThemeData.dark() : ThemeData.light(),
      builder: (context, c) => MediaQuery(
        data: MediaQuery.of(
          context,
        ).copyWith(textScaler: const TextScaler.linear(1.6)),
        child: c!,
      ),
      home: Scaffold(
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: child,
        ),
      ),
    ),
  );
}

void main() {
  for (final dark in [false, true]) {
    final mode = dark ? 'dark' : 'light';

    testWidgets('a card with very long text fits ($mode)', (t) async {
      await _pump(t, const BusinessCardView(details: _long), dark: dark);
      expect(t.takeException(), isNull);
    });

    testWidgets('a list tile with long text fits ($mode)', (t) async {
      await _pump(
        t,
        CardListTile(card: _card, onTap: () {}),
        dark: dark,
      );
      expect(t.takeException(), isNull);
    });

    testWidgets('the QR and action bar fit ($mode)', (t) async {
      await _pump(
        t,
        Column(
          children: [
            CardQr(data: _card.shareUrl),
            CardActionBar(card: _card),
          ],
        ),
        dark: dark,
      );
      expect(t.takeException(), isNull);
    });

    testWidgets('the form fits, with and without the note ($mode)', (t) async {
      final c = CardFormControllers(_long, 'Met at the expo');
      addTearDown(c.dispose);
      for (final note in [true, false]) {
        await _pump(
          t,
          CardFormFields(c: c, showNameError: true, withNote: note),
          dark: dark,
        );
        expect(t.takeException(), isNull);
      }
    });
  }

  testWidgets('an empty card still shows a placeholder avatar', (t) async {
    await _pump(t, const BusinessCardView(details: CardDetails(name: '')));
    expect(find.text('?'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  test('the card frame is a landscape rectangle that clears the buttons', () {
    for (final size in [
      const Size(320, 640),
      const Size(411, 900),
      const Size(800, 600),
      const Size(360, 480),
    ]) {
      const top = 88.0;
      const bottom = 200.0;
      final f = CardViewfinder.frameFor(
        size,
        topInset: top,
        bottomInset: bottom,
      );
      expect(f.width, greaterThan(f.height));
      expect(f.width / f.height, closeTo(CardViewfinder.aspect, 0.001));
      expect(f.left, greaterThanOrEqualTo(0));
      expect(f.right, lessThanOrEqualTo(size.width));
      // Never under the close and torch buttons, nor the hint and gallery.
      expect(f.top, greaterThanOrEqualTo(top - 0.01));
      expect(f.bottom, lessThanOrEqualTo(size.height - bottom));
    }
  });

  testWidgets('the card frame draws on a narrow screen', (t) async {
    t.view.physicalSize = const Size(320, 640);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: CardViewfinder(topInset: 88, bottomInset: 200)),
      ),
    );
    expect(t.takeException(), isNull);
  });

  testWidgets('a card with little on it still has the shape of a card', (
    t,
  ) async {
    t.view.physicalSize = const Size(400, 800);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Padding(
            padding: EdgeInsets.all(20),
            child: BusinessCardView(details: CardDetails(name: 'Vishal')),
          ),
        ),
      ),
    );
    final size = t.getSize(find.byType(BusinessCardView));
    // Landscape, and never squarer than a printed card.
    expect(size.width / size.height, closeTo(BusinessCardView.aspect, 0.05));
    expect(t.takeException(), isNull);
  });
}
