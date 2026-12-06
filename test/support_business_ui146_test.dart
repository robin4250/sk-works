import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sk_works/features/home/home_membership_repository.dart';
import 'package:sk_works/features/support/support_sub_id_repository142.dart';
import 'package:sk_works/features/support/support_sub_id_page142.dart';
import 'support_sub_id142_test.dart' as fixture;

Map<String, dynamic> active() => {
  ...fixture.item(1),
  'state': 'active',
  'can_login': true,
  'access_effective': true,
  'link_state': 'approved',
  'credential_state': 'ready',
  'credential_ready': true,
  'preparer_approved': true,
  'company_approval_pending': false,
};

class ActiveSupport extends fixture.FakeSupport {
  ActiveSupport() {
    next = Future.value(
      SupportSubPage142.parse(
        {
          ...fixture.response([active()]),
          'contract_version': 146,
        },
        fixture.actor,
        contractVersion: 146,
      ),
    );
  }
  int logins = 0;
  @override
  Future<void> login(
    SupportSubId142 sub,
    String password,
    bool Function() isCurrent,
  ) async {
    expect(sub.companyName, '仮名会社1');
    expect(isCurrent(), true);
    expect(password, 'fixture-password');
    logins++;
  }
}

void main() {
  test('active state requires a fully approved link and ready credentials', () {
    expect(SupportSubId142.parse(active()).canLogin, true);
    for (final mutation in [
      {'credential_ready': false},
      {'company_approval_pending': true},
      {'link_state': 'detached'},
      {'company_state': 'paused'},
      {'preparer_approved': false},
      {'access_effective': false},
    ]) {
      expect(
        () => SupportSubId142.parse({...active(), ...mutation}),
        throwsFormatException,
      );
    }
  });
  test(
    'full business does not change actual role or grant unknown permissions',
    () {
      const ordinary = HomeIdentity(
        role: 'manager',
        companyName: '仮名会社',
        displayName: '仮名',
      );
      const support = HomeIdentity(
        role: 'manager',
        companyName: '仮名会社',
        displayName: '仮名',
        supportFullBusiness: true,
        permissions: {'can_manage_attendance': true},
      );
      expect(ordinary.isAdmin, false);
      expect(support.role, 'manager');
      expect(support.isAdmin, true);
      expect(support.can('can_manage_attendance'), true);
      expect(support.can('global_master'), false);
      expect(support.can('unknown'), false);
    },
  );
  testWidgets(
    'active company requires its separate password before switching',
    (tester) async {
      final repo = ActiveSupport();
      addTearDown(repo.changes.close);
      await tester.pumpWidget(
        MaterialApp(home: SupportSubIdPage142(repository: repo)),
      );
      await tester.pumpAndSettle();
      expect(find.text('利用可能'), findsOneWidget);
      await tester.tap(find.text('会社を開く'));
      await tester.pumpAndSettle();
      final field = tester.widget<TextField>(find.byType(TextField));
      expect(field.obscureText, true);
      expect(field.enableSuggestions, false);
      expect(repo.logins, 0);
      await tester.enterText(find.byType(TextField), 'fixture-password');
      await tester.tap(find.text('会社を開く').last);
      await tester.pumpAndSettle();
      expect(repo.logins, 1);
      expect(find.byType(AlertDialog), findsNothing);
    },
  );
}
