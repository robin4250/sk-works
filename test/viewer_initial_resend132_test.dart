import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sk_works/features/people/viewer_initial_resend_card132.dart';
import 'package:sk_works/features/people/viewer_registration_repository71.dart';
import 'package:sk_works/features/people/employee_invite_repository.dart';
import 'package:sk_works/features/people/member_card_permission.dart';
import 'viewer_registration_support77_test.dart' show viewer77, wid77, iid77;

class ViewerGateway132
    implements ViewerRegistrationGateway71, ViewerInvitationResendGateway132 {
  ViewerGateway132(this.raw);
  Map<String, dynamic> raw;
  int rotations = 0;
  int loads = 0;
  @override
  String? get companyId => '30000000-0000-4000-8000-000000000001';
  @override
  Future<List<ViewerRegistrationRow71>> load() async {
    loads++;
    return [ViewerRegistrationRow71.fromJson(raw)];
  }

  @override
  Future<EmployeeInviteResult> resendInitial132(
    ViewerRegistrationRow71 row,
  ) async {
    rotations++;
    return EmployeeInviteResult(
      inviteId: row.invitationId!,
      name: row.name,
      phone: row.phone,
      temporaryPassword: (rotations == 1 ? 'a' : 'b') * 48,
      qrPayload: '',
    );
  }

  @override
  Future<void> savePending(
    ViewerRegistrationRow71 r,
    Map<String, MemberCardAccess> c,
  ) async {
    throw StateError('Must not change cards');
  }
}

void main() {
  testWidgets(
    'viewer initial resend rotates explicitly, previews Japanese code, then opens only an OS draft',
    (t) async {
      final gateway = ViewerGateway132(viewer77());
      final uris = <Uri>[];
      await t.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ViewerInitialResendCard132(
              row: ViewerRegistrationRow71.fromJson(gateway.raw),
              gateway: gateway,
              english: false,
              openSmsComposer: (u) async {
                uris.add(u);
                return true;
              },
            ),
          ),
        ),
      );
      await t.tap(find.byKey(const ValueKey('viewer-initial-resend-$wid77')));
      await t.pumpAndSettle();
      expect(gateway.rotations, 1);
      expect(uris, isEmpty);
      expect(find.text('サポートSMSの内容確認'), findsOneWidget);
      final preview = t
          .widget<SelectableText>(find.byType(SelectableText))
          .data!;
      expect(preview, startsWith('${'a' * 48}\n\n\n最初に上のコードをコピーしてください\n\n日本語案内はこちらから\n'));
      expect(preview, isNot(contains('Copy')));
      expect(RegExp(r'https://[^\s]+').allMatches(preview), hasLength(2));
      expect(preview, contains('Open the English guide here'));
      await t.tap(find.text('SMS作成画面を開く'));
      await t.pumpAndSettle();
      expect(uris, hasLength(1));
      expect(gateway.rotations, 1);
      await t.tap(find.byKey(const ValueKey('viewer-initial-resend-$wid77')));
      await t.pumpAndSettle();
      expect(gateway.rotations, 2);
      expect(
        t.widget<SelectableText>(find.byType(SelectableText)).data,
        contains('b' * 48),
      );
      await t.tap(find.text('戻る'));
      await t.pumpAndSettle();
      expect(uris, hasLength(1));
    },
  );
  testWidgets(
    'registered viewer keeps download SMS separate and never rotates a credential',
    (t) async {
      final gateway = ViewerGateway132(
        viewer77(status: 'approved', state: 'registered', registered: true),
      );
      final uris = <Uri>[];
      await t.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ViewerInitialResendCard132(
              row: ViewerRegistrationRow71.fromJson(gateway.raw),
              gateway: gateway,
              english: false,
              openSmsComposer: (u) async {
                uris.add(u);
                return true;
              },
            ),
          ),
        ),
      );
      expect(
        t
            .widget<OutlinedButton>(
              find.byKey(const ValueKey('viewer-initial-resend-$wid77')),
            )
            .onPressed,
        isNull,
      );
      await t.tap(find.byKey(const ValueKey('viewer-download-sms-$wid77')));
      await t.pumpAndSettle();
      expect(gateway.rotations, 0);
      final preview = t
          .widget<SelectableText>(find.byType(SelectableText))
          .data!;
      expect(preview, contains('通常ログイン'));
      expect(preview, isNot(contains('コード\n\n')));
      await t.tap(find.text('SMS作成画面を開く'));
      await t.pumpAndSettle();
      expect(uris, hasLength(1));
      expect(gateway.rotations, 0);
    },
  );
  test(
    'viewer login status distinguishes a real sign-in from mere account existence',
    () {
      Map<String, dynamic> raw({String? last, bool visible = true}) {
        final r = viewer77();
        (r['registration'] as Map)['registration_details'] = {
          'contract_version': 1,
          'account_active': true,
          'last_invitation_cancelled': false,
          'auth_activity_visible': visible,
          'auth_last_sign_in_at': last,
        };
        return r;
      }

      expect(
        ViewerRegistrationRow71.fromJson(
          raw(last: '2026-12-01T00:00:00Z'),
        ).hasSignedIn,
        true,
      );
      expect(ViewerRegistrationRow71.fromJson(raw()).hasSignedIn, false);
      expect(
        ViewerRegistrationRow71.fromJson(raw(visible: false)).hasSignedIn,
        isNull,
      );
    },
  );
}
