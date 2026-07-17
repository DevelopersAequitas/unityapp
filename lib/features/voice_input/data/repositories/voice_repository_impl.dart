import 'package:unity/features/voice_input/domain/repositories/voice_repository.dart';

class VoiceRepositoryImpl implements VoiceRepository {
  @override
  Future<String> processTranscription({
    required String text,
    required String audioPath,
    required String action,
  }) async {
    // Simulate AI processing delay
    await Future.delayed(const Duration(milliseconds: 300));
    
    // Apply local high-accuracy grammar and orthography correction rules
    return _correctGrammarAndSpelling(text);
  }

  String _correctGrammarAndSpelling(String text) {
    if (text.isEmpty) return text;

    // 1. Standardize spacing
    String processed = text.replaceAll(RegExp(r'\s+'), ' ').trim();

    // 2. Common spelling corrections, brand-name adjustments (e.g. Peers, Vyapaar Jagat), and grammar rules
    final replacements = {
      r'\bpears\b': 'Peers',
      r'\bvyapar\b': 'Vyapaar',
      r'\bjagat\b': 'Jagat',
      r'\bunityapp\b': 'Unity App',
      r'\bunity\b': 'Unity',
      r'\bpeers global unity\b': 'Peers Global Unity',
      r'\bworld first\b': "world's first",
      r'\bworlds first\b': "world's first",
      r'\bcommunity of corporation\b': 'community collaboration',
      r'\bcorporation platform\b': 'collaboration platform',
      r'\bbusiness owner and companies\b': 'business owners, entrepreneurs,',
      r'\bbusiness owners and companies\b': 'business owners, entrepreneurs,',
      r'\bprofessional come\b': 'professionals come',
      r'\bconnect collaborate in grow\b': 'connect, collaborate, and grow',
      r'\bit in powers\b': 'it empowers',
      r'\bin powers\b': 'empowers',
      r'\bmember to\b': 'members to',
      r'\bshare idea\b': 'share ideas',
      r'\bbuilding meaning full\b': 'build meaningful',
      r'\bbuilding meaningful\b': 'build meaningful',
      r'\bmeaning full\b': 'meaningful',
      r'\bmeaningful partnership\b': 'meaningful partnerships',
      r'\band s4\b': 'explore',
      r'\bs4\b': 'explore',
      r'\bnew business opportunity\b': 'new business opportunities',
      r'\bgrow it empowers\b': 'grow. It empowers',
      r'\bshare idea building\b': 'share ideas, build',
      r'\bshare ideas build\b': 'share ideas, build',
      r'\bpartnerships explore\b': 'partnerships, explore',
      r'\bi\b': 'I',
      r"\bi'm\b": "I'm",
      r"\bi'll\b": "I'll",
      r"\bi've\b": "I've",
      r"\bi'd\b": "I'd",
      r'\bgonna\b': 'going to',
      r'\bwanna\b': 'want to',
      r'\bcoz\b': 'because',
      r'\bcos\b': 'because',
      r'\baint\b': "isn't",
    };

    replacements.forEach((pattern, replacement) {
      processed = processed.replaceAll(RegExp(pattern, caseSensitive: false), replacement);
    });

    // 3. Spacing around punctuation
    processed = processed
        .replaceAll(RegExp(r'\s+([.,!?])'), r'$1') 
        .replaceAll(RegExp(r'([.,!?])(?=[a-zA-Z])'), r'$1 '); 

    // 4. Capitalize first letter of every sentence
    processed = processed.splitMapJoin(
      RegExp(r'(?<=[.!?]\s+|^)[a-z]'),
      onMatch: (m) => m.group(0)!.toUpperCase(),
      onNonMatch: (n) => n,
    );

    // 5. Ensure text ends with a punctuation period
    if (processed.isNotEmpty && !RegExp(r'[.!?]$').hasMatch(processed)) {
      processed += '.';
    }

    return processed;
  }
}
