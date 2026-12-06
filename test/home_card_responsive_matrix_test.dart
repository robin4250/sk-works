import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sk_works/features/home/friendly_home_content.dart';
import 'package:sk_works/features/home/home_attention_repository.dart';
import 'package:sk_works/features/home/home_card_metrics.dart';
import 'package:sk_works/features/home/home_membership_repository.dart';

void main() {
  setUpAll(() async {
    final loader = FontLoader('CardQaFont');
    loader.addFont(
      rootBundle.load('assets/fonts/web-ui/NotoSansJP-Regular.ttf'),
    );
    await loader.load();
    final icons = FontLoader('MaterialIcons');
    icons.addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
    await icons.load();
  });
  for (final width in [320.0, 390.0, 768.0, 1024.0, 1440.0]) {
    for (final columns in [1, 2, 3, 4]) {
      for (final language in ['ja', 'en']) {
        for (final scale in [1.0, 1.6, 2.0]) {
          testWidgets(
            '$language cards width $width columns $columns text $scale',
            (tester) async {
              tester.view.physicalSize = Size(width, 1000);
              tester.view.devicePixelRatio = 1;
              addTearDown(tester.view.resetPhysicalSize);
              addTearDown(tester.view.resetDevicePixelRatio);
              final labels = language == 'en'
                  ? [
                      'Invoices & payments',
                      'Employee qualifications and documents',
                      'Grant permissions',
                      'Daily reports',
                      'Company data',
                      'Profile',
                      'Attendance list',
                      'Salary advances (adjustments)',
                    ]
                  : [
                      '請求・支払',
                      '社員資格書類',
                      '権限付与',
                      '日報',
                      '会社データ',
                      'プロフィール',
                      '出勤表一覧',
                      '前借り(給与調整)',
                    ];
              final boundary = GlobalKey();
              await tester.pumpWidget(
                MaterialApp(
                  theme: ThemeData(fontFamily: 'CardQaFont'),
                  builder: (context, child) => MediaQuery(
                    data: MediaQuery.of(
                      context,
                    ).copyWith(textScaler: TextScaler.linear(scale)),
                    child: child!,
                  ),
                  home: RepaintBoundary(
                    key: boundary,
                    child: Scaffold(
                      body: FriendlyHomeContent(
                        identity: const HomeIdentity(
                          role: 'owner',
                          companyName: 'Fixture company',
                          displayName: 'Fixture',
                        ),
                        requiredDocumentAttention:
                            const RequiredDocumentAttention(
                              missingCount: 0,
                              missingNames: [],
                              needsLicense: false,
                              needsQualification: false,
                            ),
                        moduleEnabled: (_) => true,
                        gridColumns: columns,
                        showAttendanceReport: false,
                        showTodayAttendance: false,
                        showWeatherForecast: false,
                        showTrafficGuidance: false,
                        visibleHomeKeys: const {
                          'invoice_payments',
                          'resources',
                          'permissions',
                          'report',
                          'company_info',
                          'profile',
                          'attendance_list',
                          'payroll_adjustments',
                        },
                        shortcuts: [
                          HomeShortcut(
                            'invoice_payments',
                            labels[0],
                            Icons.receipt_long,
                            access: HomeShortcutAccess.subAdmin,
                          ),
                          HomeShortcut(
                            'resources',
                            labels[1],
                            Icons.folder,
                            access: HomeShortcutAccess.viewer,
                          ),
                          HomeShortcut(
                            'permissions',
                            labels[2],
                            Icons.manage_accounts,
                            access: HomeShortcutAccess.admin,
                          ),
                          HomeShortcut('report', labels[3], Icons.edit),
                          HomeShortcut(
                            'company_info',
                            labels[4],
                            Icons.business,
                            access: HomeShortcutAccess.admin,
                          ),
                          HomeShortcut('profile', labels[5], Icons.person),
                          HomeShortcut(
                            'attendance_list',
                            labels[6],
                            Icons.calendar_month,
                            access: HomeShortcutAccess.subAdmin,
                          ),
                          HomeShortcut(
                            'payroll_adjustments',
                            labels[7],
                            Icons.payments,
                            access: HomeShortcutAccess.subAdmin,
                          ),
                        ],
                        onOpen: (_) async {},
                        onRefresh: () async {},
                      ),
                    ),
                  ),
                ),
              );
              await tester.pumpAndSettle();
              final grid = tester.widget<Wrap>(find.byType(Wrap));
              final gridBounds = tester.getRect(find.byType(Wrap));
              expect(gridBounds.center.dx, closeTo(width / 2, .01));
              final cells = grid.children.cast<SizedBox>().toList();
              expect(cells, hasLength(8));
              final firstBounds = tester.getRect(find.byWidget(cells.first));
              for (var i = 0; i < cells.length; i++) {
                final bounds = tester.getRect(find.byWidget(cells[i]));
                expect(
                  bounds.width,
                  closeTo(
                    ((columns == 4 ? math.min(width - 32, 670) : width - 32) -
                            10 * (columns - 1)) /
                        columns,
                    0.01,
                  ),
                );
                expect(bounds.height, closeTo(firstBounds.height, 0.01));
                if (columns == 4) {
                  expect(bounds.height, closeTo(bounds.width, 0.01));
                }
                expect(
                  bounds.left,
                  closeTo(
                    firstBounds.left + (i % columns) * (firstBounds.width + 10),
                    0.01,
                  ),
                );
                expect(
                  bounds.top,
                  closeTo(
                    firstBounds.top +
                        (i ~/ columns) * (firstBounds.height + 10),
                    0.01,
                  ),
                );
              }
              if (width >= 768 && columns != 4) {
                // Preserve the existing three-column accessibility layout:
                // 2x text needs more height than the normal desktop limit.
                expect(
                  firstBounds.height,
                  lessThanOrEqualTo(scale > 1.6 ? 160 : 140),
                );
              }
              if (columns == 4) {
                expect(firstBounds.width, lessThanOrEqualTo(160));
              }
              final label = tester.widget<Text>(find.text(labels[0]));
              expect(
                label.style!.fontSize,
                greaterThanOrEqualTo(columns == 4 ? 9 : 12.5),
              );
              if (columns == 3) expect(label.maxLines, lessThanOrEqualTo(3));
              if (columns == 2) {
                expect(find.byIcon(Icons.chevron_right), findsNothing);
              }
              if (language == 'ja' &&
                  scale == 1 &&
                  width >= 390 &&
                  [2, 4].contains(columns)) {
                for (final title in labels) {
                  final paragraph = tester.renderObject<RenderParagraph>(
                    find.byWidgetPredicate(
                      (widget) =>
                          widget is Text &&
                          widget.data?.replaceAll('\n', '') == title,
                    ),
                  );
                  expect(paragraph.didExceedMaxLines, isFalse, reason: title);
                }
              }
              expect(tester.takeException(), isNull);
              final out = Platform.environment['SKO_CARD_QA_OUTPUT'];
              if (out != null &&
                  (scale == 1 ||
                      (columns == 4 &&
                          width == 390 &&
                          [1.6, 2.0].contains(scale))) &&
                  ((width == 390 && [2, 3, 4].contains(columns)) ||
                      (width == 1440 && columns == 4))) {
                await tester.runAsync(() async {
                  final image =
                      await (boundary.currentContext!.findRenderObject()
                              as RenderRepaintBoundary)
                          .toImage();
                  final bytes = await image.toByteData(
                    format: ui.ImageByteFormat.png,
                  );
                  final file = File(
                    '$out/cards-$language-$width-$columns-$scale.png',
                  );
                  await file.parent.create(recursive: true);
                  await file.writeAsBytes(bytes!.buffer.asUint8List());
                  image.dispose();
                });
              }
            },
          );
        }
      }
    }
  }
  test(
    'menu uses the same responsive font policy without changing grid preferences',
    () {
      final compact = HomeCardMetrics(
        availableWidth: 288,
        columns: 3,
        textScaler: TextScaler.noScaling,
      );
      final desktop = HomeCardMetrics(
        availableWidth: 1408,
        columns: 4,
        textScaler: TextScaler.noScaling,
      );
      final one = HomeCardMetrics(
        availableWidth: 358,
        columns: 1,
        textScaler: TextScaler.noScaling,
      );
      final three = HomeCardMetrics(
        availableWidth: 358,
        columns: 3,
        textScaler: TextScaler.noScaling,
      );
      expect(one.height, closeTo(358 / 4.2, .001));
      expect(three.height, closeTo(103.125, .001));
      expect(compact.labelFontSize, 12.5);
      expect(compact.menuLabelStyle.fontSize, greaterThanOrEqualTo(13));
      expect(desktop.height, desktop.tileWidth);
      expect(desktop.menuLabelStyle.fontSize, desktop.labelFontSize);
    },
  );
}
