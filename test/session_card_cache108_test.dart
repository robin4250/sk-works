import 'package:flutter_test/flutter_test.dart';
import 'package:sk_works/features/home/session_card_cache108.dart';

void main() {
  test(
    'previous display remains available while stale data needs a refresh',
    () {
      final cache = SessionCardCache108<List<String>>();
      final session = Object();
      final now = DateTime.utc(2026, 11, 29);
      cache.save(session, 'company-a', ['previous card'], now);
      expect(
        cache.fresh(session, 'company-a', now.add(const Duration(minutes: 4))),
        isTrue,
      );
      expect(
        cache.fresh(session, 'company-a', now.add(const Duration(minutes: 5))),
        isFalse,
      );
      expect(cache.peek(session, 'company-a')!.value, ['previous card']);
      cache.invalidate(session, 'company-a');
      expect(cache.peek(session, 'company-a'), isNull);
    },
  );

  test('another company or a new login cannot reuse the previous display', () {
    final cache = SessionCardCache108<String>();
    final session = Object();
    final now = DateTime.utc(2026, 11, 29);
    cache.save(session, 'company-a', 'private card', now);
    expect(cache.peek(session, 'company-b'), isNull);
    expect(cache.peek(Object(), 'company-a'), isNull);
    expect(
      cache.fresh(
        session,
        'company-a',
        now.subtract(const Duration(seconds: 1)),
      ),
      isFalse,
    );
  });
}
