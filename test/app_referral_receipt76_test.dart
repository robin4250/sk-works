import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:sk_works/features/referrals/app_referral_receipt_section76.dart';
import 'package:sk_works/international/language_controller.dart';
import 'package:sk_works/international/language_pack_registry.dart';

import 'employee_registration_progress57_test.dart' as old;

const iid = '12345678-1234-4234-8234-123456789abc';
Future<SupabaseClient> client(
  Future<http.Response> Function(http.Request) respond, {
  WidgetTester? tester,
}) async {
  Future<SupabaseClient> create() async {
    final c = SupabaseClient(
      'https://fixture.invalid',
      'synthetic-public',
      authOptions: const AuthClientOptions(autoRefreshToken: false),
      httpClient: MockClient(respond),
    );
    await c.auth.setInitialSession(jsonEncode(old.session()));
    return c;
  }

  if (tester == null) return create();
  final c = (await tester.runAsync(create))!;
  addTearDown(() => tester.runAsync(c.dispose));
  return c;
}

Future<void> settle(WidgetTester tester) async {
  // The SDK-owned JSON worker uses the real event loop; no transitive test dependency.
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 40)),
  );
  await tester.pumpAndSettle();
}

Map<String, Object?> envelope(Object? receipt) => {
  'contract_version': 1,
  'actor_id': old.actor,
  'receipt': receipt,
};
Map<String, Object?> receipt(bool enabled) => {
  'invitation_id': iid,
  'sender': 'Synthetic inviter',
  'received_at': '2026-11-27T00:00:00Z',
  'consented_at': enabled ? '2026-11-27T00:00:00Z' : null,
  'revoked_at': null,
  'sharing_enabled': enabled,
};
void main() {
  test('explicit UUID can be pasted without phone/name account lookup', () {
    expect(appReferralReceiptCode76('招待番号: $iid'), iid);
    expect(
      appReferralReceiptCode76('https://example.invalid/#invite=$iid'),
      iid,
    );
    expect(appReferralReceiptCode76('$iid $iid'), iid);
    expect(appReferralReceiptCode76('$iid 22345678-1234-4234-8234-123456789abc'), isNull);
    expect(appReferralReceiptCode76('09000000000'), isNull);
  });
  test(
    'SDK sends only UUID and explicit sharing with captured session',
    () async {
      final calls = <Map>[];
      final c = await client((r) async {
        calls.add(jsonDecode(r.body) as Map);
        expect(r.headers['Authorization'], 'Bearer fixture-token');
        return old.response(r, envelope(receipt(false)));
      });
      addTearDown(c.dispose);
      await AppReferralReceiptApi76(c).accept(iid, false);
      expect(calls.single, {'p_invitation_id': iid, 'p_share_progress': false});
    },
  );
  test(
    'another actor response is rejected and no fallback endpoint used',
    () async {
      int calls = 0;
      final c = await client((r) async {
        calls++;
        return old.response(r, {
          'contract_version': 1,
          'actor_id': 'someone-else',
          'receipt': null,
        });
      });
      addTearDown(c.dispose);
      await expectLater(
        AppReferralReceiptApi76(c).load(),
        throwsFormatException,
      );
      expect(calls, 1);
    },
  );
  test('actor A-B-A while RPC pending rejects stale private state', () async {
    final pending = Completer<http.Response>();
    http.Request? captured;
    final c = await client((r) {
      captured = r;
      return pending.future;
    });
    addTearDown(c.dispose);
    final future = AppReferralReceiptApi76(c).load();
    await Future<void>.delayed(Duration.zero);
    await c.auth.setInitialSession(
      jsonEncode(old.session(token: 'b-token', user: old.company)),
    );
    await c.auth.setInitialSession(jsonEncode(old.session()));
    pending.complete(old.response(captured!, envelope(receipt(true))));
    await expectLater(future, throwsStateError);
  });
  for (final language in ['ja', 'en']) {
    for (final width in [320.0, 390.0]) {
      for (final scale in [1.0, 2.0]) {
        testWidgets(
          '$language width$width scale$scale inline receipt remains readable and initially private',
          (tester) async {
            await tester.binding.setSurfaceSize(Size(width, 1400));
            addTearDown(() => tester.binding.setSurfaceSize(null));
            final original = SkoLanguageController.pack.value;
            SkoLanguageController.pack.value = LanguagePackRegistry.resolve(
              language,
            );
            addTearDown(() => SkoLanguageController.pack.value = original);
            final c = await client(
              (r) async => old.response(
                r,
                r.url.path.endsWith('app_referral_receipt_context76')
                    ? {
                        'contract_version': 1,
                        'actor_id': old.actor,
                        'invitation_id': iid,
                        'sender': 'Very long synthetic inviter company name for narrow phone layouts',
                        'already_received': false,
                      }
                    : envelope(null),
              ),
              tester: tester,
            );

            await tester.pumpWidget(
              MaterialApp(
                builder: (_, child) => MediaQuery(
                  data: MediaQueryData(
                    size: Size(width, 1400),
                    textScaler: TextScaler.linear(scale),
                  ),
                  child: child!,
                ),
                home: Scaffold(
                  body: ListView(
                    children: [AppReferralReceiptSection76(client: c)],
                  ),
                ),
              ),
            );
            await settle(tester);
            await tester.enterText(
              find.byKey(const ValueKey('referral-receipt-number')),
              iid,
            );
            await tester.tap(
              find.text(language == 'en' ? 'Verify invitation' : '招待を確認'),
            );
            await settle(tester);
            expect(
              tester
                  .widget<CheckboxListTile>(find.byType(CheckboxListTile))
                  .value,
              isFalse,
            );
            expect(tester.takeException(), isNull);
            await tester.pumpWidget(const SizedBox.shrink());
            await settle(tester);
          },
        );
      }
    }
  }
  testWidgets(
    'explicit receive uses OFF default then own sharing may be stopped',
    (tester) async {
      final calls = <String>[];
      bool? submitted;
      final c = await client((r) async {
        final name = r.url.path.split('/').last;
        calls.add(name);
        if (name == 'app_referral_receipt_context76') {
          return old.response(r, {
            'contract_version': 1,
            'actor_id': old.actor,
            'invitation_id': iid,
            'sender': 'Synthetic inviter',
            'already_received': false,
          });
        }
        if (name == 'accept_app_referral76') {
          submitted = (jsonDecode(r.body) as Map)['p_share_progress'] as bool;
          return old.response(r, envelope(receipt(submitted!)));
        }
        return old.response(r, envelope(null));
      }, tester: tester);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ListView(children: [AppReferralReceiptSection76(client: c)]),
          ),
        ),
      );
      await settle(tester);
      await tester.enterText(
        find.byKey(const ValueKey('referral-receipt-number')),
        iid,
      );
      await tester.tap(find.text('招待を確認'));
      await settle(tester);
      await tester.ensureVisible(find.text('この招待を受け取る'));
      await tester.tap(find.text('この招待を受け取る'));
      await settle(tester);
      expect(submitted, isFalse);
      expect(calls.where((x) => x == 'accept_app_referral76').length, 1);
      expect(find.text('進捗は共有していません'), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
      await settle(tester);
    },
  );
}
