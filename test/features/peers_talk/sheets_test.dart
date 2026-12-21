import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:unity_app/features/peers_talk/presentation/discussion_sheet.dart';

void main() {
  for (final size in [
    const Size(320, 568),
    const Size(568, 320),
    const Size(800, 1024),
  ]) {
    testWidgets('Discussion sheets respect system controls on $size', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = size;
      const bars = FakeViewPadding(bottom: 48, right: 12);
      tester.view.viewPadding = bars;
      tester.view.padding = bars;
      addTearDown(tester.view.reset);
      String? result;
      DateTime? scheduled;
      await tester.pumpWidget(
        MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.linear(1.5)),
            child: child!,
          ),
          home: Scaffold(
            body: SafeArea(
              child: Builder(
                builder: (context) => ListView(
                  children: [
                    DiscussionChoice(
                      title: 'Choose your Circle',
                      options: {
                        for (var i = 1; i <= 24; i++)
                          '$i': 'Business community $i',
                      },
                      value: null,
                      onChanged: (v) => result = v,
                    ),
                    TextButton(
                      onPressed: () async {
                        scheduled = await discussionSchedule(context, null);
                      },
                      child: const Text('Schedule'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
      var bottom = 48.0;
      Future<void> choose(String label) async {
        final item = find.text(label);
        await tester.ensureVisible(item);
        await tester.pumpAndSettle();
        expect(
          tester.getBottomRight(item).dy,
          lessThanOrEqualTo(size.height - bottom),
        );
        expect(
          tester.getBottomRight(item).dx,
          lessThanOrEqualTo(size.width - 12),
        );
        await tester.tap(item);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }

      await choose('Choose your Circle');
      expect(find.byType(BottomSheet), findsOneWidget);
      if (size.width == 320) {
        bottom = 220;
        tester.view.viewInsets = FakeViewPadding(bottom: bottom);
        tester.view.padding = const FakeViewPadding(right: 12);
        await tester.pumpAndSettle();
      }
      await tester.scrollUntilVisible(
        find.text('Business community 24'),
        160,
        scrollable: find.descendant(
          of: find.byType(BottomSheet),
          matching: find.byType(Scrollable),
        ),
      );
      await choose('Business community 24');
      expect(result, '24');
      bottom = 48;
      tester.view.resetViewInsets();
      tester.view.padding = bars;
      await tester.pumpAndSettle();
      await choose('Schedule');
      await choose('Set date and time');
      expect(scheduled, isNotNull);
    });
  }
}
