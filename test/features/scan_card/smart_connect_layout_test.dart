import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:unity_app/features/scan_card/presentation/bloc/card_camera_cubit.dart';
import 'package:unity_app/features/scan_card/presentation/bloc/card_read_cubit.dart';
import 'package:unity_app/features/scan_card/presentation/utils/card_read_failure.dart';
import 'package:unity_app/features/scan_card/presentation/utils/card_camera.dart';
import 'package:unity_app/features/scan_card/presentation/utils/card_follow_up.dart';
import 'package:unity_app/features/scan_card/presentation/widgets/card_after_save_section.dart';
import 'package:unity_app/features/scan_card/presentation/widgets/card_review_image.dart';
import 'package:unity_app/features/scan_card/presentation/widgets/card_saved_sheet.dart';
import 'package:unity_app/features/scan_card/presentation/widgets/card_scan_controls.dart';
import 'package:unity_app/features/scan_card/presentation/widgets/card_scan_overlay.dart';

class _Camera implements CardCamera {
  @override
  Future<CardCameraStart> start() async => CardCameraStart.started;
  @override
  Widget preview() => const SizedBox();
  @override
  Size get previewSize => const Size(3, 4);
  @override
  Future<void> setTorch(bool on) async {}
  @override
  Future<String> takePicture() async => '/tmp/a.jpg';
  @override
  Future<void> dispose() async {}
}

/// A narrow phone with the largest text, in light and dark, to catch overflow.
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
      home: Scaffold(body: SingleChildScrollView(child: child)),
    ),
  );
}

void main() {
  for (final dark in [false, true]) {
    final mode = dark ? 'dark' : 'light';

    testWidgets('scan controls fit, and Capture is always offered ($mode)', (
      t,
    ) async {
      final cubit = CardCameraCubit(_Camera())..start();
      await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await _pump(
        t,
        BlocProvider.value(
          value: cubit,
          child: SizedBox(
            height: 300,
            child: CardScanControls(onCapture: () {}, onGallery: () {}),
          ),
        ),
        dark: dark,
      );
      expect(t.takeException(), isNull);
      expect(find.text('Capture'), findsOneWidget);
      expect(
        find.text('Place the business card inside the frame.'),
        findsOneWidget,
      );
      await cubit.close();
    });

    testWidgets('reading and every failure message fit ($mode)', (t) async {
      final states = [
        const CardReadState(CardReadStatus.reading),
        const CardReadState(CardReadStatus.empty),
        for (final f in CardReadFailure.values)
          CardReadState(CardReadStatus.failed, f),
      ];
      for (final state in states) {
        await _pump(
          t,
          SizedBox(
            height: 560,
            child: CardScanOverlay(
              state: state,
              imagePath: '/no/such/photo.jpg',
              onTryAgain: () {},
              onRetake: () {},
              onTypeIn: () {},
            ),
          ),
          dark: dark,
        );
        expect(
          t.takeException(),
          isNull,
          reason: '${state.status} ${state.failure}',
        );
      }
    });

    testWidgets('the follow-up and phone options fit ($mode)', (t) async {
      final followUp = ValueNotifier(CardFollowUp.none);
      final toPhone = ValueNotifier(false);
      addTearDown(followUp.dispose);
      addTearDown(toPhone.dispose);
      await _pump(
        t,
        CardAfterSaveSection(followUp: followUp, toPhone: toPhone),
        dark: dark,
      );
      expect(t.takeException(), isNull);
      // The phone contact is off unless the member turns it on.
      expect(toPhone.value, isFalse);
      await t.tap(find.text('Tomorrow'));
      expect(followUp.value, CardFollowUp.tomorrow);
    });

    testWidgets(
      'the card photo block fits even when the file is missing ($mode)',
      (t) async {
        await _pump(
          t,
          CardReviewImage(path: '/no/such/file.jpg', onRetake: () {}),
          dark: dark,
        );
        expect(t.takeException(), isNull);
      },
    );
  }

  testWidgets('the success sheet leads with Scan Another', (t) async {
    t.view.physicalSize = const Size(360, 720);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    CardNextStep? chosen;
    await t.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () async => chosen = await CardSavedSheet.show(
                context,
                name: 'Ravi Shah',
              ),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await t.tap(find.text('open'));
    await t.pumpAndSettle();
    expect(find.text('Contact Saved Successfully'), findsOneWidget);
    expect(find.text('Scan Another'), findsOneWidget);
    expect(find.text('View Contact'), findsOneWidget);
    expect(find.text('Done'), findsOneWidget);
    await t.tap(find.text('Scan Another'));
    await t.pumpAndSettle();
    expect(chosen, CardNextStep.scanAnother);
    expect(t.takeException(), isNull);
  });
}
