import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:unity/features/voice_input/data/repositories/voice_repository_impl.dart';

void main() {
  group('VoiceRepositoryImpl Tests', () {
    final repository = VoiceRepositoryImpl();

    test('should correct common brand names and grammar issues', () async {
      const input =
          "Peers Global unity is the world first community of Corporation platform where business owner and companies and professional come together to connect collaborate in grow it in powers member to share Idea building meaning full partnership and S4 new business opportunity.";

      final output = await repository.processTranscription(
        text: input,
        audioPath: '',
        action: 'improve_grammar',
      );

      debugPrint('Original: $input');
      debugPrint('Corrected: $output');

      // Check key corrections
      expect(output, contains('Peers Global Unity'));
      expect(output, contains("world's first"));
      expect(output, contains('community collaboration platform'));
      expect(output, contains('business owners, entrepreneurs,'));
      expect(output, contains('professionals come together'));
      expect(output, contains('connect, collaborate, and grow. It empowers'));
      expect(output, contains('members to'));
      expect(output, contains('share ideas, build meaningful'));
      expect(
        output,
        contains('meaningful partnerships, explore new business opportunities'),
      );
    });
  });
}
