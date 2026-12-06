import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sk_works/features/auth/apple_account_link.dart';
import 'package:sk_works/features/auth/apple_account_link_card.dart';
import 'package:sk_works/features/auth/apple_recovery_notice.dart';
import 'package:sk_works/features/auth/panel_seven_page.dart';
import 'package:sk_works/international/language_controller.dart';
import 'package:sk_works/international/language_pack_registry.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'apple_account_link_card_readiness_test.dart' as readiness;
import 'panel_seven_test.dart' as panel;

final _japanese = RegExp(r'[\u3040-\u30ff\u3400-\u9fff]');
void expectEnglish(WidgetTester tester) {
  for (final text in tester.widgetList<Text>(find.byType(Text))) {
    final value = text.data ?? text.textSpan?.toPlainText() ?? '';
    expect(_japanese.hasMatch(value), isFalse, reason: value);
  }
  expect(tester.takeException(), isNull);
}

void main() {
  late SupabaseClient client;
  setUp(() {
    client = SupabaseClient(
      'https://english-readiness.invalid',
      'synthetic-public',
      authOptions: const AuthClientOptions(autoRefreshToken: false),
    );
  });
  tearDown(() async {
    await client.dispose();
  });
  setUp(
    () => SkoLanguageController.pack.value = LanguagePackRegistry.resolve('en'),
  );
  tearDown(
    () => SkoLanguageController.pack.value = LanguagePackRegistry.resolve('ja'),
  );

  for (final state in AppleRecoveryNoticeState.values) {
    testWidgets(
      'Apple recovery ${state.name} is English and remains non-actionable',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(320, 1000));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        await tester.pumpWidget(
          MaterialApp(
            locale: const Locale('en'),
            home: Scaffold(
              body: MediaQuery(
                data: const MediaQueryData(textScaler: TextScaler.linear(1.6)),
                child: AppleRecoveryNotice(state: state),
              ),
            ),
          ),
        );
        expectEnglish(tester);
        expect(find.byType(TextButton), findsNothing);
        expect(find.byType(FilledButton), findsNothing);
        if (state == AppleRecoveryNoticeState.linked) {
          expect(find.text('Apple account link verified'), findsOneWidget);
        } else {
          expect(find.text('Apple account link verified'), findsNothing);
        }
      },
    );
  }

  for (final state in AppleLinkReadiness.values) {
    testWidgets(
      'Apple readiness ${state.name} English labels retain start gating',
      (tester) async {
        final source = readiness.ReadinessSource(client)..result = state;
        addTearDown(() async {
          await tester.pumpWidget(const SizedBox.shrink());
          await source.dispose();
        });
        await tester.binding.setSurfaceSize(const Size(390, 1000));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        await tester.pumpWidget(
          MaterialApp(
            locale: const Locale('en'),
            home: Scaffold(
              body: SingleChildScrollView(
                child: AppleAccountLinkCard(source: source),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expectEnglish(tester);
        final start = find.widgetWithText(
          TextButton,
          SkoLanguageController.tr('このアカウントにAppleを追加'),
        );
        expect(
          start,
          state == AppleLinkReadiness.ready ? findsOneWidget : findsNothing,
        );
        expect(source.starts, 0);
      },
    );
  }

  testWidgets(
    'Account panel dynamic states and contacts translate without changing contact values',
    (tester) async {
      final repo = panel.FakeRepository();
      addTearDown(() async {
        await tester.pumpWidget(const SizedBox.shrink());
        await repo.events.close();
      });
      await tester.binding.setSurfaceSize(const Size(390, 1100));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('en'),
          home: PanelSevenPage(repository: repo),
        ),
      );
      await tester.pumpAndSettle();
      expectEnglish(tester);
      expect(find.text(SkoLanguageController.tr('ログイン情報')), findsOneWidget);
      await tester.drag(find.byType(ListView).first, const Offset(0, -700));
      await tester.pumpAndSettle();
      expectEnglish(tester);
      expect(repo.value?.email ?? panel.snapshot().email, 'owner@example.test');
    },
  );
}
