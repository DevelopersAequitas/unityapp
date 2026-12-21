import 'dart:convert';
import 'dart:io';
import '../../../../core/constants/app_environment.dart';
import '../../domain/entities/business_card_entity.dart';
import '../../domain/entities/card_details.dart';
import '../../domain/entities/scanned_card.dart';
import '../../domain/repositories/scan_card_repository.dart';
import '../datasources/scan_card_local_notes.dart';
import '../datasources/scan_card_remote_datasource.dart';
import '../models/business_card_model.dart';
import '../models/card_genie_parser.dart';

class ScanCardRepositoryImpl implements ScanCardRepository {
  final ScanCardRemoteDataSource remote;
  final ScanCardLocalNotes notes;

  ScanCardRepositoryImpl({required this.remote, ScanCardLocalNotes? notes})
    : notes = notes ?? ScanCardLocalNotes();

  BusinessCardEntity _card(Map<String, dynamic> json, CardSource fallback) =>
      BusinessCardModel.fromJson(
        json,
        fallback: fallback,
        linkFor: AppEnvironment.getCardDeepLink,
      );

  @override
  Future<List<BusinessCardEntity>> getMyCards() async => [
    for (final j in await remote.myCards()) _card(j, CardSource.mine),
  ];

  @override
  Future<BusinessCardEntity> saveMyCard(
    String? id,
    CardDetails details,
  ) async => _card(await remote.saveMine(id, details), CardSource.mine);

  @override
  Future<void> deleteMyCard(String id) => remote.deleteMine(id);

  @override
  Future<List<BusinessCardEntity>> getSavedCards({String query = ''}) async {
    final cards = [
      for (final j in await remote.savedCards(query))
        _card(j, CardSource.scanned),
    ];
    return [for (final c in cards) await _withPhoneNote(c)];
  }

  /// The note on the phone wins over the server's, because it is the newer
  /// one when the server could not be reached.
  Future<BusinessCardEntity> _withPhoneNote(BusinessCardEntity c) async {
    final local = await notes.get(c.id);
    if (local == null || local == c.note) return c;
    return BusinessCardEntity(
      id: c.id,
      slug: c.slug,
      details: c.details,
      source: c.source,
      shareUrl: c.shareUrl,
      note: local,
      savedAt: c.savedAt,
    );
  }

  @override
  Future<BusinessCardEntity> resolve(String slug) async =>
      _card(await remote.publicCard(slug), CardSource.scanned);

  @override
  Future<BusinessCardEntity> saveScanned(String slug) async =>
      _card(await remote.saveScanned(slug), CardSource.scanned);

  @override
  Future<BusinessCardEntity> saveManual(
    CardDetails details, {
    String note = '',
    CardSource source = CardSource.manual,
  }) async => _card(
    await remote.saveManual({
      ...BusinessCardModel.toJson(details),
      'note': note.trim(),
      'source': source == CardSource.scanned ? 'scanned' : 'manual',
    }),
    source,
  );

  @override
  Future<void> updateSavedNote(String id, String note) async {
    final clean = note.trim();
    // Kept on the phone first, so the note is safe whatever the server does.
    await notes.set(id, clean);
    try {
      await remote.updateNote(id, clean);
    } catch (_) {
      // The note is saved on the phone; the server copy can follow later.
    }
  }

  @override
  Future<void> deleteSaved(String id) async {
    await remote.deleteSaved(id);
    await notes.remove(id);
  }

  @override
  Future<ScannedCard> readCardPhoto(String imagePath) async {
    final bytes = await File(imagePath).readAsBytes();
    if (bytes.isEmpty) return ScannedCard.empty;
    final lower = imagePath.toLowerCase();
    final mime = lower.endsWith('.png')
        ? 'image/png'
        : lower.endsWith('.webp')
        ? 'image/webp'
        : 'image/jpeg';
    final answer = await remote.scanBusinessCard(
      'data:$mime;base64,${base64Encode(bytes)}',
    );
    return CardGenieParser.parse(answer);
  }
}
