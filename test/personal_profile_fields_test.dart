import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:sk_works/domain/personal_profile_field.dart';
import 'package:sk_works/features/profile/personal_profile_fields_repository.dart';

import 'own_bank_account_repository_test.dart' as fixture;

void main() {
  test('defaults private, trims, omits empty', () {
    final f = PersonalProfileField.parse([
      {'label': ' LINE ', 'value': ' test '},
    ]).single;
    expect(f.toJson(), {'label': 'LINE', 'value': 'test', 'is_public': false});
    expect(
      PersonalProfileField.parse([
        {'label': '', 'value': '', 'is_public': true},
      ]),
      isEmpty,
    );
  });
  test(
    'public projection accepts exact label/value and rejects private extras',
    () {
      expect(
        PersonalProfileField.parse([
          {'label': 'Web', 'value': 'public'},
        ], publicProjection: true).single.isPublic,
        isTrue,
      );
      expect(
        () => PersonalProfileField.parse([
          {'label': 'Web', 'value': 'secret', 'is_public': false},
        ], publicProjection: true),
        throwsFormatException,
      );
      expect(
        () => PersonalProfileField.parse([
          {'label': 'Web', 'value': 'secret', 'phone': 'secret'},
        ], publicProjection: true),
        throwsFormatException,
      );
    },
  );
  test('rejects invalid, incomplete, oversized and control input', () {
    for (final v in [
      {'label': '', 'value': 'x'},
      {'label': 'x', 'value': ''},
      {'label': 'x' * 25, 'value': 'y'},
      {'label': 'x', 'value': 'y' * 161},
      {'label': 'x', 'value': 'y\nz'},
      {'label': 'x', 'value': 'y', 'is_public': 'true'},
      {'label': 'x', 'value': 'y', 'other': 'z'},
    ]) {
      expect(() => PersonalProfileField.parse([v]), throwsFormatException);
    }
    expect(
      () => PersonalProfileField.parse(
        List.generate(4, (_) => {'label': 'x', 'value': 'y'}),
      ),
      throwsFormatException,
    );
    expect(
      PersonalProfileField.parse([
        {'label': '界' * 24, 'value': '😀' * 160},
      ]).single.value.runes.length,
      160,
    );
  });
  test(
    'friend endpoint selects only permitted target without fallback',
    () async {
      final paths = <String>[];
      final client = SupabaseClient(
        'https://profile-fixture.invalid',
        'synthetic',
        authOptions: const AuthClientOptions(autoRefreshToken: false),
        httpClient: MockClient((r) async {
          paths.add(r.url.path.split('/').last);
          return http.Response(
            jsonDecode(r.body)['p_user_id'] == 'allowed'
                ? '[{"label":"Web","value":"public"}]'
                : '[]',
            200,
            headers: {'content-type': 'application/json'},
            request: r,
          );
        }),
      );
      await client.auth.setInitialSession(
        jsonEncode(fixture.session('fields')),
      );
      final repo = PersonalProfileFieldsRepository(client);
      expect((await repo.friendFields('allowed')).single.value, 'public');
      expect(await repo.friendFields('absent'), isEmpty);
      expect(paths, ['friend_profile_fields76', 'friend_profile_fields76']);
      await client.dispose();
    },
  );
  test(
    'save validates before request and preserves explicit public flag',
    () async {
      int requests = 0;
      Map<String, dynamic>? payload;
      final client = SupabaseClient(
        'https://profile-fixture.invalid',
        'synthetic',
        authOptions: const AuthClientOptions(autoRefreshToken: false),
        httpClient: MockClient((r) async {
          requests++;
          payload = jsonDecode(r.body) as Map<String, dynamic>;
          return http.Response(
            jsonEncode(payload!['p_fields']),
            200,
            headers: {'content-type': 'application/json'},
            request: r,
          );
        }),
      );
      await client.auth.setInitialSession(
        jsonEncode(fixture.session('save-fields')),
      );
      final repo = PersonalProfileFieldsRepository(client);
      expect(
        (await repo.save([
          const PersonalProfileField(
            label: 'LINE',
            value: 'test',
            isPublic: true,
          ),
        ])).single.isPublic,
        isTrue,
      );
      expect(payload!['p_fields'], [
        {'label': 'LINE', 'value': 'test', 'is_public': true},
      ]);
      await expectLater(
        repo.save([const PersonalProfileField(label: '', value: 'x')]),
        throwsFormatException,
      );
      expect(requests, 1);
      await client.dispose();
    },
  );
  test(
    'session swap rejects held private response and any later save',
    () async {
      final held = Completer<void>(), entered = Completer<void>();
      final client = SupabaseClient(
        'https://profile-fixture.invalid',
        'synthetic',
        authOptions: const AuthClientOptions(autoRefreshToken: false),
        httpClient: MockClient((r) async {
          entered.complete();
          await held.future;
          return http.Response(
            '[{"label":"private","value":"old","is_public":false}]',
            200,
            headers: {'content-type': 'application/json'},
            request: r,
          );
        }),
      );
      await client.auth.setInitialSession(
        jsonEncode(fixture.session('before')),
      );
      final repo = PersonalProfileFieldsRepository(client);
      final pending = repo.load();
      final refused = expectLater(pending, throwsStateError);
      await entered.future;
      await client.auth.setInitialSession(jsonEncode(fixture.session('after')));
      held.complete();
      await refused;
      await expectLater(repo.save([]), throwsStateError);
      await client.dispose();
    },
  );
}
