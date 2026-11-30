import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:sk_works/features/settings/company_review_access_page.dart';
import 'package:sk_works/features/notifications/notification_target_policy.dart';

void main() {
  test('registration notices require an exact saved request UUID', () {
    expect(
      notificationTargetIsValid('company_registration_request', null),
      false,
    );
    expect(
      notificationTargetIsValid('company_registration_request', 'invalid'),
      false,
    );
    expect(
      notificationTargetIsValid(
        'company_registration_request',
        '10000000-0000-4000-8000-000000000001',
      ),
      true,
    );
  });
  testWidgets(
    'notification destination cannot fetch applicants or issue codes before both-password verification',
    (t) async {
      var calls = 0;
      final client = SupabaseClient(
        'https://registration-test.invalid',
        'public-test',
        authOptions: const AuthClientOptions(autoRefreshToken: false),
        httpClient: MockClient((r) async {
          calls++;
          return http.Response('{}', 403);
        }),
      );
      await t.pumpWidget(
        MaterialApp(
          home: CompanyReviewAccessPage(
            client: client,
            requestId: '10000000-0000-4000-8000-000000000001',
          ),
        ),
      );
      await t.pumpAndSettle();
      expect(find.text('マスター本人確認'), findsOneWidget);
      expect(find.text('承認'), findsNothing);
      expect(calls, 0);
      await t.pumpWidget(const SizedBox.shrink());
      client.auth.dispose();
    },
  );
}
