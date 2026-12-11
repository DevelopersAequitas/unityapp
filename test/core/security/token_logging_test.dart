import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:unity_app/core/cache/cache_store.dart';
import 'package:unity_app/core/utils/secret_redactor.dart';
import 'package:unity_app/features/auth/data/datasources/auth_local_datasource.dart';
import 'package:unity_app/features/auth/data/models/user_model.dart';

/// Regression tests for QA finding SEC-LOG-01 (P1): the bearer token and FCM
/// device token were written to logcat in clear text via `debugPrint`, which
/// still emits output in release builds.

class _MemoryCache extends Fake implements CacheStore {
  final Map<String, Map<String, dynamic>> boxes = {};

  @override
  Future<void> set(String boxName, String key, dynamic value) async {
    boxes.putIfAbsent(boxName, () => {})[key] = value;
  }
}

void main() {
  const secretToken = '1234|SuperSecretBearerTokenValue_abcdef0123456789';

  group('SecretRedactor', () {
    test('never returns the secret itself', () {
      expect(SecretRedactor.mask(secretToken), isNot(contains('SuperSecret')));
      expect(SecretRedactor.mask(secretToken), isNot(contains(secretToken)));
    });

    test('handles null, empty and very short secrets', () {
      expect(SecretRedactor.mask(null), '<none>');
      expect(SecretRedactor.mask(''), '<none>');
      expect(SecretRedactor.mask('abc'), '***');
      expect(SecretRedactor.mask('12345678'), '***');
    });

    test('keeps only the last 4 characters and the length', () {
      expect(SecretRedactor.mask('abcdefghijkl'), '***ijkl (len=12)');
    });
  });

  group('AuthLocalDataSource.saveAuthData', () {
    late List<String?> logged;
    late DebugPrintCallback original;

    setUp(() {
      logged = [];
      original = debugPrint;
      debugPrint = (String? message, {int? wrapWidth}) => logged.add(message);
    });

    tearDown(() => debugPrint = original);

    test('does not write the raw bearer token to the log', () async {
      final ds = AuthLocalDataSourceImpl(cacheStore: _MemoryCache());
      await ds.saveAuthData(
        user: const UserModel(id: '1', email: 'qa@example.com'),
        token: secretToken,
      );

      final output = logged.join('\n');
      expect(output, isNot(contains(secretToken)));
      expect(output, isNot(contains('SuperSecret')));
    });
  });

  group('source guard', () {
    // Matches a print/debugPrint call that interpolates a credential-like
    // variable. `SecretRedactor` usage is the only allowed way to log one.
    final printCall = RegExp(r'\b(debugPrint|print)\(');
    final secretInterpolation = RegExp(
      r'\$\{?\s*(cached\.token|token|fcmToken|newToken|oldToken|accessToken|authToken|password)\b',
    );
    final bearerLiteral = RegExp(r'Bearer\s*\$');

    test('no source file prints a raw token, FCM token or password', () {
      final offenders = <String>[];
      for (final entity in Directory('lib').listSync(recursive: true)) {
        if (entity is! File || !entity.path.endsWith('.dart')) continue;
        final lines = entity.readAsLinesSync();
        for (var i = 0; i < lines.length; i++) {
          final line = lines[i];
          if (!printCall.hasMatch(line)) continue;
          if (line.contains('SecretRedactor')) continue;
          if (secretInterpolation.hasMatch(line) ||
              bearerLiteral.hasMatch(line)) {
            offenders.add('${entity.path}:${i + 1}: ${line.trim()}');
          }
        }
      }
      expect(
        offenders,
        isEmpty,
        reason: 'Credentials must be logged via SecretRedactor.mask() only:\n'
            '${offenders.join('\n')}',
      );
    });
  });
}
