import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:unity_app/features/peers_talk/presentation/peers_talk.dart';

void main() {
  testWidgets('Open Mic stays available and supports a listener preview', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: PeersTalkEntry())),
    );
    Future<void> tap(String label) async {
      if (label == "Local suppliers") {
        await tester.drag(find.byType(ListView).first, const Offset(0, -350));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 600));
        await tester.pump();
      }
      if (find.text(label).hitTestable().evaluate().isEmpty) {
        await tester.ensureVisible(find.text(label));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 600));
        await tester.pump();
      }
      await tester.tap(find.text(label));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pump();
    }

    await tap('Group Discussion');
    await tap('Upcoming');
    await tap('Open Mic');
    await tap('Join as listener');
    expect(find.byTooltip('Invite peers'), findsNothing);
    await tap('Raise hand');
    expect(find.text('Hand raised'), findsOneWidget);
    await tap('Lower hand');
    await tap('Leave preview');
    await tap('Start a discussion');
    expect(find.textContaining('Invite peers'), findsNothing);
    await tap('Private');
    await tester.drag(find.byType(ListView).first, const Offset(0, -240));
    await tester.pumpAndSettle();
    expect(find.textContaining('Invite peers'), findsOneWidget);
    await tap('Public');
    expect(find.textContaining('Invite peers'), findsNothing);
    await tester.drag(find.byType(ListView).first, const Offset(0, 400));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'Local suppliers');
    await tester.pump();
    await tap('Create preview');
    await tap('Local suppliers');
    await tap('Start preview');
    expect(find.text('Raise hand'), findsNothing);
  });

  testWidgets('minimize and restore across navigation on a narrow phone', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final key = GlobalKey<NavigatorState>();
    await tester.pumpWidget(
      MaterialApp(
        navigatorKey: key,
        builder: (_, child) => PeersTalkSession(navigator: key, child: child!),
        home: const Scaffold(body: Text('Timeline')),
      ),
    );
    Future<void> tap(Finder f) async {
      await tester.tap(f);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pump();
    }

    key.currentState!.push(
      MaterialPageRoute<void>(
        builder: (_) => const Scaffold(body: PeersTalkEntry()),
      ),
    );
    await tester.pumpAndSettle();
    for (final t in [
      'Group Discussion',
      'Open Mic',
      'Join as listener',
      'Raise hand',
    ]) {
      await tap(find.text(t));
    }
    await tap(find.byTooltip('Discussion chat'));
    await tester.enterText(find.byType(TextField), 'Hello');
    await tap(find.byIcon(Icons.send_outlined));
    key.currentState!.pop();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump();
    await tester.binding.handlePopRoute();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump();
    expect(find.byKey(const ValueKey('peers-talk-wave')), findsOneWidget);
    await tap(find.bySemanticsLabel('Open Mic preview'));
    expect(find.text('Lower hand'), findsOneWidget);
    await tap(find.byTooltip('Minimize'));
    await tap(find.byIcon(Icons.chevron_left_rounded));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump();
    await tester.binding.handlePopRoute();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump();
    expect(find.text('Timeline'), findsOneWidget);
    expect(find.byKey(const ValueKey('peers-talk-wave')), findsOneWidget);
    final wave = find.byKey(const ValueKey('peers-talk-wave'));
    expect(
      find.descendant(of: wave, matching: find.text('Open Mic')),
      findsOneWidget,
    );
    expect(find.text('8 listening'), findsOneWidget);
    expect(tester.getSize(find.byType(Scaffold)), const Size(360, 800));
    final before = tester.getTopLeft(wave);
    await tester.drag(wave, const Offset(60, -240));
    await tester.pump();
    final after = tester.getTopLeft(wave);
    expect(after.dx, greaterThan(before.dx));
    expect(after.dy, lessThan(before.dy));
    await tester.drag(wave, const Offset(-500, -900));
    await tester.pump();
    expect(tester.getTopLeft(wave), const Offset(8, 8));
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump();
    await tap(find.bySemanticsLabel('Open Mic preview'));
    await tap(find.byTooltip('Discussion chat'));
    expect(find.text('Hello'), findsOneWidget);
    key.currentState!.pop();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump();
    expect(find.text('Lower hand'), findsOneWidget);
    await tap(find.text('Leave preview'));
    expect(find.byKey(const ValueKey('peers-talk-wave')), findsNothing);
  });

  testWidgets('all tabs fit and host simulation keeps a single host', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: PeersTalkEntry())),
    );
    Future<void> tap(Finder f) async {
      await tester.tap(f);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 650));
      await tester.pump();
    }

    await tap(find.text('Group Discussion'));
    for (final label in [
      'Live now',
      'Upcoming',
      'My discussions',
    ]) {
      expect(find.text(label).hitTestable(), findsOneWidget);
    }
    await tap(find.text('Open Mic'));
    await tap(find.text('Join as listener'));
    await tap(find.byTooltip('Discussion options'));
    await tap(find.text('Switch preview role'));
    await tap(find.text('host'));
    expect(find.text('Host'), findsOneWidget);
    expect(find.text('Unmute'), findsOneWidget);
    await tap(find.byTooltip('Discussion options'));
    await tap(find.text('Simulate hand request'));
    expect(find.text('Raised hands · 1'), findsOneWidget);
    expect(find.text('On stage · 4'), findsOneWidget);
    await tap(find.widgetWithText(ActionChip, 'Dev'));
    await tap(find.text('Approve hand'));
    expect(find.text('Raised hands · 0'), findsOneWidget);
    expect(find.text('On stage · 4'), findsOneWidget);
    await tap(find.text('Leave preview'));
  });
}
