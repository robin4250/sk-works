import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:sk_works/startup/overlapping_read.dart';

void main() {
  test(
    'independent company read starts while onboarding is still pending',
    () async {
      final onboarding = Completer<void>(), company = Completer<int>();
      var companyStarted = false;
      final read = OverlappingRead(() {
        companyStarted = true;
        return company.future;
      });
      expect(companyStarted, isTrue);
      expect(onboarding.isCompleted, isFalse);
      company.complete(7);
      onboarding.complete();
      await onboarding.future;
      expect(await read.value, 7);
    },
  );
  test(
    'failure required by routing is preserved, never converted to success',
    () async {
      final error = StateError('membership unavailable');
      final read = OverlappingRead<int>(() => Future.error(error));
      await expectLater(read.value, throwsA(same(error)));
    },
  );
  test(
    'unused speculative failure does not escape an earlier onboarding route',
    () async {
      OverlappingRead<int>(() => Future.error(StateError('unused')));
      OverlappingRead<int>(() => throw StateError('synchronous unused'));
      await Future<void>.delayed(Duration.zero);
    },
  );
}
