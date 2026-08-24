import 'dart:io';
import '../entities/speaker_submission.dart';

abstract class SpeakerRepository {
  Future<List<SpeakerSubmission>> getSubmissions();
  Future<Map<String, dynamic>> submitApplication({
    required SpeakerSubmission submission,
    File? imageFile,
  });
}
