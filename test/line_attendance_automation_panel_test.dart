import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sk_works/features/chat/line_attendance_automation_panel.dart';

class Store implements LineAttendanceAutomationStore {
  bool enabled = true, fail = false;
  String? approved;
  List<Map<String, dynamic>> results = [];
  Map<String, dynamic> data() => {
    'version': 1,
    'automations': [
      {
        'id': 'automation',
        'source_name': 'サンプル建設',
        'target_name': '出勤まとめ（テスト）',
        'enabled': enabled,
        'last_error': null,
        'results': results,
      },
    ],
  };
  @override
  Future<Map<String, dynamic>> load() async {
    if (fail) throw StateError('network');
    return data();
  }

  @override
  Future<Map<String, dynamic>> setEnabled(String id, bool value) async {
    enabled = value;
    return load();
  }

  @override
  Future<Map<String, dynamic>> approve(String id, String fingerprint) async {
    approved = '$id/$fingerprint';
    results = [];
    return load();
  }
}

void main() {
  Widget app(Store store) => MaterialApp(
    home: Scaffold(
      body: SingleChildScrollView(
        child: LineAttendanceAutomationPanel(store: store),
      ),
    ),
  );
  testWidgets(
    'running state distinguishes actual engine from draft settings and pause works',
    (tester) async {
      final store = Store();
      await tester.pumpWidget(app(store));
      await tester.pumpAndSettle();
      expect(find.text('自動集計・投稿：稼働中'), findsOneWidget);
      expect(find.text('LINEの出勤報告を待っています。'), findsOneWidget);
      await tester.tap(find.text('自動処理を停止'));
      await tester.pumpAndSettle();
      expect(store.enabled, false);
      expect(find.text('自動集計・投稿：停止中'), findsOneWidget);
    },
  );
  testWidgets('exact correction revision requires review of before/after', (
    tester,
  ) async {
    final store = Store()
      ..results = [
        {
          'id': 'result',
          'fingerprint': 'exact-hash',
          'period': '2026-12-05',
          'kind': 'day',
          'state': 'review',
          'can_confirm': true,
          'payload': {},
          'previous_body': '山田（仮名） 定時',
          'body': '山田（仮名） 残業1h',
        },
      ];
    await tester.pumpWidget(app(store));
    await tester.pumpAndSettle();
    await tester.tap(find.text('訂正を確認して反映'));
    await tester.pumpAndSettle();
    expect(store.approved, isNull);
    expect(find.text('山田（仮名） 定時'), findsOneWidget);
    expect(find.text('山田（仮名） 残業1h'), findsOneWidget);
    await tester.tap(find.text('確認して反映'));
    await tester.pumpAndSettle();
    expect(store.approved, 'result/exact-hash');
  });
  testWidgets('unavailable status is never presented as OFF or ON', (
    tester,
  ) async {
    await tester.pumpWidget(app(Store()..fail = true));
    await tester.pumpAndSettle();
    expect(find.textContaining('稼働状況を確認できません'), findsOneWidget);
    expect(find.text('自動集計・投稿：稼働中'), findsNothing);
    expect(find.text('自動集計・投稿：停止中'), findsNothing);
  });
  testWidgets('unresolved report shows reason and no confirmation action', (
    tester,
  ) async {
    final store = Store()
      ..results = [
        {
          'id': 'result',
          'period': '2026-12-05',
          'kind': 'day',
          'state': 'waiting',
          'can_confirm': false,
          'payload': {
            'holds': [
              {'reason': '残業の時間を確認してください'},
            ],
          },
        },
      ];
    await tester.pumpWidget(app(store));
    await tester.pumpAndSettle();
    expect(find.text('残業の時間を確認してください'), findsOneWidget);
    expect(find.text('訂正を確認して反映'), findsNothing);
  });
}
