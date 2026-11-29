import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:sk_works/international/language_controller.dart';
import 'package:sk_works/international/language_pack_registry.dart';
import 'package:sk_works/features/payroll/basis_earnings88/basis_missing_messages88.dart';

void main() {
  test(
    'coverage, unsupported source and busy reasons are actionable in Japanese and English without exposing codes',
    () {
      final old = SkoLanguageController.pack.value;
      addTearDown(() => SkoLanguageController.pack.value = old);
      const codes = [
        'basis_hour_coverage_insufficient',
        'basis_hour_coverage_mismatch',
        'basis_trade_source_unsupported',
        'basis_target_busy_retry',
        'basis_registry_busy_retry',
        'basis_future_origin_missing',
      ];
      for (final lang in ['ja', 'en']) {
        SkoLanguageController.pack.value = LanguagePackRegistry.resolve(lang);
        for (final code in codes) {
          final text = basisMissingMessage88(code);
          expect(text.isNotEmpty, true);
          expect(text.contains(code), false);
          expect(
            basisKnownFailureMessage88(
                  PostgrestException(message: code, code: '22023'),
                ) ==
                text,
            true,
          );
        }
        expect(
          basisMissingMessage88(codes[0]),
          contains(lang == 'ja' ? '時間数' : 'hours'),
        );
        expect(
          basisMissingMessage88(codes[1]),
          contains(lang == 'ja' ? '勤怠' : 'Recorded'),
        );
        expect(
          basisMissingMessage88(codes[3]),
          contains(lang == 'ja' ? '再読み込み' : 'reload'),
        );
      }
    },
  );
}
