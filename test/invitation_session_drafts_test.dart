import 'package:flutter_test/flutter_test.dart';
import 'package:sk_works/features/people/invitation_session_drafts.dart';

void main() {
  test('capability revocation explicitly destroys every cached recipient', () {
    final cache = InvitationSessionDrafts<String>();
    cache.remember('owner', 'session', 'worker-a', 'secret-a');
    cache.remember('owner', 'session', 'worker-b', 'secret-b');
    cache.clear();
    expect(cache.read('owner', 'session', 'worker-a'), isNull);
    expect(cache.read('owner', 'session', 'worker-b'), isNull);
  });
  test('drafts are isolated by recipient and actor session', () {
    final cache = InvitationSessionDrafts<String>();
    cache.remember('owner', 'session', 'worker-a', 'secret');
    expect(cache.read('owner', 'session', 'worker-a'), 'secret');
    expect(cache.read('owner', 'session', 'worker-b'), isNull);
    expect(cache.read('other', 'session', 'worker-a'), isNull);
    expect(cache.read('owner', 'session', 'worker-a'), isNull);
  });
  test('refresh, logout and thirty minute expiry erase secrets', () {
    var now = DateTime(2026, 11, 21);
    final cache = InvitationSessionDrafts<String>(now: () => now);
    cache.remember('owner', 'session', 'worker', 'secret');
    now = now.add(const Duration(minutes: 29));
    expect(cache.read('owner', 'session', 'worker'), 'secret');
    now = now.add(const Duration(minutes: 1));
    expect(cache.read('owner', 'session', 'worker'), isNull);
    cache.remember('owner', 'session', 'worker', 'secret');
    expect(cache.read('owner', 'new-session', 'worker'), isNull);
    cache.remember('owner', 'new-session', 'worker', 'secret');
    expect(cache.read('', '', 'worker'), isNull);
    expect(cache.read('owner', 'new-session', 'worker'), isNull);
  });
}
