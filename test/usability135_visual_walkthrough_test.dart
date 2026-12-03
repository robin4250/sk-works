import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sk_works/branding/sko_theme.dart';
import 'package:sk_works/features/daily_reports/daily_report_guided134.dart';
import 'package:sk_works/features/daily_reports/daily_report_company_allowance_selection.dart';

void main() {
  testWidgets(
    'real guide and wheel remain readable throughout a phone walkthrough',
    (t) async {
      t.view.physicalSize = const Size(390, 844);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      final font = FontLoader('SkoWebUI')
        ..addFont(rootBundle.load('assets/fonts/web-ui/NotoSansJP-Regular.ttf'))
        ..addFont(
          rootBundle.load('assets/fonts/company-seal/NotoSansJP-Bold.ttf'),
        );
      await t.runAsync(font.load);
      final boundary = GlobalKey();
      final theme = SkoTheme.light(SkoTheme.palettes.first);
      ButtonStyle captureFont(ButtonStyle? style) =>
          (style ?? const ButtonStyle()).copyWith(
            textStyle: WidgetStateProperty.resolveWith(
              (states) =>
                  (style?.textStyle?.resolve(states) ?? const TextStyle())
                      .copyWith(fontFamily: 'SkoWebUI'),
            ),
          );
      late DailyReportGuided134 guide;
      GuidedDailyResult134? result;
      await t.pumpWidget(
        RepaintBoundary(
          key: boundary,
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: theme.copyWith(
              textTheme: theme.textTheme.apply(fontFamily: 'SkoWebUI'),
              primaryTextTheme: theme.primaryTextTheme.apply(
                fontFamily: 'SkoWebUI',
              ),
              filledButtonTheme: FilledButtonThemeData(
                style: captureFont(theme.filledButtonTheme.style),
              ),
              outlinedButtonTheme: OutlinedButtonThemeData(
                style: captureFont(theme.outlinedButtonTheme.style),
              ),
              textButtonTheme: TextButtonThemeData(
                style: captureFont(theme.textButtonTheme.style),
              ),
              appBarTheme: theme.appBarTheme.copyWith(
                titleTextStyle:
                    (theme.appBarTheme.titleTextStyle ??
                            theme.textTheme.titleLarge)
                        ?.copyWith(fontFamily: 'SkoWebUI'),
              ),
            ),
            home: Builder(
              builder: (context) => Scaffold(
                appBar: AppBar(title: const Text('日報・操作確認用の見本')),
                body: Center(
                  child: FilledButton(
                    onPressed: () async {
                      guide = DailyReportGuided134(
                        context: context,
                        isCurrent: () => true,
                      );
                      result = await guide.run(
                        siteName: '確認用現場',
                        workDate: DateTime(2026, 12, 4),
                        workers: [
                          for (final name in ['従業員A', '従業員B'])
                            GuidedDailyWorker134(
                              id: name,
                              name: name,
                              early: '0',
                              overtime: '0',
                              night: '0',
                              category: 'day',
                              allowances: DailyReportCompanyAllowanceSelections(
                                [],
                              ),
                              eligibleAllowances: const [],
                            ),
                        ],
                        description: '',
                        allowWorkLater: false,
                      );
                    },
                    child: const Text('退勤後の日報を入力'),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      Future<void> capture(String name) async {
        await t.pumpAndSettle();
        expect(t.takeException(), isNull);
        final output = Platform.environment['SKO_UI_CAPTURE_DIR'];
        if (output == null) return;
        await t.runAsync(() async {
          final image =
              await (boundary.currentContext!.findRenderObject()
                      as RenderRepaintBoundary)
                  .toImage();
          final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
          await Directory(output).create(recursive: true);
          await File(
            '$output/$name.png',
          ).writeAsBytes(bytes!.buffer.asUint8List());
          image.dispose();
        });
      }

      await t.tap(find.text('退勤後の日報を入力'));
      await capture('01-site-members');
      await t.tap(find.text('早出・残業・手当を確認'));
      await t.pumpAndSettle();
      await t.tap(find.text('変更がある人を選ぶ'));
      await t.pumpAndSettle();
      await t.tap(find.text('変更する人を選ぶ'));
      await capture('02-choose-person');
      await t.tap(find.text('決定'));
      await t.pumpAndSettle();
      await t.tap(find.text('時間を選ぶ').at(1));
      await capture('03-time-wheel');
      guide.cancel();
      await t.pumpAndSettle();
      expect(result, isNull);
      await t.tap(find.text('退勤後の日報を入力'));
      await t.pumpAndSettle();
      await t.tap(find.text('全員、定時・手当変更なし'));
      await capture('04-work-description');
      expect(find.text('あとで入力する'), findsNothing);
      await t.enterText(find.byType(TextFormField), '足場の組立作業');
      await t.tap(find.text('この作業内容で進む'));
      await capture('05-review-before-save');
      await t.tap(find.text('仮保存する'));
      await t.pumpAndSettle();
      expect(result?.action, GuidedDailyAction134.draft);
      expect(result?.description, '足場の組立作業');
      expect(result?.workers.length, 2);
      expect(t.takeException(), isNull);
    },
  );
}
