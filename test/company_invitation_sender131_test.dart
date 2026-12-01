import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:sk_works/features/settings/company_registration_page.dart';

void main() {
  testWidgets(
    'company invitation issues an immediate code without pre-approval or recipient web registration',
    (t) async {
      Map<String, dynamic>? submitted;
      final paths = <String>[];
      final client = SupabaseClient(
        'https://sender131-fixture.invalid',
        'fixture',
        authOptions: const AuthClientOptions(autoRefreshToken: false),
        httpClient: MockClient((req) async {
          paths.add(req.url.path);
          Object response;
          if (req.url.path.endsWith('/submit_company_invitation131')) {
            submitted = jsonDecode(req.body) as Map<String, dynamic>;
            response = {
              'request_id': '10000000-0000-4000-8000-000000000001',
              'invitation_id': '20000000-0000-4000-8000-000000000001',
              'state': 'pending_registration',
              'code': 'a' * 48,
              'phone': '+819012345678',
            };
          } else {
            response = {
              'companies': [
                {'id': 'fixture-company', 'name': 'Fixture Company'},
              ],
              'requests': [],
            };
          }
          return http.Response(
            jsonEncode(response),
            200,
            headers: {'content-type': 'application/json'},
            request: req,
          );
        }),
      );
      addTearDown(client.auth.dispose);
      await t.pumpWidget(
        MaterialApp(
          home: CompanyRegistrationPage(client: client, invitationFlow: true),
        ),
      );
      await t.pumpAndSettle();
      expect(find.byType(DropdownButtonFormField<String>), findsOneWidget);
      await t.enterText(find.byType(TextFormField).at(0), 'Recipient');
      await t.enterText(find.byType(TextFormField).at(1), '09012345678');
      await t.ensureVisible(find.text('会社から申請する'));
      await t.tap(find.text('会社から申請する'));
      await t.pumpAndSettle();
      expect(submitted, {
        'p_company_id': 'fixture-company',
        'p_person_name': 'Recipient',
        'p_phone': '+819012345678',
      });
      expect(find.text('コード'), findsOneWidget);
      expect(find.text('a' * 48), findsOneWidget);
      expect(find.text('マスター本人確認'), findsNothing);
      expect(
        paths.where((path) => path.endsWith('/submit_company_invitation131')),
        hasLength(1),
      );
      expect(
        paths.any((path) => path.endsWith('/review_company_registration')),
        isFalse,
      );
      expect(find.byType(SelectableText), findsOneWidget);
      await t.pumpWidget(const SizedBox.shrink());
      await t.pump();
    },
  );
}
