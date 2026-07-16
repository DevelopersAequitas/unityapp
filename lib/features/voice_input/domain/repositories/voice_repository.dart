abstract class VoiceRepository {
  /// Processes raw transcript text using an AI model (e.g. grammar improvement, punctuation, filler removal).
  ///
  /// Currently operates as a mock, ready for direct API integration.
  Future<String> processTranscription({
    required String text,
    required String audioPath,
    required String action,
  });
}
