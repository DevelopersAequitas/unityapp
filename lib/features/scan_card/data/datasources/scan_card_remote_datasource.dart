import 'package:dio/dio.dart';
import '../../../../core/constants/api_endpoints.dart';
import '../../../../core/network/dio_client.dart';
import '../../domain/entities/card_details.dart';
import '../models/business_card_model.dart';

abstract class ScanCardRemoteDataSource {
  Future<List<Map<String, dynamic>>> myCards();
  Future<Map<String, dynamic>> saveMine(String? id, CardDetails details);
  Future<void> deleteMine(String id);
  Future<List<Map<String, dynamic>>> savedCards(String query);
  Future<Map<String, dynamic>> publicCard(String slug);
  Future<Map<String, dynamic>> saveScanned(String slug);
  Future<Map<String, dynamic>> saveManual(Map<String, dynamic> body);
  Future<Map<String, dynamic>> updateNote(String id, String note);
  Future<void> deleteSaved(String id);

  /// Sends a card photo (a data URI) to the PG Genie flow and returns its raw
  /// answer.
  Future<dynamic> scanBusinessCard(String imageDataUri);
}

class ScanCardRemoteDataSourceImpl implements ScanCardRemoteDataSource {
  final DioClient dioClient;

  const ScanCardRemoteDataSourceImpl({required this.dioClient});

  @override
  Future<List<Map<String, dynamic>>> myCards() async {
    final r = await dioClient.dio.get(ApiEndpoints.cards);
    return BusinessCardModel.list(r.data);
  }

  @override
  Future<Map<String, dynamic>> saveMine(String? id, CardDetails d) async {
    final body = BusinessCardModel.toJson(d);
    final r = id == null
        ? await dioClient.dio.post(ApiEndpoints.cards, data: body)
        : await dioClient.dio.patch(ApiEndpoints.card(id), data: body);
    return BusinessCardModel.one(r.data);
  }

  @override
  Future<void> deleteMine(String id) async {
    await dioClient.dio.delete(ApiEndpoints.card(id));
  }

  @override
  Future<List<Map<String, dynamic>>> savedCards(String query) async {
    final r = await dioClient.dio.get(
      ApiEndpoints.savedCards,
      queryParameters: {if (query.trim().isNotEmpty) 'q': query.trim()},
    );
    return BusinessCardModel.list(r.data);
  }

  @override
  Future<Map<String, dynamic>> publicCard(String slug) async {
    final r = await dioClient.dio.get(ApiEndpoints.publicCard(slug));
    return BusinessCardModel.one(r.data);
  }

  @override
  Future<Map<String, dynamic>> saveScanned(String slug) async {
    final r = await dioClient.dio.post(
      ApiEndpoints.savedCards,
      data: {'slug': slug},
    );
    return BusinessCardModel.one(r.data);
  }

  @override
  Future<Map<String, dynamic>> saveManual(Map<String, dynamic> body) async {
    final r = await dioClient.dio.post(ApiEndpoints.savedCards, data: body);
    return BusinessCardModel.one(r.data);
  }

  @override
  Future<Map<String, dynamic>> updateNote(String id, String note) async {
    final r = await dioClient.dio.patch(
      ApiEndpoints.savedCard(id),
      data: {'note': note},
    );
    return BusinessCardModel.one(r.data);
  }

  @override
  Future<void> deleteSaved(String id) async {
    await dioClient.dio.delete(ApiEndpoints.savedCard(id));
  }

  /// The AI flow can take a while on a large photo, so it gets a longer wait.
  static final Options _aiOptions = Options(
    sendTimeout: const Duration(seconds: 60),
    receiveTimeout: const Duration(seconds: 90),
  );

  @override
  Future<dynamic> scanBusinessCard(String imageDataUri) async {
    final response = await dioClient.dio.post(
      ApiEndpoints.aiScanBusinessCard,
      data: {'image_url': imageDataUri},
      options: _aiOptions,
    );
    return response.data;
  }
}
