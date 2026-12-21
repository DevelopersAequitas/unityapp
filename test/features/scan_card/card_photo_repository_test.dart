import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:unity_app/features/scan_card/data/datasources/scan_card_remote_datasource.dart';
import 'package:unity_app/features/scan_card/data/repositories_impl/scan_card_repository_impl.dart';

class _Remote implements ScanCardRemoteDataSource {
  String? sent;
  dynamic answer = {'name': 'Ravi Shah', 'email': 'ravi@shah.in'};
  bool fails = false;

  @override
  Future<dynamic> scanBusinessCard(String imageDataUri) async {
    if (fails) throw Exception('timeout');
    sent = imageDataUri;
    return answer;
  }

  @override
  dynamic noSuchMethod(Invocation i) => throw UnimplementedError();
}

void main() {
  late Directory dir;
  late _Remote remote;
  late ScanCardRepositoryImpl repo;

  setUp(() {
    dir = Directory.systemTemp.createTempSync('card_photo_test');
    remote = _Remote();
    repo = ScanCardRepositoryImpl(remote: remote);
  });

  tearDown(() => dir.deleteSync(recursive: true));

  File photo(String name, List<int> bytes) =>
      File('${dir.path}/$name')..writeAsBytesSync(bytes);

  test('sends the photo as a data URI and reads the answer', () async {
    final bytes = [1, 2, 3, 4];
    final card = await repo.readCardPhoto(photo('a.jpg', bytes).path);
    expect(remote.sent, 'data:image/jpeg;base64,${base64Encode(bytes)}');
    expect(card.details.name, 'Ravi Shah');
  });

  test('the picture type follows the file name', () async {
    await repo.readCardPhoto(photo('a.png', [9]).path);
    expect(remote.sent, startsWith('data:image/png;base64,'));
    await repo.readCardPhoto(photo('a.webp', [9]).path);
    expect(remote.sent, startsWith('data:image/webp;base64,'));
  });

  test('an empty file is not sent at all', () async {
    final card = await repo.readCardPhoto(photo('empty.jpg', []).path);
    expect(card.isEmpty, isTrue);
    expect(remote.sent, isNull);
  });

  test('a failed request is an error the screen can retry', () async {
    remote.fails = true;
    final path = photo('a.jpg', [1]).path;
    await expectLater(repo.readCardPhoto(path), throwsException);
    // The photo is still there for the retry.
    expect(File(path).existsSync(), isTrue);
    remote.fails = false;
    expect((await repo.readCardPhoto(path)).isEmpty, isFalse);
  });

  test('an answer with no card in it is an empty draft', () async {
    remote.answer = {'is_business_card': false};
    expect(
      (await repo.readCardPhoto(photo('a.jpg', [1]).path)).isEmpty,
      isTrue,
    );
  });
}
