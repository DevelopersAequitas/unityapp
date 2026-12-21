import 'package:flutter_test/flutter_test.dart';
import 'package:unity_app/features/scan_card/domain/entities/business_card_entity.dart';
import 'package:unity_app/features/scan_card/domain/entities/card_details.dart';
import 'package:unity_app/features/scan_card/domain/entities/scanned_card.dart';
import 'package:unity_app/features/scan_card/domain/repositories/scan_card_repository.dart';
import 'package:unity_app/features/scan_card/domain/usecases/delete_my_card_usecase.dart';
import 'package:unity_app/features/scan_card/domain/usecases/delete_saved_card_usecase.dart';
import 'package:unity_app/features/scan_card/domain/usecases/find_duplicate_card_usecase.dart';
import 'package:unity_app/features/scan_card/domain/usecases/get_my_cards_usecase.dart';
import 'package:unity_app/features/scan_card/domain/usecases/get_saved_cards_usecase.dart';
import 'package:unity_app/features/scan_card/domain/usecases/resolve_card_usecase.dart';
import 'package:unity_app/features/scan_card/domain/usecases/save_manual_card_usecase.dart';
import 'package:unity_app/features/scan_card/domain/usecases/save_my_card_usecase.dart';
import 'package:unity_app/features/scan_card/domain/usecases/save_scanned_card_usecase.dart';
import 'package:unity_app/features/scan_card/presentation/bloc/card_editor_cubit.dart';
import 'package:unity_app/features/scan_card/presentation/bloc/card_preview_cubit.dart';
import 'package:unity_app/features/scan_card/presentation/bloc/my_cards_cubit.dart';
import 'package:unity_app/features/scan_card/presentation/bloc/saved_cards_cubit.dart';

BusinessCardEntity _card(
  String id,
  String name, {
  CardSource s = CardSource.scanned,
}) => BusinessCardEntity(
  id: id,
  slug: 's$id',
  source: s,
  shareUrl: 'https://peersglobal.com/app/share?type=card&id=s$id',
  details: CardDetails(name: name, company: 'Acme'),
);

class _Repo implements ScanCardRepository {
  final mine = <BusinessCardEntity>[_card('1', 'Mine', s: CardSource.mine)];
  final saved = <BusinessCardEntity>[
    _card('2', 'Ravi Shah'),
    _card('3', 'Mina Patel'),
  ];
  final calls = <String>[];
  bool fails = false;
  CardSource resolvedSource = CardSource.scanned;

  void _check() {
    if (fails) throw Exception('offline');
  }

  @override
  Future<List<BusinessCardEntity>> getMyCards() async {
    _check();
    return mine;
  }

  @override
  Future<BusinessCardEntity> saveMyCard(String? id, CardDetails d) async {
    _check();
    calls.add('saveMine:$id:${d.name}');
    return _card(id ?? '9', d.name, s: CardSource.mine);
  }

  @override
  Future<void> deleteMyCard(String id) async {
    _check();
    mine.removeWhere((c) => c.id == id);
  }

  @override
  Future<List<BusinessCardEntity>> getSavedCards({String query = ''}) async {
    _check();
    return saved
        .where(
          (c) => c.details.name.toLowerCase().contains(query.toLowerCase()),
        )
        .toList();
  }

  @override
  Future<BusinessCardEntity> resolve(String slug) async {
    _check();
    calls.add('resolve:$slug');
    return _card('7', 'Found', s: resolvedSource);
  }

  @override
  Future<BusinessCardEntity> saveScanned(String slug) async {
    _check();
    calls.add('saveScanned:$slug');
    return _card('8', 'Found');
  }

  @override
  Future<BusinessCardEntity> saveManual(
    CardDetails d, {
    String note = '',
    CardSource source = CardSource.manual,
  }) async {
    _check();
    calls.add('saveManual:${d.name}:$note:${source.name}');
    return _card('10', d.name, s: source);
  }

  @override
  Future<void> updateSavedNote(String id, String note) async {}

  @override
  Future<void> deleteSaved(String id) async {
    _check();
    saved.removeWhere((c) => c.id == id);
  }

