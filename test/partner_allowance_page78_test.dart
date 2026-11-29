import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/services.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sk_works/features/payroll/partner_allowance_page78.dart';
import 'package:sk_works/features/payroll/partner_allowance_repository78.dart';
import 'package:sk_works/features/payroll/payroll_review_repository.dart';

class _Source implements PartnerAllowanceDataSource78 {
  bool failure = false, configured = true, canRefresh = true;
  int generated = 0;
  final requested = <DateTime>[];
  final pending = <Completer<List<PayrollReviewItem>>>[];
  bool delay = false;
  @override
  Future<PartnerAllowanceContext78> loadContext() async =>
      PartnerAllowanceContext78(
        companyId: 'issuer',
        tradeCompanyId: 'trade',
        configured: configured,
        workerId: 'recipient',
        workerName: '対象の社長',
        partnerCompanyId: 'partner',
        canEdit: true,
        canRefresh: canRefresh,
        dailyYen: 4500,
      );
  @override
  Future<List<PayrollReviewItem>> loadStatements(
    PartnerAllowanceContext78 c,
    DateTime month,
  ) async {
    requested.add(month);
    if (delay) {
      final result = Completer<List<PayrollReviewItem>>();
      pending.add(result);
      return result.future;
    }
    return [];
  }

  @override
  Future<PartnerAllowanceGeneration78> generate(DateTime month) async {
    generated++;
    if (failure) throw StateError('connection failed');
    return const PartnerAllowanceGeneration78(true, []);
  }
}

void main() {
  testWidgets(
    'phone layout scrolls to generation and produces a review image',
    (t) async {
      t.view.physicalSize = const Size(390, 844);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      final loader = FontLoader(
        'ReviewJP',
      )..addFont(rootBundle.load('assets/fonts/web-ui/NotoSansJP-Regular.ttf'));
      await t.runAsync(() => loader.load());
      final icons = FontLoader('MaterialIcons')
        ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
      await t.runAsync(() => icons.load());
      final key = GlobalKey();
      await t.pumpWidget(
        RepaintBoundary(
          key: key,
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: ThemeData(
              fontFamily: 'ReviewJP',
              colorSchemeSeed: const Color(0xff1559c5),
            ),
            home: PartnerAllowancePage78(
              companyName: '協力会社',
              repository: _Source(),
              initialMonth: DateTime(2026, 12),
            ),
          ),
        ),
      );
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
      final capture = Platform.environment['SKO_ALLOWANCE_CAPTURE'];
      if (capture != null) {
        final boundary =
            key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        await t.runAsync(() async {
          final image = await boundary.toImage();
          final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
          final out = File(capture);
          await out.parent.create(recursive: true);
          await out.writeAsBytes(bytes!.buffer.asUint8List());
          image.dispose();
        });
      }
      await t.ensureVisible(find.text('手当明細の下書きを生成'));
      expect(find.text('手当明細の下書きを生成').hitTestable(), findsOneWidget);
      expect(t.takeException(), isNull);
    },
  );

  testWidgets(
    'allowance settings keep recipient and use the screen at phone width',
    (t) async {
      t.view.physicalSize = const Size(390, 844);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      final source = _Source();
      String? worker;
      bool? insurance;
      await t.pumpWidget(
        MaterialApp(
          home: PartnerAllowancePage78(
            companyName: '協力会社',
            repository: source,
            initialMonth: DateTime(2026, 12),
            onOpenSettings: (c, target, ins) async {
              worker = target.workerId;
              insurance = ins;
            },
          ),
        ),
      );
      await t.pumpAndSettle();
      expect(find.byType(Dialog), findsNothing);
      expect(find.text('12月以降の日額：4500円'), findsOneWidget);
      await t.ensureVisible(find.text('保険料設定'));
      await t.tap(find.text('保険料設定'));
      await t.pumpAndSettle();
      expect(worker, 'recipient');
      expect(insurance, true);
      expect(
        source.generated,
        0,
      ); // Opening and browsing must never generate money.
      expect(t.takeException(), isNull);
    },
  );
  testWidgets(
    'generation requires confirmation and uncertain save disables repeat until reload',
    (t) async {
      final source = _Source()..failure = true;
      await t.pumpWidget(
        MaterialApp(
          home: PartnerAllowancePage78(
            companyName: '協力会社',
            repository: source,
            initialMonth: DateTime(2026, 12),
          ),
        ),
      );
      await t.pumpAndSettle();
      final button = find.widgetWithText(FilledButton, '手当明細の下書きを生成');
      await t.ensureVisible(button);
      await t.tap(button);
      await t.pumpAndSettle();
      expect(source.generated, 0);
      await t.tap(find.widgetWithText(FilledButton, '下書きを生成'));
      await t.pumpAndSettle();
      expect(source.generated, 1);
      expect(t.widget<FilledButton>(button).onPressed, isNull);
      await t.tap(find.byTooltip('再読み込み'));
      await t.pumpAndSettle();
      expect(t.widget<FilledButton>(button).onPressed, isNotNull);
      expect(source.generated, 1);
    },
  );
  testWidgets('missing mapping does not expose settings or generate a draft', (
    t,
  ) async {
    final source = _Source()..configured = false;
    await t.pumpWidget(
      MaterialApp(
        home: PartnerAllowancePage78(companyName: '未設定会社', repository: source),
      ),
    );
    await t.pumpAndSettle();
    expect(find.text('個別給料設定'), findsNothing);
    expect(find.text('手当明細の下書きを生成'), findsNothing);
    expect(source.requested, isEmpty);
    expect(find.textContaining('対象者との紐付け'), findsOneWidget);
  });
  testWidgets(
    'month navigation reads the chosen month without generating money',
    (t) async {
      final source = _Source()..delay = true;
      await t.pumpWidget(
        MaterialApp(
          home: PartnerAllowancePage78(
            companyName: '協力会社',
            repository: source,
            initialMonth: DateTime(2026, 11),
          ),
        ),
      );
      await t.pump();
      await t.pump();
      source.pending[0].complete([]);
      await t.pumpAndSettle();
      await t.tap(find.byTooltip('翌月'));
      await t.pump();
      await t.pump();
      expect(source.requested.last, DateTime(2026, 12));
      source.pending[1].complete([]);
      await t.pumpAndSettle();
      expect(find.text('2026年12月'), findsOneWidget);
      expect(source.generated, 0);
    },
  );
}
