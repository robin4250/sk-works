import 'support/source_contract_matchers.dart' as source_match;
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('secondary auth preserves biometric entry outside server password proof', () {
    final source = File(
      'lib/features/auth/secondary_protected_page.dart',
    ).readAsStringSync();

    expect(source, source_match.code('if (_biometricAvailable && _entryAccess?.requiredByServer != true) ...['));
    expect(
      source,
      isNot(source_match.code('if (_biometricEnabled && _biometricAvailable) ...[')),
    );
    expect(source, contains(r"'sko_secondary_biometric_enabled_$userId'"));
    expect(source, source_match.code('_biometricEnabled = true;'));
    expect(source, source_match.code('!kIsWeb && await _localAuth.isDeviceSupported()'));
    expect(source, source_match.code('Face ID / Touch IDで開く'));
  });
}

