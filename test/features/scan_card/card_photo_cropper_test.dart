import 'dart:io';
import 'dart:ui';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:unity_app/features/scan_card/presentation/utils/card_photo_cropper.dart';
import 'package:unity_app/features/scan_card/presentation/utils/card_read_failure.dart';
import 'package:unity_app/features/scan_card/presentation/widgets/card_viewfinder.dart';

void main() {
  group('CardPhotoCropper.fractions', () {
    const m = CardPhotoCropper.margin;

    test(
      'a preview that fits the pane exactly maps the frame straight over',
      () {
        final f = CardPhotoCropper.fractions(
          frame: const Rect.fromLTWH(50, 100, 200, 125),
          pane: const Size(300, 600),
          preview: const Size(300, 600),
          photo: const Size(600, 1200),
        );
        expect(f.left, closeTo(50 / 300 - m, 0.001));
        expect(f.top, closeTo(100 / 600 - m, 0.001));
        expect(f.right, closeTo(250 / 300 + m, 0.001));
        expect(f.bottom, closeTo(225 / 600 + m, 0.001));
      },
    );

    test('a preview wider than the pane has its sides off screen', () {
      // The pane is 300 x 600; the preview is 3:4 so it is scaled to 450 x 600
      // and 75 pixels are cut from each side.
      final f = CardPhotoCropper.fractions(
        frame: const Rect.fromLTWH(0, 100, 300, 200),
        pane: const Size(300, 600),
        preview: const Size(300, 400),
        photo: const Size(300, 400),
      );
      expect(f.left, closeTo(75 / 450 - m, 0.001));
      expect(f.right, closeTo(375 / 450 + m, 0.001));
    });

    test('a photo of a different shape uses its middle', () {
      final f = CardPhotoCropper.fractions(
        frame: const Rect.fromLTWH(0, 0, 300, 600),
        pane: const Size(300, 600),
        preview: const Size(300, 600),
        // Four times as wide in shape (2:1 against 1:2): only the middle quarter
        // of its width was on screen.
        photo: const Size(1200, 600),
      );
      expect(f.left, closeTo(0.375 - m, 0.01));
      expect(f.right, closeTo(0.625 + m, 0.01));
    });

    test('the result never leaves the photo', () {
      final f = CardPhotoCropper.fractions(
        frame: const Rect.fromLTWH(-20, -20, 400, 700),
        pane: const Size(300, 600),
        preview: const Size(300, 600),
        photo: const Size(300, 600),
      );
      expect(f.left, 0);
      expect(f.top, 0);
      expect(f.right, 1);
      expect(f.bottom, 1);
    });

    test('the frame the screen draws matches the one cropped', () {
      const pane = Size(360, 600);
      final frame = CardViewfinder.frameFor(
        pane,
        topInset: 8,
        bottomInset: 200,
      );
      final f = CardPhotoCropper.fractions(
        frame: frame,
        pane: pane,
        preview: const Size(720, 1280),
        photo: const Size(1080, 1920),
      );
      expect(f.width, greaterThan(0.5));
      expect(f.height, lessThan(f.width));
    });
  });

  group('CardPhotoCropper.crop', () {
    late Directory dir;

    setUp(() => dir = Directory.systemTemp.createTempSync('crop_test'));
    tearDown(() => dir.deleteSync(recursive: true));

    test('keeps only the framed part of a real picture', () async {
      // A 200 x 400 picture, left half white and right half black.
      final src = img.Image(width: 200, height: 400);
      img.fill(src, color: img.ColorRgb8(255, 255, 255));
      img.fillRect(
        src,
        x1: 100,
        y1: 0,
        x2: 199,
        y2: 399,
        color: img.ColorRgb8(0, 0, 0),
      );
      final path = '${dir.path}/photo.jpg';
      File(path).writeAsBytesSync(img.encodeJpg(src, quality: 95));

      final out = await CardPhotoCropper.crop(
        path,
        // The left half of the screen.
        frame: const Rect.fromLTWH(0, 0, 100, 400),
        pane: const Size(200, 400),
        preview: const Size(200, 400),
      );
      expect(out, isNot(path));
      final cropped = img.decodeImage(File(out).readAsBytesSync())!;
      expect(cropped.width, lessThan(200));
      // What was kept is the white half, not the black one.
      final px = cropped.getPixel(cropped.width ~/ 4, cropped.height ~/ 2);
      expect(px.r, greaterThan(200));
    });

    test('a file that is not a picture is returned unchanged', () async {
      final path = '${dir.path}/bad.jpg';
      File(path).writeAsStringSync('not an image');
      final out = await CardPhotoCropper.crop(
        path,
        frame: const Rect.fromLTWH(0, 0, 10, 10),
        pane: const Size(100, 100),
        preview: const Size(100, 100),
      );
      expect(out, path);
    });

    test('a missing file is returned unchanged, not a crash', () async {
      final out = await CardPhotoCropper.crop(
        '${dir.path}/none.jpg',
        frame: const Rect.fromLTWH(0, 0, 10, 10),
        pane: const Size(100, 100),
        preview: const Size(100, 100),
      );
      expect(out, endsWith('none.jpg'));
    });
  });

  group('CardReadFailure.from', () {
    DioException err(DioExceptionType t, [int? status]) => DioException(
      requestOptions: RequestOptions(path: '/x'),
      type: t,
      response: status == null
          ? null
          : Response(
              requestOptions: RequestOptions(path: '/x'),
              statusCode: status,
            ),
    );

    test('no connection and slow connections are told apart', () {
      expect(
        CardReadFailure.from(err(DioExceptionType.connectionError)),
        CardReadFailure.noConnection,
      );
      expect(
        CardReadFailure.from(err(DioExceptionType.receiveTimeout)),
        CardReadFailure.slow,
      );
      expect(
        CardReadFailure.from(err(DioExceptionType.connectionTimeout)),
        CardReadFailure.slow,
      );
    });

    test('server answers are explained', () {
      expect(
        CardReadFailure.from(err(DioExceptionType.badResponse, 401)),
        CardReadFailure.signIn,
      );
      expect(
        CardReadFailure.from(err(DioExceptionType.badResponse, 404)),
        CardReadFailure.unavailable,
      );
      expect(
        CardReadFailure.from(err(DioExceptionType.badResponse, 429)),
        CardReadFailure.busy,
      );
      expect(
        CardReadFailure.from(err(DioExceptionType.badResponse, 503)),
        CardReadFailure.busy,
      );
      expect(
        CardReadFailure.from(err(DioExceptionType.badResponse, 422)),
        CardReadFailure.other,
      );
    });

    test('anything else still gets a message', () {
      expect(CardReadFailure.from(Exception('x')), CardReadFailure.other);
      for (final f in CardReadFailure.values) {
        expect(f.title, isNotEmpty);
        expect(f.help, isNotEmpty);
      }
    });
  });
}
