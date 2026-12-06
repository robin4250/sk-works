import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:sk_works/features/settings/prepared_partner_admin_page.dart';
import 'package:sk_works/international/language_controller.dart';
import 'package:sk_works/international/language_pack_registry.dart';
import 'prepared_company_test.dart' as fixture;

void main() {
  late SupabaseClient client;
  final mutations = <Map<String, dynamic>>[];
  String state = 'prepared';
  var threeBusinesses = false;
  var wrongActor = false;
  var receiptTest = false;
  const partners = [fixture.partner,
    '40000000-0000-0000-0000-000000000002',
    '40000000-0000-0000-0000-000000000003'];
  setUp(() async {
    mutations.clear();
    state = 'prepared';
    threeBusinesses = false;
    wrongActor = false;
    receiptTest = false;
    SkoLanguageController.pack.value = LanguagePackRegistry.resolve('ja');
    client = SupabaseClient('https://prepared-admin-fixture.invalid', 'public-fixture',
      authOptions: const AuthClientOptions(autoRefreshToken: false),
      httpClient: MockClient((r) async {
        if (r.url.path.endsWith('/handover_test_status141')) return http.Response(jsonEncode(receiptTest ? [fixture.partner] : []), 200, headers: {'content-type':'application/json'}, request:r);
        final body = jsonDecode(r.body) as Map<String, dynamic>;
        if (r.url.path.endsWith('/issue_handover_test141')) {
          mutations.add(body);
          return http.Response(jsonEncode({'code': List.filled(48, 'a').join()}), 200, headers: {'content-type':'application/json'}, request:r);
        }
        if (r.url.path.endsWith('/finish_handover_test141')) {
          mutations.add(body);
          state = 'awaiting_owner';
          receiptTest = false;
          return http.Response('{}', 200, headers: {'content-type':'application/json'}, request:r);
        }
        if (body['p_action'] == 'workspace') {
          return http.Response(jsonEncode({'contract_version': 1, 'items': [
            if (!threeBusinesses) {...fixture.offer(), 'state': state}
            else for (var i = 0; i < 3; i++)
              {...fixture.offer(), 'state': 'awaiting_owner', 'partner_id': partners[i], 'company_name': '検証会社${i + 1}'}
          ]}), 200, headers: {'content-type': 'application/json'}, request: r);
        }
        if (r.url.path.endsWith('/refresh_prepared_partner_settlements75')) {
          mutations.add(body);
          return http.Response(jsonEncode({'contract_version': 1,
            'company_id': fixture.company, 'actor_id': wrongActor ? 'other' : fixture.actor,
            'month': '2026-10', 'items': [for (var i = 0; i < 3; i++) {
              'partner_id': partners[i], 'company_name': '検証会社${i + 1}',
              'special_gross_yen': 90000, 'transfer_yen': 450000,
            }]}), 200, headers: {'content-type': 'application/json'}, request: r);
        }
        mutations.add(body);
        state = body['p_action'] == 'offer_test' ? 'test_offered' : 'awaiting_owner';
        return http.Response('{}', 200, headers: {'content-type': 'application/json'}, request: r);
      }),
    );
    await client.auth.setInitialSession(fixture.session('admin-session'));
  });
  tearDown(() => client.dispose());
  Future<void> open(WidgetTester t) async {
    await t.pumpWidget(MaterialApp(home: PreparedPartnerAdminPage(client: client)));
    await t.pumpAndSettle();
  }
  testWidgets('割当は明示確認が必要でキャンセル時は更新しない', (t) async {
    await open(t);
    await t.tap(find.text('末尾0001に検証用の会社を割り当てる'));
    await t.pumpAndSettle();
    await t.tap(find.text('戻る'));
    await t.pumpAndSettle();
    expect(mutations, isEmpty);
  });
  testWidgets('割当は対象会社・版・専用の確認済み連絡先を送る', (t) async {
    await open(t);
    await t.tap(find.text('末尾0001に検証用の会社を割り当てる'));
    await t.pumpAndSettle();
    await t.tap(find.text('確認して進む'));
    await t.pumpAndSettle();
    expect(mutations.single, {
      'p_action': 'offer_test', 'p_partner': fixture.partner, 'p_revision': 2,
      'p_values': {'confirmed_contact': '+817027920001'},
    });
    expect(find.text('iPhoneでの受領待ち'), findsOneWidget);
    expect(find.text('末尾0001に検証用の会社を割り当てる'), findsNothing);
  });
  testWidgets('検証中だけ連携解除と終了を表示', (t) async {
    state = 'testing';
    await open(t);
    expect(find.text('検証用の連携を解除する'), findsOneWidget);
    expect(find.text('検証を終了して本人の受領待ちにする'), findsOneWidget);
    expect(find.text('末尾0001に検証用の会社を割り当てる'), findsNothing);
  });
  testWidgets('本人受領後は検証権限を作り直せない', (t) async {
    state = 'claimed';
    await open(t);
    expect(find.text('社長ご本人の受領済み'), findsOneWidget);
    expect(find.text('検証用の連携を解除する'), findsNothing);
    expect(find.text('検証を終了して本人の受領待ちにする'), findsNothing);
    expect(mutations, isEmpty);
  });
  testWidgets('本人コードを変更せず明示確認後に検証コードを表示する', (t) async {
    state = 'awaiting_owner';
    await open(t);
    await t.tap(find.text('検証用コードを発行'));
    await t.pumpAndSettle();
    expect(mutations, isEmpty);
    await t.tap(find.text('確認して進む'));
    await t.pumpAndSettle();
    expect(mutations.single, {'p_partner': fixture.partner});
    expect(find.text(List.filled(48, 'a').join()), findsOneWidget);
  });
  testWidgets('今回の検証は既存会社の連携解除を案内せず終了する', (t) async {
    state = 'testing';
    receiptTest = true;
    await open(t);
    expect(find.text('検証用の連携を解除する'), findsNothing);
    await t.tap(find.text('今回の検証を終了'));
    await t.pumpAndSettle();
    expect(mutations, isEmpty);
    await t.tap(find.text('確認して進む'));
    await t.pumpAndSettle();
    expect(mutations.single, {'p_partner': fixture.partner});
    expect(find.text('社長ご本人の受領待ち'), findsOneWidget);
  });
  testWidgets('小さい画面でもボタンがはみ出さない', (t) async {
    t.view.physicalSize = const Size(320, 640);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    await open(t);
    expect(t.takeException(), isNull);
  });
  testWidgets('対象3社の下書きだけを明示確認後に再計算する', (t) async {
    threeBusinesses = true;
    await open(t);
    await t.tap(find.text('2026年10月の給与・支払下書きを再計算'));
    await t.pumpAndSettle();
    expect(mutations, isEmpty);
    await t.tap(find.text('下書きを再計算'));
    await t.pumpAndSettle();
    expect(mutations.single, {'p_month': '2026-10-01', 'p_confirmed': true});
    expect(find.textContaining('再計算を保存しました'), findsOneWidget);
    expect(find.textContaining('検証会社3：別給与 90000円'), findsOneWidget);
  });
  testWidgets('下書き再計算を取り消すと書込みしない', (t) async {
    threeBusinesses = true;
    await open(t);
    await t.tap(find.text('2026年10月の給与・支払下書きを再計算'));
    await t.pumpAndSettle();
    await t.tap(find.text('戻る'));
    await t.pumpAndSettle();
    expect(mutations, isEmpty);
  });
  testWidgets('別actorの再計算応答を成功表示しない', (t) async {
    threeBusinesses = true;
    wrongActor = true;
    await open(t);
    await t.tap(find.text('2026年10月の給与・支払下書きを再計算'));
    await t.pumpAndSettle();
    await t.tap(find.text('下書きを再計算'));
    await t.pumpAndSettle();
    expect(find.textContaining('再計算を保存しました'), findsNothing);
    expect(find.text('結果を確認できません。再読み込みして確認してください。'), findsOneWidget);
  });
}
