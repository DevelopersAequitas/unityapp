import 'package:flutter_test/flutter_test.dart';
import 'package:unity_app/features/scan_card/data/models/business_card_model.dart';
import 'package:unity_app/features/scan_card/domain/entities/business_card_entity.dart';
import 'package:unity_app/features/scan_card/domain/entities/card_details.dart';

void main() {
  String link(String slug) => 'https://link/$slug';

  test('reads a card and falls back to a built link', () {
    final c = BusinessCardModel.fromJson(
      {
        'id': 7,
        'slug': 'abc',
        'name': 'Ravi Shah',
        'job_title': 'Director',
        'company': 'Shah Traders',
        'phone': '98765',
        'source': 'mine',
        'saved_at': '2026-03-01T10:00:00Z',
      },
      fallback: CardSource.scanned,
      linkFor: link,
    );
    expect(c.id, '7');
    expect(c.source, CardSource.mine);
    expect(c.shareUrl, 'https://link/abc');
    expect(c.details.headline, 'Director, Shah Traders');
    expect(c.savedAt, isNotNull);
  });

  test('keeps the server link and uses the fallback source', () {
    final c = BusinessCardModel.fromJson(
      {'id': '1', 'slug': 's', 'name': 'A', 'share_url': 'https://x/y'},
      fallback: CardSource.scanned,
      linkFor: link,
    );
    expect(c.shareUrl, 'https://x/y');
    expect(c.source, CardSource.scanned);
  });

  test('writes trimmed details', () {
    final j = BusinessCardModel.toJson(
      const CardDetails(name: '  Ravi ', phone: ' 98765 '),
    );
    expect(j['name'], 'Ravi');
    expect(j['phone'], '98765');
    expect(j['company'], '');
  });

  test('finds a list however the server wraps it', () {
    final item = {'id': 1};
    expect(BusinessCardModel.list([item]), [item]);
    expect(
      BusinessCardModel.list({
        'data': [item],
      }),
      [item],
    );
    expect(
      BusinessCardModel.list({
        'data': {
          'items': [item],
        },
      }),
      [item],
    );
    expect(
      BusinessCardModel.list({
        'items': [item],
      }),
      [item],
    );
    expect(BusinessCardModel.list(null), isEmpty);
  });

  test('finds one card with or without a data wrapper', () {
    expect(
      BusinessCardModel.one({
        'data': {'id': 1},
      }),
      {'id': 1},
    );
    expect(BusinessCardModel.one({'id': 2}), {'id': 2});
    expect(() => BusinessCardModel.one('nope'), throwsFormatException);
  });
}
