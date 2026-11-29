import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
// The Supabase test client exposes this transitive codec to avoid spawning a test worker.
// ignore: depend_on_referenced_packages
import 'package:yet_another_json_isolate/yet_another_json_isolate.dart';
import 'package:sk_works/features/profile/personal_profile_fields_repository.dart';
import 'package:sk_works/features/profile/personal_profile_fields_page.dart';
import 'package:sk_works/features/profile/friend_profile_fields_section.dart';

import 'own_bank_account_repository_test.dart' as fixture;

void main() {
  testWidgets(
    'private default, exact per-field save and narrow screen has no overflow',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(320, 1000));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      Map<String, dynamic>? saved;
      final client = SupabaseClient(
        'https://profile-ui.invalid',
        'synthetic',
        authOptions: const AuthClientOptions(autoRefreshToken: false),
        isolate:
            YAJsonIsolate(), // small JSON responses stay synchronous; no test-owned worker
        httpClient: MockClient((r) async {
          final saving = r.url.path.endsWith('save_profile_fields76');
          if (saving) saved = jsonDecode(r.body) as Map<String, dynamic>;
          return http.Response(
            saving ? jsonEncode(saved!['p_fields']) : '[]',
            200,
            headers: {'content-type': 'application/json'},
            request: r,
          );
        }),
      );
      await tester.runAsync(
        () => client.auth.setInitialSession(
          jsonEncode(fixture.session('ui-own')),
        ),
      );
      await tester.pumpWidget(
        MaterialApp(
          home: PersonalProfileFieldsPage(
            repository: PersonalProfileFieldsRepository(client),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final switches = tester
          .widgetList<SwitchListTile>(find.byType(SwitchListTile))
          .toList();
      expect(switches.length, 3);
      expect(switches.every((s) => !s.value), isTrue);
      await tester.enterText(find.byType(TextField).at(0), 'Instagram');
      await tester.enterText(find.byType(TextField).at(1), 'user-name');
      await tester.tap(find.byType(SwitchListTile).first);
      await tester.pump();
      await tester.scrollUntilVisible(
        find.text('自由項目を保存'),
        400,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('自由項目を保存'));
      await tester.pumpAndSettle();
      expect(saved!['p_fields'], [
        {'label': 'Instagram', 'value': 'user-name', 'is_public': true},
      ]);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      addTearDown(client.dispose);
    },
  );
  testWidgets('session change clears previously loaded private values', (
    tester,
  ) async {
    final client = SupabaseClient(
      'https://profile-ui.invalid',
      'synthetic',
      authOptions: const AuthClientOptions(autoRefreshToken: false),
      isolate:
          YAJsonIsolate(), // small JSON responses stay synchronous; no test-owned worker
      httpClient: MockClient(
        (r) async => http.Response(
          '[{"label":"private label","value":"private value","is_public":false}]',
          200,
          headers: {'content-type': 'application/json'},
          request: r,
        ),
      ),
    );
    await tester.runAsync(
      () =>
          client.auth.setInitialSession(jsonEncode(fixture.session('ui-old'))),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: PersonalProfileFieldsPage(
          repository: PersonalProfileFieldsRepository(client),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('private value'), findsOneWidget);
    await tester.runAsync(
      () =>
          client.auth.setInitialSession(jsonEncode(fixture.session('ui-new'))),
    );
    await tester.pumpAndSettle();
    expect(find.text('private value'), findsNothing);
    expect(find.byType(TextField), findsNothing);
    await tester.pumpWidget(const SizedBox());
    addTearDown(client.dispose);
  });
  testWidgets(
    'friend fields are fetched fresh and absent projection stays absent',
    (tester) async {
      final requests = <String>[];
      final client = SupabaseClient(
        'https://profile-ui.invalid',
        'synthetic',
        authOptions: const AuthClientOptions(autoRefreshToken: false),
        isolate:
            YAJsonIsolate(), // small JSON responses stay synchronous; no test-owned worker
        httpClient: MockClient((r) async {
          final target = jsonDecode(r.body)['p_user_id'] as String;
          requests.add(target);
          return http.Response(
            target == 'allowed'
                ? '[{"label":"Web","value":"public value"}]'
                : '[]',
            200,
            headers: {'content-type': 'application/json'},
            request: r,
          );
        }),
      );
      await tester.runAsync(
        () => client.auth.setInitialSession(
          jsonEncode(fixture.session('ui-friend')),
        ),
      );
      final repo = PersonalProfileFieldsRepository(client);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: FriendProfileFieldsSection(
              userId: 'allowed',
              repository: repo,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('public value'), findsOneWidget);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: FriendProfileFieldsSection(
              userId: 'removed',
              repository: repo,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('public value'), findsNothing);
      expect(requests, ['allowed', 'removed']);
      await tester.pumpWidget(const SizedBox());
      addTearDown(client.dispose);
    },
  );
}
