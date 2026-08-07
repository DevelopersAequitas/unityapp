import 'package:flutter/foundation.dart';
import 'package:speech_to_text/speech_to_text.dart';

abstract class SpeechRecognitionService {
  Future<bool> initialize({
    required Function(String error) onError,
    required Function(String status) onStatus,
  });
  Future<void> startListening({
    required Function(String words) onResult,
    required Function(String error) onError,
    required Function(String status) onStatus,
  });
  Future<void> stopListening();
  Future<void> cancelListening();
  bool get isListening;
}

class SpeechRecognitionServiceImpl implements SpeechRecognitionService {
  final SpeechToText _speechToText = SpeechToText();
  bool _isInitialized = false;
  String? _resolvedLocale;
  
  Function(String)? _onErrorCallback;
  Function(String)? _onStatusCallback;

  @override
  bool get isListening => _speechToText.isListening;

  @override
  Future<bool> initialize({
    required Function(String error) onError,
    required Function(String status) onStatus,
  }) async {
    _onErrorCallback = onError;
    _onStatusCallback = onStatus;

    if (_isInitialized) return true;
    try {
      _isInitialized = await _speechToText.initialize(
        onError: (val) => _onErrorCallback?.call(val.errorMsg),
        onStatus: (val) => _onStatusCallback?.call(val),
        debugLogging: kDebugMode,
      );
      if (_isInitialized) {
        // Pre-resolve the locale asynchronously to avoid blocking first-time recording start
        _resolveLocale();
      }
      return _isInitialized;
    } catch (e) {
      debugPrint('Error initializing SpeechToText: $e');
      _isInitialized = false;
      return false;
    }
  }

  Future<String> _resolveLocale() async {
    if (_resolvedLocale != null) return _resolvedLocale!;

    String targetLocale = 'en_IN';
    try {
      final locales = await _speechToText.locales();
      final enInLocale = locales.firstWhere(
        (locale) => locale.localeId.toLowerCase().replaceAll('-', '_') == 'en_in',
        orElse: () => locales.firstWhere(
          (locale) => locale.localeId.toLowerCase().startsWith('en_in') || locale.localeId.toLowerCase().startsWith('en-in'),
          orElse: () => locales.firstWhere(
            (locale) => locale.localeId.toLowerCase().startsWith('en'),
            orElse: () => locales.first,
          ),
        ),
      );
      targetLocale = enInLocale.localeId;
      debugPrint('[SpeechRecognitionService] Resolved and cached target locale: $targetLocale');
    } catch (e) {
      debugPrint('[SpeechRecognitionService] Fallback to default locale en_IN: $e');
    }
    _resolvedLocale = targetLocale;
    return targetLocale;
  }

  @override
  Future<void> startListening({
    required Function(String words) onResult,
    required Function(String error) onError,
    required Function(String status) onStatus,
  }) async {
    if (!_isInitialized) {
      final success = await initialize(onError: onError, onStatus: onStatus);
      if (!success) {
        throw Exception("Speech recognition failed to initialize");
      }
    }

    try {
      // Use cached locale or resolve immediately if not ready
      final targetLocale = _resolvedLocale ?? await _resolveLocale();

      await _speechToText.listen(
        onResult: (result) => onResult(result.recognizedWords),
        listenOptions: SpeechListenOptions(
          listenFor: const Duration(minutes: 10),
          pauseFor: const Duration(seconds: 8),
          partialResults: true,
          cancelOnError: false,
          listenMode: ListenMode.dictation,
          localeId: targetLocale,
        ),
      );
    } catch (e) {
      debugPrint('Error starting SpeechToText listening: $e');
      rethrow;
    }
  }

  @override
  Future<void> stopListening() async {
    try {
      await _speechToText.stop();
    } catch (e) {
      debugPrint('Error stopping SpeechToText: $e');
    }
  }

  @override
  Future<void> cancelListening() async {
    try {
      await _speechToText.cancel();
    } catch (e) {
      debugPrint('Error canceling SpeechToText: $e');
    }
  }
}
