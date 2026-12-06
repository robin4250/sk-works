import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:sk_works/features/settings/company_registration_page.dart';

void main() {
  testWidgets(
    'recipient actions read the same issued 48-character code and directly copy, SMS and share without rotation',
    (t) async {
      await t.binding.setSurfaceSize(const Size(1000, 1800));
      addTearDown(() => t.binding.setSurfaceSize(null));
      final code = 'a' * 48;
      var writes = 0;
      var reads = 0;
      var available = true;
      final calls = <String, dynamic>{};
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      for (final name in [
        'flutter/platform',
        'plugins.flutter.io/url_launcher',
        'dev.fluttercommunity.plus/share',
      ]) {
        messenger.setMockMethodCallHandler(
          (name == 'flutter/platform'
              ? SystemChannels.platform
              : MethodChannel(name)),
          (call) async {
            calls[call.method] = call.arguments;
            return name == 'plugins.flutter.io/url_launcher'
                ? true
                : name == 'dev.fluttercommunity.plus/share'
                ? 'shared'
                : null;
          },
        );
        addTearDown(
          () => messenger.setMockMethodCallHandler(
            (name == 'flutter/platform'
                ? SystemChannels.platform
                : MethodChannel(name)),
            null,
          ),
        );
      }
      final client = SupabaseClient(
        'https://approval.invalid',
        'fixture',
        authOptions: const AuthClientOptions(autoRefreshToken: false),
        httpClient: MockClient((request) async {
          Object? data;
          if (request.url.path.endsWith(
            '/company_registration_approval_code130',
          )) {
            reads++;
            expect(jsonDecode(request.body)['p_request_id'], 'koga');
            data = available
                ? {
                    'status': 'available',
                    'code': code,
                    'expires_at': DateTime.now()
                        .toUtc()
                        .add(const Duration(hours: 1))
                        .toIso8601String(),
                  }
                : {'status': 'not_stored'};
          } else if (request.url.path.endsWith('/invitation_guide_context')) {
            data = {
              'kind': 'sko',
              'expires_at': DateTime.now()
                  .toUtc()
                  .add(const Duration(hours: 1))
                  .toIso8601String(),
            };
          } else if (request.url.path.endsWith(
            '/review_company_registration',
          )) {
            writes++;
            data = code;
          } else {
            data = {
              'companies': [],
              'requests': [
                {
                  'id': 'koga',
                  'company_name': '会社',
                  'person_name': '古賀康博',
                  'phone': '+819000000001',
                  'purpose': 'sko',
                  'decision': 'approved',
                  'registered': false,
                },
              ],
            };
          }
          return http.Response(
            jsonEncode(data),
            200,
            headers: {'content-type': 'application/json'},
            request: request,
          );
        }),
      );
      addTearDown(client.auth.dispose);
      await t.pumpWidget(
        MaterialApp(
          home: CompanyRegistrationPage(client: client, review: true),
        ),
      );
      await t.pumpAndSettle();
      for (final action in ['display', 'copy', 'sms', 'share']) {
        final button = find.byKey(ValueKey('approval130-koga-$action'));
        await t.ensureVisible(button);
        await t.tap(button);
        await t.pump();
        await t.pump(const Duration(milliseconds: 300));
        if (action != 'display') await t.pumpAndSettle();
        if (action == 'display') {
          expect(find.text(code), findsOneWidget);
          await t.tap(find.text('閉じる'));
          await t.pumpAndSettle();
        } else {
          expect(find.byType(AlertDialog), findsNothing);
          if (action == 'copy') {
            expect((calls['Clipboard.setData'] as Map)['text'], code);
          }
          if (action == 'sms') {
            final uri = Uri.parse((calls['launch'] as Map)['url']);
            expect(uri.scheme, 'sms');
            expect(uri.path, '+819000000001');
            expect(uri.queryParameters['body'], startsWith('$code\n\n\n'));
            expect(uri.queryParameters['body'], contains('最初に上のコードをコピーしてください'));
            expect(uri.queryParameters['body'], isNot(contains('招待コード')));
          }
          if (action == 'share') {
            expect((calls['share'] as Map)['text'], contains(code));
          }
        }
        expect(writes, 0);
      }
      expect(reads, 4);
      available = false;
      await t.tap(find.byKey(const ValueKey('approval130-koga-copy')));
      await t.pumpAndSettle();
      expect(find.textContaining('この1回だけ'), findsOneWidget);
      expect(writes, 0);
    },
  );
  testWidgets(
    'three prepared companies and Koga copy only their own approval code',
    (t) async {
      await t.binding.setSurfaceSize(const Size(1000, 1800));
      addTearDown(() => t.binding.setSurfaceSize(null));
      final names = ['古賀康博', '長谷川慎之助', '小野寺広和', 'FLIFEL ATEF'];
      final codes = {
        for (var i = 0; i < 4; i++) 'request-$i': ['a', 'b', 'c', 'd'][i] * 48,
      };
      String? copied;
      var writes = 0;
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'Clipboard.setData') {
          copied = (call.arguments as Map)['text'] as String;
        }
        return null;
      });
      addTearDown(
        () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
      );
      final client = SupabaseClient(
        'https://approval.invalid',
        'fixture',
        authOptions: const AuthClientOptions(autoRefreshToken: false),
        httpClient: MockClient((request) async {
          Object? value;
          if (request.url.path.endsWith(
            '/company_registration_approval_code130',
          )) {
            final id = jsonDecode(request.body)['p_request_id'];
            value = {
              'status': 'available',
              'code': codes[id],
              'expires_at': DateTime.now()
                  .toUtc()
                  .add(const Duration(hours: 1))
                  .toIso8601String(),
            };
          } else if (request.url.path.endsWith('/company_registration_inbox')) {
            value = {
              'companies': [],
              'requests': [
                for (var i = 0; i < 4; i++)
                  {
                    'id': 'request-$i',
                    'company_name': '会社$i',
                    'person_name': names[i],
                    'phone': '+81900000000${i + 1}',
                    'purpose': 'sko',
                    'decision': 'approved',
                    'registered': false,
                  },
              ],
            };
          } else {
            writes++;
            value = null;
          }
          return http.Response(
            jsonEncode(value),
            200,
            headers: {'content-type': 'application/json'},
            request: request,
          );
        }),
      );
      addTearDown(client.auth.dispose);
      await t.pumpWidget(
        MaterialApp(
          home: CompanyRegistrationPage(client: client, review: true),
        ),
      );
      await t.pumpAndSettle();
      for (var i = 0; i < 4; i++) {
        final button = find.byKey(ValueKey('approval130-request-$i-copy'));
        await t.ensureVisible(button);
        await t.tap(button);
        await t.pumpAndSettle();
        expect(copied, codes['request-$i']);
        expect(find.byType(AlertDialog), findsNothing);
      }
      expect(writes, 0);
    },
  );
}
