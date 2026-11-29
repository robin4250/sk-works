import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:sk_works/features/people/employee_resource_card_repository.dart';
import 'package:sk_works/international/language_controller.dart';
import 'package:sk_works/international/language_pack_registry.dart';
import 'package:sk_works/features/people/employee_resource_card_page.dart';

const cid = '11111111-1111-4111-8111-111111111111';
const actor = '22222222-2222-4222-8222-222222222222';
const wid = '33333333-3333-4333-8333-333333333333';
const mid = '44444444-4444-4444-8444-444444444444';
const qid = '55555555-5555-4555-8555-555555555555';
Map<String, dynamic> fixture({String access = 'read', bool admin = false}) => {
  'contract_version': 1,
  'company_id': cid,
  'actor_id': actor,
  'access': access,
  'administrator': admin,
  'self_worker_id': null,
  'workers': [
    {
      'id': wid,
      'name': 'Resource worker',
      'kana': '',
      'phone': '09000000000',
      'employee_number': '1',
      'department': 'Site',
      'hire_date': '2026-01-01',
      'updated_at': '2026-11-21T00:00:00Z',
      'status': 'active',
      '_snapshot': {'id':wid,'company_id':cid,'name':'Resource worker','employee_number':'1','department':'Site','hire_date':'2026-01-01','updated_at':'2026-11-21T00:00:00Z'},
    },
  ],
  'qualification_masters': [
    {
      'id': mid,
      'name': 'Work qualification',
      'issuer': 'Issuer',
      'is_active': true,
    },
  ],
  'qualifications': [
    {
      'id': qid,
      'worker_id': wid,
      'qualification_master_id': mid,
      'certificate_number': 'ABC',
      'issued_at': '2026-01-01',
      'expires_at': null,
      'issuer': 'Issuer',
      'attachment_path': null,
      'attachment_back_path': null,
      'attachment_extra_paths': [],
      'updated_at': '2026-11-21T00:00:00Z',
      'can_edit':access == 'edit',
      '_snapshot':{'id':qid,'company_id':cid,'worker_id':wid,'qualification_master_id':mid,'certificate_number':'ABC','issued_at':'2026-01-01','expires_at':null,'issuer':'Issuer','attachment_path':null,'attachment_back_path':null,'attachment_extra_paths':[],'updated_at':'2026-11-21T00:00:00Z'},
    },
  ],
  'document_requirements': [],
  'documents': [],
};

class FakeResources extends EmployeeResourceCardRepository {
  FakeResources()
    : super(
        SupabaseClient(
          'http://127.0.0.1',
          'unit-test',
          authOptions: const AuthClientOptions(autoRefreshToken: false),
        ),
        companyId: cid,
      );
  String mode = 'read';
  bool admin = false, fail = false;
  Map<String, dynamic>? submitted;
  final events = StreamController<AuthState>.broadcast();
  @override
  Stream<AuthState> get authChanges => events.stream;
  @override
  Future<EmployeeResourceCardSnapshot> read() async {
    if (fail) throw StateError('ログイン状態を確認してください。');
    return EmployeeResourceCardSnapshot.parse(
      fixture(access: mode, admin: admin),
      companyId: cid,
      actorId: actor,
    );
  }

  @override
  Future<String> saveBasic(
    Map<String, dynamic> expected,
    Map<String, dynamic> changes,
  ) async {
    submitted = changes;
    return 'pending';
  }
}

