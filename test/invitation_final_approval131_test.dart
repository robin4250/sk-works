import 'package:flutter/material.dart';
import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sk_works/international/language_controller.dart';
import 'package:sk_works/features/notifications/notification_explanation_page.dart';
import 'common_allowance_entry_access_test.dart' show session;
import 'package:flutter_test/flutter_test.dart';
import 'package:sk_works/features/notifications/invitation_final_approval131.dart';
import 'package:sk_works/features/notifications/invitation_final_completion131.dart';
import 'package:sk_works/features/settings/company_review_access_page.dart';
import 'package:sk_works/features/notifications/app_notification_repository.dart';
import 'package:sk_works/features/notifications/notifications_page.dart';

const target = '11111111-1111-4111-8111-111111111111';

class FakeReview implements InvitationFinalReviewApi131 {
  Map<String, dynamic> row = {
    'id': target,
    'state': 'pending_approval',
    'can_approve': true,
    'person_name': '審査 太郎',
    'company_name': '架空会社',
    'requested_role': 'reader',
  };
  int loads = 0, approvals = 0;
  bool loseResponse = false;
  @override
  Future<Map<String, dynamic>> load(String id) async {
    loads++;
    return Map.of(row);
  }

  @override
  Future<Map<String, dynamic>> approve(String id) async {
    approvals++;
    row = {...row, 'state': 'approved', 'can_approve': false};
    if (loseResponse) throw StateError('Response lost after commit');
    return Map.of(row);
  }

  @override
  Future<void> close() async {}
}

