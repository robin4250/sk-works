import 'package:flutter_test/flutter_test.dart';
import 'package:sk_works/features/people/viewer_registration_repository71.dart';
import 'package:sk_works/features/people/viewer_registration_support77.dart';

const wid77 = '00000000-0000-4000-8000-000000000001';
const uid77 = '00000000-0000-4000-8000-000000000002';
const iid77 = '00000000-0000-4000-8000-000000000003';
Map<String, dynamic> viewer77({
  String? status = 'invited',
  String state = 'in_progress',
  bool registered = false,
  bool expired = false,
  bool legacy = false,
  String phone = '09000000000',
  bool metadata = true,
}) => {
  'worker_id': wid77,
  'user_id': state == 'not_invited' ? null : uid77,
  'name': '閲覧サポート',
  'phone': phone,
  'registered': registered,
  'invitation_id': legacy || state == 'not_invited' ? null : iid77,
  'invitation_status': legacy ? null : status,
  'expires_at': '2030-01-01T00:00:00Z',
  if (metadata)
    'registration': {
      'id': wid77,
      'name': '閲覧サポート',
      'phone': phone,
      'account_linked': state != 'not_invited',
      'worker_active': true,
      'has_active_membership': registered,
      'initial_registration_completed': registered,
      'initial_password_expired': expired,
      'registration_basis': registered
          ? (legacy ? 'existing_active_membership' : 'approved_invitation')
          : 'invitation_in_progress',
      'invitation_id': legacy || state == 'not_invited' ? null : iid77,
      'invitation_status': legacy ? null : status,
      'registration_state': state,
      'registration_kind': 'viewer',
    },
};
void main() {
  ViewerRegistrationSupport77 support(Map<String, dynamic> raw) =>
      ViewerRegistrationSupport77.from(
        ViewerRegistrationRow71.fromJson(raw),
        english: false,
      );
  test('invited is not a password or registration completion', () {
    final s = support(viewer77());
    expect(s.completed, {0});
    expect(s.current, 1);
    expect(s.isComplete, false);
    expect(s.note, contains('推測しません'));
  });
  test('password_changed does not mean application submitted', () {
    final s = support(viewer77(status: 'password_changed'));
    expect(s.completed, {0});
    expect(s.action, contains('承認一覧にまだ出ません'));
  });
  test(
    'profile_pending gives operation support without assuming missing input',
    () {
      final s = support(viewer77(status: 'profile_pending'));
      expect(s.action, contains('送信できない場合'));
      expect(s.action, contains('表示内容'));
      expect(s.actor, contains('ご本人'));
    },
  );
  test('approval request is directed to company approver', () {
    final s = support(
      viewer77(status: 'approval_pending', state: 'awaiting_approval'),
    );
    expect(s.completed, {0, 1});
    expect(s.current, 2);
    expect(s.actor, contains('承認担当者'));
    expect(s.action, contains('再申請'));
  });
  test('server expired fact overrides a future display timestamp', () {
    final s = support(viewer77(expired: true));
    expect(s.title, '招待の期限切れ');
    expect(s.screen, contains('既存招待'));
    expect(s.action, contains('再発行'));
    expect(s.isComplete, false);
  });
  test('missing expiry metadata is not inferred expired from local clock', () {
    final row = ViewerRegistrationRow71.fromJson(viewer77(metadata: false));
    expect(row.initialPasswordExpired, isNull);
    expect(support(viewer77(metadata: false)).completed, isEmpty);
  });
  test('registered authoritative approval completes registration, not sign-in proof', () {
    final s = support(
      viewer77(status: 'approved', state: 'registered', registered: true),
    );
    expect(s.isComplete, true);
    expect(s.completed, {0, 1, 2, 3});
    expect(s.title, '登録完了');
    expect(s.note, contains('実ログイン可否'));
    expect(s.note, contains('未確認'));
  });
  test('legacy membership has no fabricated invitation milestones', () {
    final s = support(
      viewer77(state: 'registered', registered: true, legacy: true),
    );
    expect(s.isComplete, true);
    expect(s.completed, {0});
    expect(s.unknown, isEmpty);
    expect(s.currentRegistrationOnly, true);
    expect(s.note, contains('過去の招待'));
  });
  test('cancelled invitation does not become registration complete', () {
    final s = support(viewer77(status: 'cancelled'));
    expect(s.isComplete, false);
    expect(s.completed, isEmpty);
    expect(s.action, contains('重ねて'));
  });
  test('needs review does not imply submitted or complete', () {
    final s = support(viewer77(state: 'needs_review'));
    expect(s.unknown, {0, 1, 2, 3});
    expect(s.action, contains('未申請と決めつけない'));
  });
  test('not invited advice checks existing invitation first', () {
    final s = support(viewer77(state: 'not_invited', status: null));
    expect(s.current, 0);
    expect(s.action, contains('既存'));
  });
  test(
    'copy advice names responsible person and screen without credentials',
    () {
      final s = support(viewer77(status: 'profile_pending'));
      final text = s.copyText(english: false);
      expect(text, contains('担当'));
      expect(text, contains('次の画面'));
      expect(text, contains('操作'));
      expect(text, contains('本人'));
      expect(text, contains('承認一覧にまだ出ません'));
    },
  );
  test(
    'viewer does not inherit salary or employee documents as requirements',
    () {
      final s = support(viewer77(status: 'profile_pending'));
      expect(s.note, contains('完了条件に含めません'));
      expect(s.completed.length, 1);
    },
  );
  test(
    'English uses registered rather than independent or reassuring completion',
    () {
      final s = ViewerRegistrationSupport77.from(
        ViewerRegistrationRow71.fromJson(
          viewer77(status: 'approved', state: 'registered', registered: true),
        ),
        english: true,
      );
      expect(s.title, 'Registration complete');
      expect(s.action, contains('permitted'));
      expect(s.note, contains('not verified'));
    },
  );
}