void main() {
  test(
    'private personnel properties cannot enter the delegated resource projection',
    () {
      final raw = fixture();
      (raw['workers'] as List).single['address'] = 'private address';
      expect(
        () => EmployeeResourceCardSnapshot.parse(
          raw,
          companyId: cid,
          actorId: actor,
        ),
        throwsFormatException,
      );
    },
  );
  test('attachments for a different employee/company are rejected', () {
    final raw = fixture();
    (raw['qualifications'] as List).single['attachment_path'] =
        '$cid/$actor/$mid/photo.jpg';
    expect(
      () => EmployeeResourceCardSnapshot.parse(
        raw,
        companyId: cid,
        actorId: actor,
      ),
      throwsFormatException,
    );
  });
  test('foreign company and duplicate worker records cannot be reused', () {
    expect(
      () => EmployeeResourceCardSnapshot.parse(
        fixture(),
        companyId: wid,
        actorId: actor,
      ),
      throwsFormatException,
    );
    final raw = fixture();
    raw['workers'] = [
      ...(raw['workers'] as List),
      (raw['workers'] as List).single,
    ];
    expect(
      () => EmployeeResourceCardSnapshot.parse(
        raw,
        companyId: cid,
        actorId: actor,
      ),
      throwsFormatException,
    );
  });
  Future<void> pump(WidgetTester tester, FakeResources repo) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(() => tester.view.resetPhysicalSize());
    addTearDown(() => tester.view.resetDevicePixelRatio());
    await tester.pumpWidget(
      MaterialApp(
        home: EmployeeResourceCardPage(
          companyId: cid,
          repositoryOverride: repo,
          onOpenAdministration: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets(
    'read scope has no edit, upload, publication or full private management entry',
    (tester) async {
      final repo = FakeResources();
      addTearDown(repo.events.close);
      await pump(tester, repo);
      expect(find.text('Resource worker'), findsWidgets);
      expect(find.text('基本情報の変更を申請'), findsNothing);
      expect(find.text('公開する書類を選択'), findsNothing);
      expect(find.text('管理者用の全データを開く'), findsNothing);
      expect(find.byIcon(Icons.upload_file_outlined), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets('basic edit sends four supported fields and reports pending approval', (
    tester,
  ) async {
    final repo = FakeResources()..mode = 'edit';
    addTearDown(repo.events.close);
    await pump(tester, repo);
    await tester.tap(find.text('基本情報の変更を申請'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, 'Changed worker');
    await tester.tap(find.text('送信'));
    await tester.pumpAndSettle();
    expect(repo.submitted!.keys.toSet(), {
      'name',
      'employee_number',
      'department',
      'hire_date',
    });
    expect(repo.submitted!['name'], 'Changed worker');
    expect(find.text('変更を申請しました。人事担当者の承認をお待ちください。'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets('a read downgrade removes previously available edit actions', (
    tester,
  ) async {
    final repo = FakeResources()..mode = 'edit';
    addTearDown(repo.events.close);
    await pump(tester, repo);
    expect(find.text('基本情報の変更を申請'), findsOneWidget);
    repo.mode = 'read';
    await tester.tap(find.byIcon(Icons.refresh));
    await tester.pumpAndSettle();
    expect(find.text('基本情報の変更を申請'), findsNothing);
  });
  testWidgets('a failed re-read clears the previous company data', (
    tester,
  ) async {
    final repo = FakeResources();
    addTearDown(repo.events.close);
    await pump(tester, repo);
    repo.fail = true;
    await tester.tap(find.byIcon(Icons.refresh));
    await tester.pumpAndSettle();
    expect(find.text('Resource worker'), findsNothing);
    expect(find.text('ログイン状態を確認してください。'), findsOneWidget);
  });
  testWidgets(
    'English phone layout keeps permission controls and labels readable',
    (tester) async {
      final original = SkoLanguageController.pack.value;
      SkoLanguageController.pack.value = LanguagePackRegistry.resolve('en');
      addTearDown(() => SkoLanguageController.pack.value = original);
      final repo = FakeResources()..mode = 'edit';
      addTearDown(repo.events.close);
      await pump(tester, repo);
      expect(find.text('Employee records and documents'), findsOneWidget);
      expect(find.text('Can edit'), findsOneWidget);
      expect(find.text('Request a basic-details change'), findsOneWidget);
      expect(find.text('Choose visible documents'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );
  test('document verification flags must be booleans, not truthy strings', () {
    final raw = fixture();
    const rid = '66666666-6666-4666-8666-666666666666';
    raw['document_requirements'] = [
      {'id': rid, 'name': 'Safety', 'expiry_required': false},
    ];
    raw['documents'] = [
      {
        'id': qid,
        'worker_id': wid,
        'requirement_id': rid,
        'status': 'submitted',
        'expires_at': null,
        'original_verified': 'true',
        'notes': null,
        'attachment_path': null,
        'attachment_paths': [],
        'updated_at': '2026-11-21T00:00:00Z',
        'license_not_held': false,
      },
    ];
    expect(
      () => EmployeeResourceCardSnapshot.parse(
        raw,
        companyId: cid,
        actorId: actor,
      ),
      throwsFormatException,
    );
  });
  testWidgets('an old modal cannot submit after the session changes', (
    tester,
  ) async {
    final repo = FakeResources()..mode = 'edit';
    addTearDown(repo.events.close);
    await pump(tester, repo);
    await tester.tap(find.text('基本情報の変更を申請'));
    await tester.pumpAndSettle();
    repo.events.add(AuthState(AuthChangeEvent.signedOut, null));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, 'Old actor input');
    await tester.tap(find.text('送信'));
    await tester.pumpAndSettle();
    expect(repo.submitted, isNull);
    expect(find.text('変更を申請しました。人事担当者の承認をお待ちください。'), findsNothing);
    expect(tester.takeException(), isNull);
  });
  testWidgets(
    'an impossible calendar date stays in the form without a submission',
    (tester) async {
      final repo = FakeResources()..mode = 'edit';
      addTearDown(repo.events.close);
      await pump(tester, repo);
      await tester.tap(find.text('基本情報の変更を申請'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField).last, '2026-02-31');
      await tester.tap(find.text('送信'));
      await tester.pumpAndSettle();
      expect(repo.submitted, isNull);
      expect(find.text('日付はYYYY-MM-DDで入力してください。'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
