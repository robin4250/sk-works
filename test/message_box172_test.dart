import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:sk_works/features/message_box/message_box_page172.dart';
import 'package:sk_works/features/notifications/notification_target_policy.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sk_works/features/message_box/message_box_repository172.dart';
import 'package:sk_works/features/support/issued_support_page147.dart';
import 'package:sk_works/features/home/home_membership_repository.dart';
import 'package:sk_works/features/home/home_viewer_policy71.dart';

class _Boxes173 extends MessageBoxRepository172 {
  _Boxes173(super.client, super.company);
  final requested = <String>[];
  @override
  bool get current => true;
  @override
  Future<Map<String, dynamic>> workspace() async => {
    'boxes': [
      for (final n in [1, 2])
        {
          'sub_id': '40000000-0000-4000-8000-00000000000$n',
          'name': 'Contact $n',
          'company_id': company,
          'company_name': 'Example',
          'can_manage': false,
          'can_edit': false,
        },
    ],
    'candidates': [],
  };
  @override
  Future<Map<String, dynamic>> list(
    String sub,
    String query,
    int offset,
  ) async {
    requested.add(sub);
    return {'items': [], 'total': 0, 'can_edit': false};
  }
}

void main() {
  testWidgets('inner contact tabs support tapping and horizontal swipes', (
    tester,
  ) async {
    final client = SupabaseClient(
      'https://example.supabase.co',
      'fixture-key',
      authOptions: const AuthClientOptions(autoRefreshToken: false),
    );
    final repo = _Boxes173(client, '30000000-0000-4000-8000-000000000001');
    await tester.pumpWidget(
      MaterialApp(
        home: MessageBoxPage172(companyId: repo.company, repository: repo),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(seconds: 2));
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();
    expect(find.widgetWithText(Tab, 'Contact 1'), findsOneWidget);
    expect(find.widgetWithText(Tab, 'Contact 2'), findsOneWidget);
    await tester.dragFrom(const Offset(700, 400), const Offset(-600, 0));
    await tester.pump();
    await tester.pump(const Duration(seconds: 2));
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();
    expect(repo.requested.last, endsWith('2'));
    await tester.tap(find.widgetWithText(Tab, 'Contact 1'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 2));
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();
    expect(repo.requested.last, endsWith('1'));
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    client.dispose();
  });

  test('message notifications require their saved message UUID', () {
    expect(notificationTargetIsValid('message_box_notice173', null), isFalse);
    expect(
      notificationTargetIsValid('message_box_notice173', 'wrong'),
      isFalse,
    );
    expect(
      notificationTargetIsValid(
        'message_box_notice173',
        '60000000-0000-4000-8000-000000000001',
      ),
      isTrue,
    );
  });

  const actor = '10000000-0000-4000-8000-000000000001',
      session = '20000000-0000-4000-8000-000000000001',
      company = '30000000-0000-4000-8000-000000000001',
      sub = '40000000-0000-4000-8000-000000000001';
  test('messages are bound to exact actor, company, sub and session', () {
    final response = {
      'protocol': 'sko-message-box-v172',
      'actor_id': actor,
      'session_id': session,
      'company_id': company,
      'sub_id': sub,
    };
    expect(
      messageBoxEnvelope172(
        response,
        actor: actor,
        session: session,
        company: company,
        sub: sub,
      ),
      isNotEmpty,
    );
    for (final key in ['actor_id', 'session_id', 'company_id', 'sub_id']) {
      expect(
        () => messageBoxEnvelope172(
          {...response, key: 'different'},
          actor: actor,
          session: session,
          company: company,
          sub: sub,
        ),
        throwsFormatException,
      );
    }
  });
  test('attachment metadata cannot move a file to another box', () {
    const msg = '50000000-0000-4000-8000-000000000001',
        file = '60000000-0000-4000-8000-000000000001';
    final value = {
      'id': file,
      'message_id': msg,
      'sub_id': sub,
      'company_id': company,
      'original_name': 'report.pdf',
      'mime_type': 'application/pdf',
      'storage_path': '$company/$sub/$msg/$file.pdf',
      'byte_size': 12,
    };
    expect(
      MessageBoxFile172(value, company: company, sub: sub, message: msg).name,
      'report.pdf',
    );
    for (final altered in [
      {'company_id': 'other'},
      {'sub_id': 'other'},
      {'storage_path': '$company/other/$msg/$file.pdf'},
      {'byte_size': 20971521},
      {'mime_type': 'text/html'},
    ]) {
      expect(
        () => MessageBoxFile172(
          {...value, ...altered},
          company: company,
          sub: sub,
          message: msg,
        ),
        throwsFormatException,
      );
    }
  });
  test(
    'viewer footer keeps slot1 for message box independent of attendance',
    () {
      const viewer = HomeIdentity(
        role: 'viewer',
        companyName: 'Example',
        displayName: 'Example',
      );
      expect(
        homeFooterPageIndexes(
          viewer,
          chatEnabled: false,
          attendanceEnabled: false,
        ),
        [0, 1, 4],
      );
      const worker = HomeIdentity(
        role: 'worker',
        companyName: 'Example',
        displayName: 'Example',
      );
      expect(
        homeFooterPageIndexes(
          worker,
          chatEnabled: true,
          attendanceEnabled: true,
        ),
        [0, 1, 2, 3, 4],
      );
    },
  );
  testWidgets('both management directions retain a message-list tab', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: SupportManagementTabs169(
          viewerList: (_, _) => const Text('Existing viewers'),
          viewerInvite: (_) => const Text('Invite'),
          issuedIds: (_) => const Text('Outgoing IDs'),
          supportedCompanies: (_) => const Text('Incoming IDs'),
          messageBox: (_) => const Text('Shared message list'),
        ),
      ),
    );
    expect(find.byType(Tab), findsNWidgets(5));
    await tester.ensureVisible(find.widgetWithText(Tab, '伝言BOX'));
    await tester.tap(find.widgetWithText(Tab, '伝言BOX'));
    await tester.pumpAndSettle(
      const Duration(milliseconds: 100),
      EnginePhase.sendSemanticsUpdate,
      const Duration(seconds: 5),
    );
    expect(find.text('Shared message list'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
