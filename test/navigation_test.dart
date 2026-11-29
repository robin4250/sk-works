import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sk_works/main.dart';
import 'package:sk_works/features/home/friendly_home_content.dart';

void main() {
  Future<void> pumpHome(WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const SkWorksApp(allowLocalFallback: true));
    await tester.pump();
  }

  testWidgets('offline home cannot open company employee records without a selected company', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(800, 1600));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await pumpHome(tester);

    expect(find.text('社員データ'), findsNothing);
    await tester.ensureVisible(find.text('社員資格書類'));
    await tester.pump();
    expect(find.text('社員資格書類').hitTestable(), findsOneWidget);
    await tester.tap(find.text('社員資格書類'));
    await tester.pumpAndSettle();
    expect(find.text('社員データ'), findsNothing);
    expect(find.text('新規登録'), findsNothing);
    expect(find.byType(FriendlyHomeContent), findsOneWidget);
  });

  testWidgets('offline home does not advertise unscoped financial records', (tester) async {
    await tester.binding.setSurfaceSize(const Size(800, 1600));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await pumpHome(tester);
    expect(find.text('請求書'), findsNothing);
    expect(find.text('請求・支払'), findsNothing);
    expect(find.text('請求作成'), findsNothing);
  });

  testWidgets('admin home routes to settings module', (tester) async {
    await tester.binding.setSurfaceSize(const Size(800, 1600));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await pumpHome(tester);

    await tester.tap(find.text('メニュー'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('設定'),
      400,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('設定'), findsOneWidget);
    await tester.tap(find.text('設定'));
    await tester.pumpAndSettle();

    expect(find.text('フローティングヘルプ'), findsOneWidget);
    expect(find.text('設定を保存'), findsNothing);
  });

  testWidgets('footer exposes five primary destinations', (tester) async {
    await pumpHome(tester);

    expect(find.text('ホーム'), findsOneWidget);
    expect(find.text('出勤表'), findsOneWidget);
    expect(find.text('現場'), findsOneWidget);
    expect(find.text('チャット'), findsOneWidget);
    expect(find.text('メニュー'), findsOneWidget);
  });

  testWidgets('menu exposes secondary functions', (tester) async {
    await tester.binding.setSurfaceSize(const Size(800, 4000));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await pumpHome(tester);

    await tester.tap(find.text('メニュー'));
    await tester.pumpAndSettle();

    expect(find.byType(ReorderableListView), findsOneWidget);
    for (final label in ['日報', '従業員登録', 'プロフィール', 'ヘルプ', '資格登録', '社員資格書類']) {
      expect(find.text(label), findsOneWidget);
    }
    expect(find.text('初回登録'), findsNothing);
    expect(find.text('個別給与設定'), findsNothing);
    await tester.tap(find.text('社員資格書類'));
    await tester.pumpAndSettle();
    expect(find.text('社員データ'), findsNothing);
    expect(find.text('従業員資格'), findsNothing);
    expect(find.text('必要書類'), findsNothing);
    expect(find.byType(ReorderableListView), findsOneWidget);
  });
}
