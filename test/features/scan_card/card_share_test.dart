import 'dart:ui';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';
import 'package:unity_app/features/scan_card/domain/entities/business_card_entity.dart';
import 'package:unity_app/features/scan_card/domain/entities/card_details.dart';
import 'package:unity_app/features/scan_card/presentation/utils/card_actions.dart';
import 'package:unity_app/features/scan_card/presentation/utils/card_image_capture.dart';
import 'package:unity_app/features/scan_card/presentation/widgets/business_card_view.dart';

class _TempPaths extends Fake
    with MockPlatformInterfaceMixin
    implements PathProviderPlatform {
  final String dir;
  _TempPaths(this.dir);

  @override
  Future<String?> getTemporaryPath() async => dir;
}

const _details = CardDetails(
  name: 'Ravi Shah',
  jobTitle: 'Director',
  company: 'Shah Traders',
  phone: '+91 98765 43210',
  email: 'ravi@shah.in',
  website: 'www.shah.in',
);

BusinessCardEntity _card({
  CardSource source = CardSource.mine,
  String url = 'https://peersglobal.com/app/share?type=card&id=abc',
}) => BusinessCardEntity(
  id: '1',
  slug: 'abc',
  details: _details,
  source: source,
  shareUrl: url,
);

void main() {
  group('the words shared with a card', () {
    test('your own card says who you are and links to its page', () {
      expect(
        CardActions.message(_card()),
        'Hi, I am Ravi Shah, Director, Shah Traders. Save my card: https://peersglobal.com/app/share?type=card&id=abc',
      );
    });

    test('your own card with no link still reads well', () {
      expect(
        CardActions.message(_card(url: '')),
        'Hi, I am Ravi Shah, Director, Shah Traders.',
      );
    });

    test('someone else\'s card lists their details', () {
      final text = CardActions.message(
        _card(source: CardSource.scanned, url: ''),
      );
      expect(text.split('\n'), [
        'Ravi Shah',
        'Director, Shah Traders',
        '+91 98765 43210',
        'ravi@shah.in',
        'www.shah.in',
      ]);
    });
  });

  group('the card picture', () {
    late Directory dir;
    final original = PathProviderPlatform.instance;

    setUp(() {
      dir = Directory.systemTemp.createTempSync('card_share');
      PathProviderPlatform.instance = _TempPaths(dir.path);
    });

    tearDown(() {
      PathProviderPlatform.instance = original;
      dir.deleteSync(recursive: true);
    });

    testWidgets('is a PNG larger than the card, with room around it', (
      t,
    ) async {
      t.view.physicalSize = const Size(400, 800);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      final controller = CardImageController();
      await t.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Padding(
              padding: const EdgeInsets.all(20),
              child: CardImageBoundary(
                controller: controller,
                child: const BusinessCardView(details: _details),
              ),
            ),
          ),
        ),
      );
      final cardSize = t.getSize(find.byType(BusinessCardView));
      final path = await t.runAsync(controller.saveToFile);
      expect(path, isNotNull);
      final bytes = File(path!).readAsBytesSync();
      // A PNG file starts with these eight bytes.
      expect(bytes.sublist(0, 8), [137, 80, 78, 71, 13, 10, 26, 10]);
      final image = await t.runAsync(() async {
        final codec = await instantiateImageCodec(bytes);
        return (await codec.getNextFrame()).image;
      });
      // Three times the card, because of the sharp pixel ratio, plus the margin.
      expect(
        image!.width,
        (cardSize.width * 3 + CardImageController.padding * 3 * 2).round(),
      );
      expect(image.height, greaterThan(cardSize.height * 3));
    });

    testWidgets(
      'returns nothing, not a crash, when the card is not on screen',
      (t) async {
        final controller = CardImageController();
        await t.pumpWidget(const MaterialApp(home: SizedBox()));
        expect(await t.runAsync(controller.saveToFile), isNull);
      },
    );
  });
}
