import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sk_works/features/attendance/company_attendance_month_view.dart';
import 'package:sk_works/features/attendance/company_attendance_overview.dart';
import 'package:sk_works/features/attendance/worker_attendance_sheet_repository.dart';

void main() {
  testWidgets(
    'seven names remain visible in readable wrapped phone rows with two-pixel chip gaps',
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
      final people = <AttendanceOverviewPerson>[
        for (final name in ['三上', '三嶋', '寺島', '秋元', '長谷川', '小野寺', 'アテフ'])
          AttendanceOverviewPerson(
            id: name,
            name: name,
            companyLabel: '表示例',
            surname: name,
            worker: AttendanceWorker(id: name, name: name),
          ),
      ];
      final date = DateTime(2026, 11, 15);
      final data = CompanyAttendanceOverview(
        month: DateTime(2026, 11),
        scope: 'fixture',
        people: people,
        days: {
          date: [
            for (final p in people)
              AttendanceOverviewEntry(
                person: p,
                day: WorkerAttendanceDay(
                  date: date,
                  manDays: 1,
                  siteName: '表示例',
                ),
              ),
          ],
        },
      );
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
            home: Scaffold(
              appBar: AppBar(title: const Text('出勤表一覧')),
              body: CompanyAttendanceMonthView(
                data: data,
                today: date,
                onOpenPerson: (_, __) {},
              ),
            ),
          ),
        ),
      );
      await t.pumpAndSettle();
      final rects = [
        for (final p in people)
          t.getRect(find.byKey(ValueKey('overview-person-15-${p.id}'))),
      ];
      for (var i = 1; i < rects.length; i++) {
        if ((rects[i].top - rects[i - 1].top).abs() < 1) {
          expect(rects[i].left - rects[i - 1].right, closeTo(2, 1));
        } else {
          expect(rects[i].top, greaterThanOrEqualTo(rects[i - 1].bottom));
        }
        expect(rects[i].right, lessThanOrEqualTo(390));
      }
      expect(t.takeException(), isNull);
      final capture = Platform.environment['SKO_COMPACT_CAPTURE'];
      if (capture != null) {
        final boundary =
            key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        await t.runAsync(() async {
          final image = await boundary.toImage();
          final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
          await File(capture).writeAsBytes(bytes!.buffer.asUint8List());
          image.dispose();
        });
      }
    },
  );
}
