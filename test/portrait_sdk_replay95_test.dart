import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:sk_works/features/auth/sdk_session_replay_baseline.dart';

Map<String, dynamic> data({
  String uid = 'actor',
  String sid = 'one',
  int generation = 1,
}) {
  String part(Object x) =>
      base64Url.encode(utf8.encode(jsonEncode(x))).replaceAll('=', '');
  return jsonDecode(
    jsonEncode({
      'access_token':
          '${part({'alg': 'HS256'})}.${part({'sub': uid, 'session_id': sid, 'iat': generation, 'exp': 4102444800})}.synthetic',
      'refresh_token': 'synthetic-$sid',
      'token_type': 'bearer',
      'expires_in': 3600,
      'user': {
        'id': uid,
        'aud': 'authenticated',
        'created_at': '2026-01-01T00:00:00Z',
        'app_metadata': {},
        'user_metadata': {},
      },
    }),
  );
}

void main() {
  test(
    'exact cold initial clone accepted once while old portrait identity predicate rejects',
    () {
      final captured = Session.fromJson(data())!,
          clone = Session.fromJson(data())!;
      expect(identical(captured, clone), isFalse);
      expect(captured.toJson(), clone.toJson());
      final baseline = SdkSessionReplayBaseline(captured);
      expect(
        baseline.consume(
          AuthState(AuthChangeEvent.initialSession, clone),
          captured,
        ),
        isTrue,
      );
      baseline.close();
      expect(
        baseline.consume(
          AuthState(AuthChangeEvent.initialSession, clone),
          captured,
        ),
        isFalse,
      );
    },
  );
  for (final change in ['UID', 'SID', 'token', 'userMetadata']) {
    test('initial replay changed $change is rejected', () {
      final captured = Session.fromJson(data())!;
      final raw = change == 'UID'
          ? data(uid: 'foreign')
          : change == 'SID'
          ? data(sid: 'other')
          : change == 'token'
          ? data(generation: 2)
          : data();
      if (change == 'userMetadata') {
        (raw['user'] as Map)['user_metadata'] = {'changed': true};
      }
      final event = Session.fromJson(raw)!;
      expect(
        SdkSessionReplayBaseline(
          captured,
        ).consume(AuthState(AuthChangeEvent.initialSession, event), captured),
        isFalse,
      );
    });
  }
  for (final event in [
    AuthChangeEvent.signedIn,
    AuthChangeEvent.tokenRefreshed,
    AuthChangeEvent.signedOut,
  ]) {
    test('different-object live $event is not an initial replay', () {
      final captured = Session.fromJson(data())!,
          clone = Session.fromJson(data())!;
      expect(
        SdkSessionReplayBaseline(
          captured,
        ).consume(AuthState(event, clone), captured),
        isFalse,
      );
    });
  }
  test(
    'current object replaced after capture is rejected even if bytes match',
    () {
      final captured = Session.fromJson(data())!,
          current = Session.fromJson(data())!;
      expect(
        SdkSessionReplayBaseline(
          captured,
        ).consume(AuthState(AuthChangeEvent.initialSession, captured), current),
        isFalse,
      );
    },
  );
  test(
    'close before first event and subsequent unchanged live event remain denied',
    () {
      final captured = Session.fromJson(data())!;
      final closed = SdkSessionReplayBaseline(captured)..close();
      expect(
        closed.consume(
          AuthState(AuthChangeEvent.initialSession, captured),
          captured,
        ),
        isFalse,
      );
      final baseline = SdkSessionReplayBaseline(captured);
      expect(
        baseline.consume(
          AuthState(AuthChangeEvent.initialSession, captured),
          captured,
        ),
        isTrue,
      );
      expect(
        baseline.consume(
          AuthState(AuthChangeEvent.tokenRefreshed, captured),
          captured,
        ),
        isFalse,
      );
    },
  );
}
