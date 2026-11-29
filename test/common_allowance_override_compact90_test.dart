import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sk_works/features/payroll/common_allowance_override_panel.dart';
import 'package:sk_works/features/payroll/common_allowance_override_repository.dart';
import 'package:sk_works/international/language_controller.dart';
import 'package:sk_works/international/language_pack_registry.dart';

import 'common_allowance_override_test.dart' as fixture;

class Deferred90 extends fixture.Fake {
  Deferred90(super.value);
  final result = Completer<CommonAllowanceOverrideWorkspace>();
  @override
  Future<CommonAllowanceOverrideWorkspace> save(
    CommonAllowanceOverrideCommand c,
  ) {
    saves++;
    sent = c;
    return result.future;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  Future<void> mount(
    WidgetTester t,
    fixture.Fake f, {
    double scale = 1,
    bool realFont = false,
    String language = 'en',
    ValueNotifier<String>? worker,
    ValueNotifier<bool>? permission,
    ValueNotifier<bool>? visible,
  }) async {
    SkoLanguageController.pack.value = LanguagePackRegistry.resolve(language);
    if (realFont) {
      await (FontLoader('SkoTestNoto90')..addFont(
            rootBundle.load('assets/fonts/web-ui/NotoSansJP-Regular.ttf'),
          ))
          .load();
      await (FontLoader(
        'MaterialIcons',
      )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
    }
    t.view.physicalSize = const Size(320, 1100);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final workerState = worker ?? ValueNotifier(fixture.wid);
    final permissionState = permission ?? ValueNotifier(true);
    final visibility = visible ?? ValueNotifier(true);
    await t.pumpWidget(
      RepaintBoundary(
        key: const ValueKey('override-render90'),
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: realFont ? ThemeData(fontFamily: 'SkoTestNoto90') : null,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.linear(scale)),
            child: child!,
          ),
          home: Scaffold(
            body: SingleChildScrollView(
              child: ListenableBuilder(
                listenable: Listenable.merge([
                  workerState,
                  permissionState,
                  visibility,
                ]),
                builder: (_, _) => visibility.value
                    ? CommonAllowanceOverridePanel(
                        key: const ValueKey('same-panel'),
                        gateway: f,
                        companyId: fixture.cid,
                        workerId: workerState.value,
                        month: '2021-06-01',
                        parentCanEdit: permissionState.value,
                      )
                    : const Text('Panel removed'),
              ),
            ),
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
  }

  Future<void> open(
    WidgetTester t,
    fixture.Fake f, {
    bool first = false,
  }) async {
    final source = first ? f.value.sources.first : f.value.sources.last;
    final tile = find.byKey(ValueKey('common-override-item-${source.key}'));
    await t.ensureVisible(tile);
    await t.tap(tile);
    await t.pumpAndSettle();
  }

  Future<void> button(WidgetTester t, String text) async {
    final b = find.text(text).last;
    await t.ensureVisible(b);
    await t.tap(b);
    await t.pumpAndSettle();
  }

  testWidgets(
    'list has compact source amounts only; one normal edit route and Back writes nothing',
    (t) async {
      final f = fixture.Fake(fixture.parse(fixture.raw()));
      addTearDown(f.auth.close);
      await mount(t, f);
      expect(find.byType(TextField), findsNothing);
      expect(find.text('Settings from 2021-06'), findsOneWidget);
      expect(find.text('Use individual amount'), findsNothing);
      expect(find.byType(DropdownButtonFormField<int>), findsNothing);
      expect(find.textContaining('Individual · ¥700 / day'), findsOneWidget);
      expect(find.text('Original company allowance'), findsNothing);
      expect(find.text('Company allowance registered by unit'), findsNothing);
      await open(t, f);
      expect(
        find.byKey(const ValueKey('common-override-edit-page')),
        findsOneWidget,
      );
      expect(find.byType(TextField), findsOneWidget);
      expect(find.byType(DropdownButtonFormField<int>), findsNothing);
      expect(find.text('Synthetic allowance'), findsNothing);
      expect(find.text('Settings from 2021-06'), findsOneWidget);
      await t.pageBack();
      await t.pumpAndSettle();
      expect(find.byType(TextField), findsNothing);
      expect(f.saves, 0);
    },
  );
  testWidgets(
    'multiple company conditions show range and explicit zero remains zero',
    (t) async {
      final raw = fixture.raw();
      final sources = raw['sources'] as List;
      sources.first['active'] = null;
      sources.first['available'] = true;
      sources.first['company_rates'] = [0, 2500];
      sources.last['active']['rate_yen'] = 0;
      fixture.resnapshot(raw);
      final f = fixture.Fake(fixture.parse(raw));
      addTearDown(f.auth.close);
      await mount(t, f);
      expect(
        find.textContaining('Company · ¥0〜¥2500 (multiple conditions) / month'),
        findsOneWidget,
      );
      expect(find.textContaining('Individual · ¥0 / day'), findsOneWidget);
      await open(t, f);
      expect(t.widget<TextField>(find.byType(TextField)).controller!.text, '0');
    },
  );
  for (final language in ['ja', 'en']) {
    testWidgets('$language 320px large text list editor and confirmation fit', (
      t,
    ) async {
      final f = fixture.Fake(fixture.parse(fixture.raw()));
      addTearDown(f.auth.close);
      await mount(t, f, scale: 1.8);
      SkoLanguageController.pack.value = LanguagePackRegistry.resolve(language);
      await t.pumpAndSettle();
      await open(t, f);
      expect(t.takeException(), isNull);
      await button(t, language == 'en' ? 'Use individual amount' : '個別額で置き換える');
      expect(t.takeException(), isNull);
      await button(t, language == 'en' ? 'Cancel' : 'キャンセル');
      expect(f.saves, 0);
      expect(t.takeException(), isNull);
    });
  }
  testWidgets(
    'collapsed unchanged link is retained in both canonical override and inherit commands',
    (t) async {
      final f = fixture.Fake(fixture.parse(fixture.raw()));
      addTearDown(f.auth.close);
      await mount(t, f);
      await open(t, f);
      await t.enterText(find.byType(TextField), '0');
      await button(t, 'Use individual amount');
      await button(t, 'Save change');
      expect(f.saves, 1);
      expect(f.sent!.params['p_rate_yen'], 0);
      expect(f.sent!.params['p_legacy_slot'], 1);
      expect(f.sent!.params['p_expected_source'], f.value.sourceSnapshot);
      expect(
        find.byKey(const ValueKey('common-override-edit-page')),
        findsOneWidget,
      );
      await button(t, 'Use company rate');
      await button(t, 'Save change');
      expect(f.saves, 2);
      expect(f.sent!.params['p_mode'], 'inherit');
      expect(f.sent!.params['p_rate_yen'], isNull);
      expect(f.sent!.params['p_legacy_slot'], 1);
    },
  );
  testWidgets(
    'uncertain save remains open and cannot resend from the edit route',
    (t) async {
      final f = fixture.Fake(fixture.parse(fixture.raw()))..timeout = true;
      addTearDown(f.auth.close);
      await mount(t, f);
      await open(t, f);
      await button(t, 'Use individual amount');
      await button(t, 'Save change');
      expect(f.saves, 1);
      expect(
        find.byKey(const ValueKey('common-override-edit-page')),
        findsOneWidget,
      );
      expect(
        t
            .widget<FilledButton>(
              find.widgetWithText(FilledButton, 'Use individual amount'),
            )
            .onPressed,
        isNull,
      );
      await button(t, 'Check saved state');
      expect(f.checks, 1);
      expect(f.saves, 1);
    },
  );
  testWidgets(
    'auth revoke clears editor and a currently open financial confirmation immediately',
    (t) async {
      final f = fixture.Fake(fixture.parse(fixture.raw()));
      addTearDown(f.auth.close);
      await mount(t, f);
      await open(t, f);
      await button(t, 'Use individual amount');
      expect(find.text('Save change'), findsOneWidget);
      f.identity = 'new-SID';
      f.auth.add('new-SID');
      await t.pumpAndSettle();
      expect(find.text('Save change'), findsNothing);
      expect(find.byType(TextField), findsNothing);
      expect(find.textContaining('¥700'), findsNothing);
      expect(f.saves, 0);
    },
  );
  testWidgets(
    'worker switch and late reply cannot expose new worker on the old route',
    (t) async {
      final f = Deferred90(fixture.parse(fixture.raw()));
      addTearDown(f.auth.close);
      final worker = ValueNotifier(fixture.wid);
      addTearDown(worker.dispose);
      await mount(t, f, worker: worker);
      await open(t, f);
      await button(t, 'Use individual amount');
      await button(t, 'Save change');
      expect(f.saves, 1);
      final next = fixture.raw();
      const other = '00000000-0000-0000-0000-000000000021';
      next['worker_id'] = other;
      next['history'] = <dynamic>[];
      (next['sources'] as List).first['name'] = 'PRIVATE NEW WORKER ITEM';
      fixture.resnapshot(next);
      f.value = CommonAllowanceOverrideWorkspace.parse(
        next,
        companyId: fixture.cid,
        workerId: other,
        month: '2021-06-01',
      );
      worker.value = other;
      await t.pumpAndSettle();
      f.result.complete(fixture.parse(fixture.raw()));
      await t.pumpAndSettle();
      expect(find.byType(TextField), findsNothing);
      expect(find.text('PRIVATE NEW WORKER ITEM'), findsNothing);
      expect(find.text('Use individual amount'), findsNothing);
      expect(f.saves, 1);
      expect(t.takeException(), isNull);
    },
  );
  testWidgets(
    'parent editing permission loss disables open page without losing link selection',
    (t) async {
      final f = fixture.Fake(fixture.parse(fixture.raw()));
      addTearDown(f.auth.close);
      final permission = ValueNotifier(true);
      addTearDown(permission.dispose);
      await mount(t, f, permission: permission);
      await open(t, f);
      permission.value = false;
      await t.pumpAndSettle();
      expect(t.widget<TextField>(find.byType(TextField)).enabled, isFalse);
      expect(
        t
            .widget<FilledButton>(
              find.widgetWithText(FilledButton, 'Use individual amount'),
            )
            .onPressed,
        isNull,
      );
      expect(f.saves, 0);
      expect(t.takeException(), isNull);
    },
  );
  testWidgets(
    'disposing parent while editor is open clears retained data and stays safe on Back',
    (t) async {
      final f = fixture.Fake(fixture.parse(fixture.raw()));
      addTearDown(f.auth.close);
      final visible = ValueNotifier(true);
      addTearDown(visible.dispose);
      await mount(t, f, visible: visible);
      await open(t, f);
      visible.value = false;
      await t.pumpAndSettle();
      expect(find.byType(TextField), findsNothing);
      expect(t.takeException(), isNull);
      await t.pageBack();
      await t.pumpAndSettle();
      expect(f.saves, 0);
      expect(t.takeException(), isNull);
    },
  );
  testWidgets(
    'frozen and read-only workspaces remain disabled in the normal edit page',
    (t) async {
      for (final frozen in [false, true]) {
        final raw = fixture.raw()
          ..['can_edit'] = false
          ..['frozen'] = frozen;
        fixture.resnapshot(raw);
        final f = fixture.Fake(fixture.parse(raw));
        addTearDown(f.auth.close);
        await mount(t, f);
        await open(t, f);
        expect(t.widget<TextField>(find.byType(TextField)).enabled, isFalse);
        expect(
          t
              .widget<FilledButton>(
                find.widgetWithText(FilledButton, 'Use individual amount'),
              )
              .onPressed,
          isNull,
        );
        expect(f.saves, 0);
        await t.pageBack();
        await t.pumpAndSettle();
      }
    },
  );
  for (final language in ['ja', 'en']) {
    testWidgets(
      'single editor92 keeps amount clear and explanations folded $language',
      (t) async {
        final f = fixture.Fake(fixture.parse(fixture.raw()));
        addTearDown(f.auth.close);
        await mount(t, f, language: language, scale: 1.8);
        await open(t, f);
        expect(find.text(f.value.sources.last.name), findsOneWidget);
        expect(find.byType(TextField), findsOneWidget);
        final field = t.widget<TextField>(find.byType(TextField));
        expect(
          field.decoration!.suffixText,
          language == 'ja' ? '円 / 日' : 'yen / day',
        );
        expect(
          find.textContaining(
            language == 'ja' ? '会社共通額 500円' : 'Company rate ¥500',
          ),
          findsNothing,
        );
        expect(find.byType(DropdownButtonFormField<int>), findsNothing);
        final save = find.widgetWithText(
          FilledButton,
          language == 'ja' ? '個別額で置き換える' : 'Use individual amount',
        );
        final reset = find.widgetWithText(
          TextButton,
          language == 'ja' ? '共通額へ戻す' : 'Use company rate',
        );
        await t.ensureVisible(save);
        expect(
          t.getRect(save).top,
          greaterThan(t.getRect(find.byType(TextField)).bottom),
        );
        expect(
          t.getRect(reset).top,
          greaterThanOrEqualTo(t.getRect(save).bottom),
        );
        final details = find.byKey(
          ValueKey(
            'common-override-calculation-details92-${f.value.sources.last.key}',
          ),
        );
        await t.ensureVisible(details);
        await t.tap(details);
        await t.pumpAndSettle();
        expect(
          find.textContaining(
            language == 'ja' ? '会社共通額 500円' : 'Company rate ¥500',
          ),
          findsOneWidget,
        );
        expect(f.saves, 0);
        await t.pageBack();
        await t.pumpAndSettle();
        expect(f.saves, 0);
        expect(t.takeException(), isNull);
      },
    );
  }
  Map<String, dynamic> duplicateSources91() {
    final raw = fixture.raw();
    final sources = raw['sources'] as List;
    for (final source in sources) {
      source['name'] = '鉄骨';
      source['unit'] = 'day';
      source['available'] = true;
      source['company_rates'] = [2500];
    }
    fixture.resnapshot(raw);
    return raw;
  }

  for (final language in ['ja', 'en']) {
    testWidgets(
      'same-name sources stay distinct at 320px large text $language',
      (t) async {
        final f = fixture.Fake(fixture.parse(duplicateSources91()));
        addTearDown(f.auth.close);
        await mount(t, f, language: language, scale: 1.8);
        final legacy = language == 'ja'
            ? '従来の共通手当'
            : 'Original company allowance';
        final common = language == 'ja'
            ? '単位別に登録した共通手当'
            : 'Company allowance registered by unit';
        expect(find.textContaining(legacy), findsOneWidget);
        expect(find.textContaining(common), findsOneWidget);
        for (final first in [true, false]) {
          await open(t, f, first: first);
          expect(find.text(first ? common : legacy), findsOneWidget);
          final source = first ? f.value.sources.first : f.value.sources.last;
          final input = find.byKey(
            ValueKey('common-override-amount-${source.key}'),
          );
          await t.ensureVisible(input);
          await t.enterText(input, '0');
          await button(
            t,
            language == 'ja' ? '個別額で置き換える' : 'Use individual amount',
          );
          expect(find.textContaining(first ? common : legacy), findsWidgets);
          await button(t, language == 'ja' ? '変更を保存' : 'Save change');
          expect(f.sent!.params['p_source_origin'], source.origin);
          expect(f.sent!.params['p_source_id'], source.id);
          expect(f.sent!.params['p_rate_yen'], 0);
          expect(f.sent!.params['p_expected_source'], f.value.sourceSnapshot);
          await t.pageBack();
          await t.pumpAndSettle();
        }
        expect(f.saves, 2);
        expect(t.takeException(), isNull);
      },
    );
    testWidgets(
      'same-name pending and revoked sources cannot resend $language',
      (t) async {
        final f = fixture.Fake(fixture.parse(duplicateSources91()))
          ..timeout = true;
        addTearDown(f.auth.close);
        await mount(t, f, language: language);
        await open(t, f, first: true);
        await button(
          t,
          language == 'ja' ? '個別額で置き換える' : 'Use individual amount',
        );
        await button(t, language == 'ja' ? '変更を保存' : 'Save change');
        expect(f.saves, 1);
        expect(
          t
              .widget<FilledButton>(
                find.widgetWithText(
                  FilledButton,
                  language == 'ja' ? '個別額で置き換える' : 'Use individual amount',
                ),
              )
              .onPressed,
          isNull,
        );
        f.identity = 'revoked-SID';
        f.auth.add('revoked-SID');
        await t.pumpAndSettle();
        expect(find.byType(TextField), findsNothing);
        expect(find.text('単位別に登録した共通手当'), findsNothing);
        expect(find.text('Company allowance registered by unit'), findsNothing);
        expect(f.saves, 1);
        expect(t.takeException(), isNull);
      },
    );
  }
  testWidgets('render compact list and the single-item edit page', (t) async {
    final raw = fixture.raw();
    final sources = raw['sources'] as List;
    sources.first['name'] = '鉄骨';
    sources.first['unit'] = 'day';
    sources.first['company_rates'] = [2500];
    sources.first['active'] = null;
    sources.first['available'] = true;
    sources.last['name'] = '鉄骨';
    sources.last['company_rates'] = [2500];
    sources.last['active']['mode'] = 'inherit';
    sources.last['active']['rate_yen'] = null;
    fixture.resnapshot(raw);
    final f = fixture.Fake(fixture.parse(raw));
    addTearDown(f.auth.close);
    await mount(t, f, realFont: true, language: 'ja');
    SkoLanguageController.pack.value = LanguagePackRegistry.resolve('ja');
    await t.pumpAndSettle();
    expect(find.byType(TextField), findsNothing);
    Future<void> capture(String name) async {
      final dir = Platform.environment['SKO_PANEL_RENDER_DIR'];
      if (dir == null) return;
      await t.runAsync(() async {
        final boundary = t.renderObject<RenderRepaintBoundary>(
          find.byKey(const ValueKey('override-render90')),
        );
        final image = await boundary.toImage(pixelRatio: 2);
        final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
        await Directory(dir).create(recursive: true);
        await File('$dir/$name.png').writeAsBytes(bytes!.buffer.asUint8List());
        image.dispose();
      });
    }

    await capture('compact-list92');
    await open(t, f);
    expect(find.byType(TextField), findsOneWidget);
    expect(find.byType(DropdownButtonFormField<int>), findsNothing);
    await capture('single-edit92');
    expect(t.takeException(), isNull);
  });
}
