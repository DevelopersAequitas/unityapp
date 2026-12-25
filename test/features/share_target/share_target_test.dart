import 'package:flutter_test/flutter_test.dart';
import 'package:unity_app/features/share_target/data/share_target_service.dart';
import 'package:unity_app/features/share_target/domain/entities/shared_item_entity.dart';

void main() {
  test('tells words, photos, videos and documents apart', () {
    SharedItemKind kind(String mime) =>
        ShareTargetService.parse({'path': '/a', 'mime': mime}).kind;
    expect(
      ShareTargetService.parse({'text': 'https://peers.example'}).kind,
      SharedItemKind.text,
    );
    expect(kind('image/png'), SharedItemKind.image);
    expect(kind('video/mp4'), SharedItemKind.video);
    expect(kind('application/pdf'), SharedItemKind.file);
  });

  test('a document can go to chat but not into a post', () {
    final item = ShareTargetService.parse({
      'path': '/a.pdf',
      'mime': 'application/pdf',
    });
    expect(item.canPost, isFalse);
  });

  test('says when a file is too large', () {
    expect(
      () => ShareTargetService.parse({'error': 'too_large'}),
      throwsA(isA<ShareTargetException>()),
    );
  });
}