Future<void> show(WidgetTester tester, FakeReview api) async {
  await tester.pumpWidget(
    MaterialApp(
      home: InvitationFinalApprovalPage131(invitationId: target, api: api),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
    'English final review and notification steps contain no mixed Japanese suffix',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      await SkoLanguageController.setLanguage('en', saveCloud: false);
      addTearDown(
        () => SkoLanguageController.setLanguage('ja', saveCloud: false),
      );
      final api = FakeReview();
      await show(tester, api);
      expect(find.text('Approve registration'), findsNWidgets(2));
      expect(find.text('Viewer'), findsOneWidget);
      expect(find.text('Refresh'), findsOneWidget);
      for (final key in [
        invitationFinalApprovalAction131,
        invitationFinalCompletedAction131,
      ]) {
        expect(
          notificationExplanationSteps(key),
          isNot(matches(RegExp(r'[\u3040-\u30ff]'))),
        );
      }
    },
  );

  testWidgets(
    'master review does not build the final approval before verification',
    (tester) async {
      var built = 0, requests = 0;
      final client = SupabaseClient(
        'https://master-fixture.invalid',
        'public-fixture',
        authOptions: const AuthClientOptions(autoRefreshToken: false),
        httpClient: MockClient((request) async {
          requests++;
          return http.Response('{}', 403, request: request);
        }),
      );
      await tester.pumpWidget(
        MaterialApp(
          home: CompanyReviewAccessPage(
            client: client,
            unlockedChild: Builder(
              builder: (_) {
                built++;
                return const Text('private review');
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('マスター本人確認'), findsOneWidget);
      expect(find.text('private review'), findsNothing);
      expect(built, 0);
      expect(requests, 0);
      await tester.pumpWidget(const SizedBox.shrink());
      client.auth.dispose();
    },
  );

  test('recipient completion routes independently from reviewer approval', () {
    AppNotificationRecord notice(String? id) => AppNotificationRecord(
      id: 'notice',
      kind: 'approval',
      title: '',
      body: '',
      createdAt: DateTime(2026),
      read: false,
      actionKey: invitationFinalCompletedAction131,
      actionId: id,
    );
    expect(notificationDestination(notice(null)), isNull);
    expect(notificationDestination(notice('invalid')), isNull);
    final page =
        notificationDestination(notice(target))
            as InvitationFinalCompletionPage131;
    expect(page.invitationId, target);
  });

  test(
    'approval repository binds target and live session across HTTP response',
    () async {
      final received = Completer<void>();
      final release = Completer<void>();
      final calls = <String>[];
      final client = SupabaseClient(
        'https://review-fixture.invalid',
        'public-fixture',
        authOptions: const AuthClientOptions(autoRefreshToken: false),
        httpClient: MockClient((request) async {
          calls.add(request.url.path.split('/').last);
          expect(jsonDecode(request.body), {'p_invitation_id': target});
          received.complete();
          await release.future;
          return http.Response(
            jsonEncode({'id': target, 'state': 'pending_approval'}),
            200,
            headers: {'content-type': 'application/json'},
            request: request,
          );
        }),
      );
      await client.auth.setInitialSession(jsonEncode(session('first-session')));
      final api = SupabaseInvitationFinalReview131(client);
      final result = api.load(target);
      final rejected = expectLater(result, throwsStateError);
      await received.future;
      await client.auth.setInitialSession(
        jsonEncode(session('different-session')),
      );
      release.complete();
      await rejected;
      await expectLater(api.approve(target), throwsStateError);
      expect(calls, ['invitation_final_review131']);
      await api.close();
      client.auth.dispose();
    },
  );

  test('notification requires its exact saved invitation target', () {
    AppNotificationRecord notice(String? id) => AppNotificationRecord(
      id: 'notice',
      kind: 'approval',
      title: '',
      body: '',
      createdAt: DateTime(2026),
      read: false,
      actionKey: invitationFinalApprovalAction131,
      actionId: id,
    );
    expect(notificationDestination(notice(null)), isNull);
    expect(notificationDestination(notice('invalid')), isNull);
    final page =
        notificationDestination(notice(target))
            as InvitationFinalApprovalEntry131;
    expect(page.invitationId, target);
    expect(notice(target).hasBusinessTarget, isTrue);
  });

  testWidgets(
    'opening and refresh do not approve; explicit approval completes',
    (tester) async {
      final api = FakeReview();
      await show(tester, api);
      expect(find.text('審査 太郎'), findsOneWidget);
      expect(find.text('架空会社'), findsOneWidget);
      expect(find.text('閲覧者'), findsOneWidget);
      expect(api.approvals, 0);
      await tester.tap(find.text('更新'));
      await tester.pumpAndSettle();
      expect(api.loads, 2);
      expect(api.approvals, 0);
      await tester.tap(find.text('登録を承認'));
      await tester.pumpAndSettle();
      expect(api.approvals, 1);
      expect(find.text('承認済みです。利用を開始できます。'), findsOneWidget);
      expect(find.text('登録を承認'), findsNothing);
    },
  );

  for (final state in [
    'pending_registration',
    'approved',
    'rejected',
    'expired',
    'unknown',
  ]) {
    testWidgets('$state cannot activate a registration', (tester) async {
      final api = FakeReview()..row['state'] = state;
      await show(tester, api);
      expect(find.text('登録を承認'), findsNothing);
      expect(api.approvals, 0);
    });
  }

  testWidgets('server denied permission and mismatched targets fail closed', (
    tester,
  ) async {
    final api = FakeReview()..row['can_approve'] = false;
    await show(tester, api);
    expect(find.text('登録を承認'), findsNothing);
    api.row['id'] = '22222222-2222-4222-8222-222222222222';
    await tester.tap(find.text('更新'));
    await tester.pumpAndSettle();
    expect(find.text('審査 太郎'), findsNothing);
    expect(find.text('登録を承認'), findsNothing);
  });

  testWidgets('uncertain approval refreshes before another mutation', (
    tester,
  ) async {
    final api = FakeReview()..loseResponse = true;
    await show(tester, api);
    await tester.tap(find.text('登録を承認'));
    await tester.pumpAndSettle();
    expect(api.approvals, 1);
    expect(find.text('登録を承認'), findsNothing);
    await tester.tap(find.text('更新'));
    await tester.pumpAndSettle();
    expect(api.approvals, 1);
    expect(find.text('承認済みです。利用を開始できます。'), findsOneWidget);
  });
}
