import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sk_works/features/people/employee_invite_repository.dart';
import 'package:sk_works/features/people/employee_registration_list_card.dart';
import 'package:sk_works/international/language_controller.dart';
import 'package:sk_works/international/language_pack_registry.dart';

void main() {
  setUpAll(() async {
    final text = FontLoader('LayoutQaFont')
      ..addFont(rootBundle.load('assets/fonts/web-ui/NotoSansJP-Regular.ttf'));
    final icons = FontLoader('MaterialIcons')
      ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
    await text.load();
    await icons.load();
  });
  for (final width in [320.0, 390.0, 600.0, 1024.0]) {
    for (final language in ['ja', 'en']) {
      for (final scale in [1.0, 1.6, 2.0]) {
        for (final progress in EmployeeRegistrationProgress.values) {
          testWidgets(
            '$language registration $progress width $width text $scale',
            (tester) async {
              final original = SkoLanguageController.pack.value;
              SkoLanguageController.pack.value = LanguagePackRegistry.resolve(
                language,
              );
              addTearDown(() => SkoLanguageController.pack.value = original);
              tester.view.physicalSize = Size(width, 900);
              tester.view.devicePixelRatio = 1;
              addTearDown(tester.view.resetPhysicalSize);
              addTearDown(tester.view.resetDevicePixelRatio);
              final employee = InitialRegistrationEmployee(
                id: 'fixture',
                name: language == 'en'
                    ? 'Alexandra Montgomery-Wellington'
                    : '佐々木アレクサンドラ太郎',
                phone: '090 1234 5678',
                invited: progress != EmployeeRegistrationProgress.notInvited,
                progress: progress,
                initialPasswordExpired:
                    progress == EmployeeRegistrationProgress.inProgress,
              );
              var sends = 0, guides = 0;
              final boundary = GlobalKey();
              await tester.pumpWidget(
                MaterialApp(
                  theme: ThemeData(fontFamily: 'LayoutQaFont'),
                  builder: (_, child) => MediaQuery(
                    data: MediaQueryData(
                      size: Size(width, 900),
                      textScaler: TextScaler.linear(scale),
                    ),
                    child: child!,
                  ),
                  home: RepaintBoundary(
                    key: boundary,
                    child: Scaffold(
                      body: ListView(
                        padding: const EdgeInsets.all(16),
                        children: [
                          EmployeeRegistrationListCard(
                            employee: employee,
                            onSendSms: () => sends++,
                            onOpenGuide: () => guides++,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
              await tester.pumpAndSettle();
              final tileFinder = find.byKey(
                const ValueKey('employee-registration-fixture'),
              );
              final tile = tester.widget<ListTile>(tileFinder);
              final details = tester.getRect(tileFinder);
              final title = tester.getRect(find.text(employee.name));
              expect(
                title.width,
                greaterThan(width * .5),
                reason: 'Actions must not reduce the details to a narrow text column',
              );
              expect((tile.subtitle as Text).data, contains(employee.phone));
              expect(
                (tile.subtitle as Text).data,
                contains(progress.label(language == 'en')),
              );
              expect(
                tester
                    .renderObject<RenderParagraph>(find.text(employee.name))
                    .didExceedMaxLines,
                false,
              );
              final separate = width - 40 < 600 || scale > 18 / 14;
              expect(tile.trailing == null, separate);
              final sms = find.byKey(
                const ValueKey('employee-registration-sms-fixture'),
              );
              if (!employee.invited) {
                expect(sms, findsOneWidget);
                if (separate) {
                  expect(
                    tester.getRect(sms).top,
                    greaterThanOrEqualTo(details.bottom),
                  );
                }
                await tester.ensureVisible(sms);
                await tester.pumpAndSettle();
                await tester.tap(sms);
                expect(sends, 1);
              } else {
                expect(sms, findsNothing);
                expect(sends, 0);
              }
              final guide = find.byKey(
                const ValueKey('employee-registration-guide-fixture'),
              );
              if (separate) {
                expect(
                  tester.getRect(guide).top,
                  greaterThanOrEqualTo(details.bottom),
                );
              }
              await tester.ensureVisible(guide);
              await tester.pumpAndSettle();
              await tester.tap(guide);
              expect(guides, 1);
              expect(tester.takeException(), isNull);
              final out = Platform.environment['SKO_LAYOUT_QA_OUTPUT'];
              if (out != null &&
                  width == 390 &&
                  [1.0, 2.0].contains(scale) &&
                  [
                    EmployeeRegistrationProgress.notInvited,
                    EmployeeRegistrationProgress.registered,
                  ].contains(progress)) {
                await tester.runAsync(() async {
                  final image =
                      await (boundary.currentContext!.findRenderObject()
                              as RenderRepaintBoundary)
                          .toImage();
                  final bytes = await image.toByteData(
                    format: ui.ImageByteFormat.png,
                  );
                  final file = File(
                    '$out/employee-$language-${progress.name}-$scale.png',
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
  testWidgets('busy controls preserve details and cannot send twice', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: EmployeeRegistrationListCard(
            employee: const InitialRegistrationEmployee(
              id: 'fixture',
              name: '長い氏名',
              phone: '090 1234 5678',
              invited: false,
            ),
            onSendSms: null,
            onOpenGuide: null,
          ),
        ),
      ),
    );
    expect(
      tester
          .widget<FilledButton>(
            find.byKey(const ValueKey('employee-registration-sms-fixture')),
          )
          .onPressed,
      isNull,
    );
    expect(
      tester
          .widget<IconButton>(
            find.byKey(const ValueKey('employee-registration-guide-fixture')),
          )
          .onPressed,
      isNull,
    );
    expect(find.text('長い氏名'), findsOneWidget);
  });
}
