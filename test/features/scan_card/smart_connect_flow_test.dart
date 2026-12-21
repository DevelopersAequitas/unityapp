import 'dart:async';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:unity_app/features/scan_card/domain/entities/business_card_entity.dart';
import 'package:unity_app/features/scan_card/domain/entities/card_details.dart';
import 'package:unity_app/features/scan_card/domain/entities/scanned_card.dart';
import 'package:unity_app/features/scan_card/domain/repositories/scan_card_repository.dart';
import 'package:unity_app/features/scan_card/domain/usecases/delete_saved_card_usecase.dart';
import 'package:unity_app/features/scan_card/domain/usecases/find_duplicate_card_usecase.dart';
import 'package:unity_app/features/scan_card/domain/usecases/read_card_photo_usecase.dart';
import 'package:unity_app/features/scan_card/domain/usecases/save_manual_card_usecase.dart';
import 'package:unity_app/features/scan_card/domain/utils/card_validator.dart';
import 'package:unity_app/features/scan_card/presentation/bloc/card_camera_cubit.dart';
import 'package:unity_app/features/scan_card/presentation/bloc/card_read_cubit.dart';
import 'package:unity_app/features/scan_card/presentation/bloc/card_review_cubit.dart';
import 'package:unity_app/features/scan_card/presentation/bloc/smart_connect_cubit.dart';
import 'package:unity_app/features/scan_card/presentation/utils/card_camera.dart';
import 'package:unity_app/features/scan_card/presentation/utils/card_follow_up.dart';

BusinessCardEntity _card(String id, String name, {String note = ''}) =>
    BusinessCardEntity(
      id: id,
      slug: '',
      details: CardDetails(name: name, company: 'Acme', phone: '98765 43210'),
      source: CardSource.scanned,
      note: note,
    );

class _Repo implements ScanCardRepository {
  final saved = <BusinessCardEntity>[];
  final calls = <String>[];
  bool failSave = false;
  Completer<void>? hold;

  @override
  Future<List<BusinessCardEntity>> getSavedCards({String query = ''}) async =>
      saved;

  @override
  Future<BusinessCardEntity> saveManual(
    CardDetails d, {
    String note = '',
    CardSource source = CardSource.manual,
  }) async {
    calls.add('save:${d.name}:$note:${source.name}');
    await hold?.future;
    if (failSave) throw Exception('offline');
    return _card('new', d.name, note: note);
  }

  @override
  Future<void> deleteSaved(String id) async {
    calls.add('delete:$id');
    saved.removeWhere((c) => c.id == id);
  }

  @override
  dynamic noSuchMethod(Invocation i) => throw UnimplementedError();
}

class _Camera implements CardCamera {
  CardCameraStart startResult = CardCameraStart.started;
  bool failShot = false;
  int shots = 0;
  bool disposed = false;
  bool torch = false;

  @override
  Future<CardCameraStart> start() async => startResult;

  @override
  Widget preview() => const SizedBox();

  @override
  Size get previewSize => const Size(3, 4);

  @override
  Future<void> setTorch(bool on) async => torch = on;

  @override
  Future<String> takePicture() async {
    if (failShot) throw Exception('camera');
    shots++;
    return '/tmp/card$shots.jpg';
  }

  @override
  Future<void> dispose() async => disposed = true;
}

/// Stands in for PG Genie: returns a draft, an empty draft, or fails.
class _Reader implements ScanCardRepository {
  ScannedCard card = const ScannedCard(
    details: CardDetails(name: 'Ravi Shah', email: 'ravi@shah.in'),
  );
  bool fails = false;
  int reads = 0;

  @override
  Future<ScannedCard> readCardPhoto(String imagePath) async {
    reads++;
    if (fails) throw Exception('offline');
    return card;
  }

  @override
  dynamic noSuchMethod(Invocation i) => throw UnimplementedError();
}

const _good = CardDetails(
  name: 'Ravi Shah',
  company: 'Shah Traders',
  phone: '+91 98765 43210',
  email: 'ravi@shah.in',
);