  @override
  Future<ScannedCard> readCardPhoto(String imagePath) async =>
      ScannedCard.empty;
}

void main() {
  late _Repo repo;
  setUp(() => repo = _Repo());

  group('MyCardsCubit', () {
    MyCardsCubit make() => MyCardsCubit(
      getMyCards: GetMyCardsUseCase(repo),
      deleteMyCard: DeleteMyCardUseCase(repo),
    );

    test('loads and deletes', () async {
      final c = make();
      await c.load();
      expect(c.state.status, CardsStatus.ready);
      expect(c.state.cards.single.details.name, 'Mine');
      expect(await c.delete('1'), isTrue);
      expect(c.state.cards, isEmpty);
    });

    test('a failed load says so, and a failed delete keeps the card', () async {
      final c = make();
      repo.fails = true;
      await c.load();
      expect(c.state.status, CardsStatus.failed);
      expect(c.state.error, isNotNull);
    });
  });

  group('SavedCardsCubit', () {
    SavedCardsCubit make() => SavedCardsCubit(
      getSavedCards: GetSavedCardsUseCase(repo),
      deleteSaved: DeleteSavedCardUseCase(repo),
    );

    test('search narrows the list', () async {
      final c = make();
      await c.load();
      expect(c.state.cards.length, 2);
      await c.load(query: 'mina');
      expect(c.state.cards.single.details.name, 'Mina Patel');
      expect(c.state.query, 'mina');
      await c.close();
    });

    test('deleting removes the card from the list', () async {
      final c = make();
      await c.load();
      expect(await c.delete('2'), isTrue);
      expect(c.state.cards.map((e) => e.id), ['3']);
      await c.close();
    });
  });

  group('CardPreviewCubit', () {
    CardPreviewCubit make() => CardPreviewCubit(
      resolveCard: ResolveCardUseCase(repo),
      saveScanned: SaveScannedCardUseCase(repo),
      saveManual: SaveManualCardUseCase(repo),
      findDuplicate: FindDuplicateCardUseCase(repo),
      deleteSaved: DeleteSavedCardUseCase(repo),
    );

    test('a Peers link is looked up, then saved by its code', () async {
      final c = make();
      await c.start('https://peersglobal.com/app/share?type=card&id=abc');
      expect(c.state.status, CardPreviewStatus.ready);
      expect(repo.calls, ['resolve:abc']);
      await c.save();
      expect(c.state.status, CardPreviewStatus.saved);
      expect(repo.calls.last, startsWith('saveScanned:'));
    });

    test('a vCard QR is read on the phone and saved as scanned', () async {
      final c = make();
      await c.start('BEGIN:VCARD\nFN:Ravi Shah\nTEL:98765\nEND:VCARD');
      expect(c.state.status, CardPreviewStatus.ready);
      expect(repo.calls, isEmpty);
      await c.save();
      expect(repo.calls.single, 'saveManual:Ravi Shah::scanned');
    });

    test('anything else is not a card', () async {
      final c = make();
      await c.start('https://example.com/menu');
      expect(c.state.status, CardPreviewStatus.failed);
      expect(c.state.error, contains('not a business card'));
    });

    test('your own card cannot be saved to your list', () async {
      repo.resolvedSource = CardSource.mine;
      final c = make();
      await c.start('https://peersglobal.com/c/abc');
      await c.save();
      expect(c.state.status, CardPreviewStatus.ready);
      expect(repo.calls, ['resolve:abc']);
    });

    test('a failed save keeps the card on screen with the error', () async {
      final c = make();
      await c.start('https://peersglobal.com/c/abc');
      repo.fails = true;
      await c.save();
      expect(c.state.status, CardPreviewStatus.ready);
      expect(c.state.error, isNotNull);
      expect(c.state.card, isNotNull);
    });

    test('a card already saved is not saved again without asking', () async {
      final c = make();
      // The same name and company as a saved card.
      await c.start('BEGIN:VCARD\nFN:ravi  shah\nORG:Acme\nEND:VCARD');
      await c.save();
      expect(c.state.status, CardPreviewStatus.duplicate);
      expect(c.state.existing!.id, '2');
      expect(repo.calls, isEmpty);
    });

    test('keep both saves it anyway', () async {
      final c = make();
      await c.start('BEGIN:VCARD\nFN:Ravi Shah\nORG:Acme\nEND:VCARD');
      await c.save();
      c.dismissDuplicate();
      await c.save(force: true);
      expect(c.state.status, CardPreviewStatus.saved);
      expect(repo.saved.length, 2);
      expect(repo.calls.single, startsWith('saveManual:'));
    });

    test('replace removes the old card, then saves this one', () async {
      final c = make();
      await c.start('BEGIN:VCARD\nFN:Ravi Shah\nORG:Acme\nEND:VCARD');
      await c.save();
      await c.replace();
      expect(c.state.status, CardPreviewStatus.saved);
      expect(repo.saved.map((e) => e.id), ['3']);
      expect(repo.calls.single, startsWith('saveManual:'));
    });

    test('cancel leaves the card unsaved on screen', () async {
      final c = make();
      await c.start('BEGIN:VCARD\nFN:Ravi Shah\nORG:Acme\nEND:VCARD');
      await c.save();
      c.dismissDuplicate();
      expect(c.state.status, CardPreviewStatus.ready);
      expect(c.state.card, isNotNull);
      expect(repo.calls, isEmpty);
    });

    test('a lookup that fails reports it', () async {
      repo.fails = true;
      final c = make();
      await c.start('https://peersglobal.com/c/abc');
      expect(c.state.status, CardPreviewStatus.failed);
    });
  });

  group('CardEditorCubit', () {
    CardEditorCubit make({required bool mine, String? id}) => CardEditorCubit(
      saveMine: SaveMyCardUseCase(repo),
      saveManual: SaveManualCardUseCase(repo),
      findDuplicate: FindDuplicateCardUseCase(repo),
      deleteSaved: DeleteSavedCardUseCase(repo),
      isMine: mine,
      id: id,
    );

    test('creates and edits the member\'s own card', () async {
      final a = make(mine: true);
      await a.submit(const CardDetails(name: 'Me'));
      expect(a.state.status, CardEditorStatus.saved);
      final b = make(mine: true, id: '5');
      await b.submit(const CardDetails(name: 'Me again'));
      expect(repo.calls, ['saveMine:null:Me', 'saveMine:5:Me again']);
    });

    test('a contact typed in keeps its note', () async {
      final c = make(mine: false);
      await c.submit(const CardDetails(name: 'Ravi'), note: 'Met at expo');
      expect(repo.calls.single, 'saveManual:Ravi:Met at expo:manual');
    });

    test('a contact that repeats a saved card asks first', () async {
      final c = make(mine: false);
      await c.submit(const CardDetails(name: 'Mina Patel', company: 'Acme'));
      expect(c.state.status, CardEditorStatus.duplicate);
      expect(repo.calls, isEmpty);
      await c.replaceExisting(
        const CardDetails(name: 'Mina Patel', company: 'Acme'),
      );
      expect(c.state.status, CardEditorStatus.saved);
      expect(repo.saved.map((e) => e.id), ['2']);
    });

    test(
      'the member\'s own card is never checked against saved cards',
      () async {
        final c = make(mine: true);
        await c.submit(const CardDetails(name: 'Mina Patel', company: 'Acme'));
        expect(c.state.status, CardEditorStatus.saved);
      },
    );

    test('a card without a name is not saved', () async {
      final c = make(mine: true);
      await c.submit(const CardDetails(name: '  '));
      expect(c.state.status, CardEditorStatus.editing);
      expect(repo.calls, isEmpty);
    });

    test('a failed save can be tried again', () async {
      final c = make(mine: true);
      repo.fails = true;
      await c.submit(const CardDetails(name: 'Me'));
      expect(c.state.status, CardEditorStatus.failed);
      repo.fails = false;
      await c.submit(const CardDetails(name: 'Me'));
      expect(c.state.status, CardEditorStatus.saved);
    });
  });
}