void main() {
  group('CardValidator', () {
    test('a name and one way to reach the person are enough', () {
      expect(
        CardValidator.validate(
          const CardDetails(name: 'Ravi', phone: '98765 43210'),
        ),
        isEmpty,
      );
      expect(
        CardValidator.validate(
          const CardDetails(name: 'Ravi', email: 'r@s.in'),
        ),
        isEmpty,
      );
    });

    test('a missing name or contact is explained, by field', () {
      final e = CardValidator.validate(const CardDetails(name: ' '));
      expect(e[CardField.name], isNotNull);
      expect(e[CardField.phone], contains('phone number or an email'));
      expect(e[CardField.email], contains('phone number or an email'));
    });

    test('a bad email or phone is flagged', () {
      final e = CardValidator.validate(
        const CardDetails(name: 'R', email: 'not-an-email', phone: '12'),
      );
      expect(e[CardField.email], contains('email'));
      expect(e[CardField.phone], contains('number'));
    });

    test('other fields may be empty', () {
      expect(
        CardValidator.validate(
          const CardDetails(name: 'R', phone: '98765 43210'),
        ),
        isEmpty,
      );
    });
  });

  test('follow-up dates count from today', () {
    final now = DateTime(2026, 3, 11, 15, 30);
    expect(CardFollowUp.none.dueFrom(now), isNull);
    expect(CardFollowUp.tomorrow.dueFrom(now), DateTime(2026, 3, 12));
    expect(CardFollowUp.threeDays.dueFrom(now), DateTime(2026, 3, 14));
    expect(CardFollowUp.nextWeek.dueFrom(now), DateTime(2026, 3, 18));
  });

  group('CardReviewCubit', () {
    late _Repo repo;
    late List<String> tasks;
    late bool phoneOk;
    bool phoneThrows = false;
    bool taskThrows = false;

    CardReviewCubit make() {
      return CardReviewCubit(
        save: SaveManualCardUseCase(repo),
        findDuplicate: FindDuplicateCardUseCase(repo),
        deleteSaved: DeleteSavedCardUseCase(repo),
        followUpTask: (card, note, due) async {
          if (taskThrows) throw Exception('tasks down');
          tasks.add('${card.name}|$note|${due.day}');
        },
        phoneSave: (card) async {
          if (phoneThrows) throw Exception('denied');
          return phoneOk;
        },
      );
    }

    setUp(() {
      repo = _Repo();
      tasks = [];
      phoneOk = true;
      phoneThrows = false;
      taskThrows = false;
    });

    test('invalid details are not saved and say what is wrong', () async {
      final c = make();
      await c.submit(const CardDetails(name: ''));
      expect(c.state.status, CardReviewStatus.editing);
      expect(c.state.errors[CardField.name], isNotNull);
      expect(repo.calls, isEmpty);
    });

    test('a good card is saved as scanned, with its note', () async {
      final c = make();
      await c.submit(_good, note: 'Gujarat Business Summit 2026');
      expect(c.state.status, CardReviewStatus.saved);
      expect(
        repo.calls.single,
        'save:Ravi Shah:Gujarat Business Summit 2026:scanned',
      );
      expect(c.state.warning, isNull);
      expect(tasks, isEmpty);
    });

    test('a follow-up becomes a task, with the note as context', () async {
      final c = make();
      await c.submit(_good, note: 'Expo', followUp: CardFollowUp.tomorrow);
      expect(tasks.single, startsWith('Ravi Shah|Expo|'));
      expect(c.state.warning, isNull);
    });

    test('a reminder that fails does not undo the saved contact', () async {
      taskThrows = true;
      final c = make();
      await c.submit(_good, followUp: CardFollowUp.nextWeek);
      expect(c.state.status, CardReviewStatus.saved);
      expect(c.state.warning, contains('reminder'));
    });

    test('phone contact permission denied still saves the contact', () async {
      phoneThrows = true;
      final c = make();
      await c.submit(_good, toPhone: true);
      expect(c.state.status, CardReviewStatus.saved);
      expect(c.state.warning, contains('phone contacts'));
      phoneThrows = false;
      phoneOk = false;
      final d = make();
      await d.submit(_good, toPhone: true);
      expect(d.state.warning, contains('phone contacts'));
    });

    test('the phone contact is left alone unless asked', () async {
      phoneOk = false;
      final c = make();
      await c.submit(_good);
      expect(c.state.warning, isNull);
    });

    test(
      'a failed save keeps the member on the form and can be retried',
      () async {
        repo.failSave = true;
        final c = make();
        await c.submit(_good);
        expect(c.state.status, CardReviewStatus.editing);
        expect(c.state.error, isNotNull);
        repo.failSave = false;
        await c.submit(_good);
        expect(c.state.status, CardReviewStatus.saved);
      },
    );

    test('pressing Save twice saves once', () async {
      repo.hold = Completer<void>();
      final c = make();
      final first = c.submit(_good);
      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);
      await c.submit(_good);
      repo.hold!.complete();
      await first;
      expect(repo.calls.where((x) => x.startsWith('save')).length, 1);
    });

    test('a repeated card asks first, and nothing is saved yet', () async {
      repo.saved.add(_card('old', 'Ravi Shah', note: 'Old note'));
      final c = make();
      await c.submit(_good);
      expect(c.state.status, CardReviewStatus.duplicate);
      expect(c.state.existing!.id, 'old');
      expect(repo.calls, isEmpty);
    });

    test('keep both saves it anyway and leaves the old one', () async {
      repo.saved.add(_card('old', 'Ravi Shah'));
      final c = make();
      await c.submit(_good);
      c.dismissDuplicate();
      await c.submit(_good, force: true);
      expect(c.state.status, CardReviewStatus.saved);
      expect(repo.calls.where((x) => x.startsWith('delete')), isEmpty);
    });

    test('replace removes the old card and keeps its note', () async {
      repo.saved.add(_card('old', 'Ravi Shah', note: 'Old note'));
      final c = make();
      await c.submit(_good, note: 'New note');
      await c.replaceExisting(_good, note: 'New note');
      expect(repo.calls, [
        'delete:old',
        'save:Ravi Shah:New note\nOld note:scanned',
      ]);
      expect(c.state.status, CardReviewStatus.saved);
    });

    test('cancel leaves the form and saves nothing', () async {
      repo.saved.add(_card('old', 'Ravi Shah'));
      final c = make();
      await c.submit(_good);
      c.dismissDuplicate();
      expect(c.state.status, CardReviewStatus.editing);
      expect(repo.calls, isEmpty);
    });

    test('notes merge without losing either', () {
      expect(CardReviewCubit.mergeNotes('', 'old'), 'old');
      expect(CardReviewCubit.mergeNotes('new', ''), 'new');
      expect(CardReviewCubit.mergeNotes('same', 'same'), 'same');
      expect(CardReviewCubit.mergeNotes('new', 'old'), 'new\nold');
    });
  });

  group('CardCameraCubit', () {
    test('a denied camera says so, and can be started again', () async {
      final cam = _Camera()..startResult = CardCameraStart.denied;
      final c = CardCameraCubit(cam);
      await c.start();
      expect(c.state.status, CardCameraStatus.denied);
      cam.startResult = CardCameraStart.started;
      await c.start();
      expect(c.state.status, CardCameraStatus.ready);
      await c.close();
    });

    test('only one photo is taken until it is released', () async {
      final cam = _Camera();
      final c = CardCameraCubit(cam);
      await c.start();
      expect(await c.capture(), '/tmp/card1.jpg');
      expect(await c.capture(), isNull);
      expect(cam.shots, 1);
      c.release();
      expect(await c.capture(), '/tmp/card2.jpg');
      await c.close();
    });

    test('a camera failure returns nothing and allows a retry', () async {
      final cam = _Camera()..failShot = true;
      final c = CardCameraCubit(cam);
      await c.start();
      expect(await c.capture(), isNull);
      expect(c.state.isBusy, isFalse);
      cam.failShot = false;
      expect(await c.capture(), isNotNull);
      await c.close();
    });

    test('nothing is taken before the camera is ready', () async {
      final c = CardCameraCubit(_Camera());
      expect(await c.capture(), isNull);
      await c.close();
    });

    test('closing frees the camera, and pausing does too', () async {
      final cam = _Camera();
      final c = CardCameraCubit(cam);
      await c.start();
      await c.pause();
      expect(cam.disposed, isTrue);
      expect(c.state.status, CardCameraStatus.starting);
      await c.close();
    });

    test('the torch toggles while ready', () async {
      final cam = _Camera();
      final c = CardCameraCubit(cam);
      await c.start();
      await c.toggleTorch();
      expect(cam.torch, isTrue);
      expect(c.state.torchOn, isTrue);
      await c.close();
    });
  });

  group('CardReadCubit', () {
    test('a readable card gives a draft', () async {
      final c = CardReadCubit(ReadCardPhotoUseCase(_Reader()));
      final card = await c.read('/tmp/a.jpg');
      expect(card!.details.email, 'ravi@shah.in');
      expect(c.state.status, CardReadStatus.idle);
    });

    test('a photo that is not a card is empty and can be retried', () async {
      final reader = _Reader()..card = ScannedCard.empty;
      final c = CardReadCubit(ReadCardPhotoUseCase(reader));
      expect(await c.read('/tmp/a.jpg'), isNull);
      expect(c.state.status, CardReadStatus.empty);
      reader.card = const ScannedCard(details: CardDetails(name: 'Ravi'));
      expect(await c.read('/tmp/a.jpg'), isNotNull);
    });

    test(
      'a failed read is a state, and the same photo can be read again',
      () async {
        final reader = _Reader()..fails = true;
        final c = CardReadCubit(ReadCardPhotoUseCase(reader));
        expect(await c.read('/tmp/a.jpg'), isNull);
        expect(c.state.status, CardReadStatus.failed);
        reader.fails = false;
        expect(await c.read('/tmp/a.jpg'), isNotNull);
        expect(reader.reads, 2);
      },
    );

    test('a second read while one is running is ignored', () async {
      final c = CardReadCubit(ReadCardPhotoUseCase(_Reader()));
      final first = c.read('/tmp/a.jpg');
      final second = await c.read('/tmp/b.jpg');
      expect(second, isNull);
      expect(await first, isNotNull);
    });
  });

  group('SmartConnectCubit', () {
    test('switching releases one mode before the other starts', () async {
      final c = SmartConnectCubit(SmartConnectMode.card);
      final seen = <SmartConnectMode?>[];
      final sub = c.stream.listen(seen.add);
      await c.select(SmartConnectMode.qr);
      await Future<void>.delayed(Duration.zero);
      await sub.cancel();
      expect(seen, [null, SmartConnectMode.qr]);
      await c.close();
    });

    test('choosing the open mode again does nothing', () async {
      final c = SmartConnectCubit(SmartConnectMode.qr);
      final seen = <SmartConnectMode?>[];
      final sub = c.stream.listen(seen.add);
      await c.select(SmartConnectMode.qr);
      await sub.cancel();
      expect(seen, isEmpty);
      await c.close();
    });
  });
}
