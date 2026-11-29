import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sk_works/features/people/people_cloud_page.dart';
import 'package:sk_works/features/people/people_page.dart';
import 'package:sk_works/international/language_controller.dart';
import 'package:sk_works/international/language_pack_registry.dart';

const person = PersonRecord(
  id: 'employee-a',
  kind: PersonKind.employee,
  name: '長谷川慎之助',
  phone: '09012345678',
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  for (final language in ['ja', 'en']) {
    testWidgets(
      'explicit detail and independent phone preserve captured scope at320px $language',
      (t) async {
        SkoLanguageController.pack.value = LanguagePackRegistry.resolve(
          language,
        );
        t.view.physicalSize = const Size(320, 1000);
        t.view.devicePixelRatio = 1;
        addTearDown(t.view.reset);
        var calls = 0, details = 0;
        const company = 'company-a', sid = 'current-SID';
        await t.pumpWidget(
          MaterialApp(
            builder: (_, child) => MediaQuery(
              data: const MediaQueryData(textScaler: TextScaler.linear(1.8)),
              child: child!,
            ),
            home: Scaffold(
              body: Builder(
                builder: (context) => SingleChildScrollView(
                  child: PeopleDirectoryEntry93(
                    record: person,
                    subtitle: '社員 / 会社名 / 現場責任者',
                    canView: true,
                    onDetails: () {
                      details++;
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => Scaffold(
                            appBar: AppBar(title: const Text('Details')),
                            body: Text('$company/${person.id}/$sid'),
                          ),
                        ),
                      );
                    },
                    onCall: () => calls++,
                  ),
                ),
              ),
            ),
          ),
        );
        final button = find.byKey(
          const ValueKey('people-detail-button93-employee-a'),
        );
        expect(t.widget<FilledButton>(button).onPressed, isNotNull);
        final label = t.widget<Text>(
          find.descendant(of: button, matching: find.byType(Text)),
        );
        expect(
          label.textSpan!.toPlainText(),
          language == 'ja' ? '長谷川慎之助  詳細を見る' : '長谷川慎之助  View details',
        );
        await t.tap(button);
        await t.pumpAndSettle();
        expect(find.text('$company/${person.id}/$sid'), findsOneWidget);
        expect(details, 1);
        expect(calls, 0);
        await t.pageBack();
        await t.pumpAndSettle();
        final phone = find.byKey(
          const ValueKey('people-call-button93-employee-a'),
        );
        expect(t.widget<OutlinedButton>(phone).onPressed, isNotNull);
        expect(
          find.textContaining(language == 'ja' ? '電話する' : 'Call'),
          findsOneWidget,
        );
        await t.ensureVisible(phone);
        await t.tap(phone);
        await t.pumpAndSettle();
        expect(calls, 1);
        expect(details, 1);
        expect(t.takeException(), isNull);
      },
    );
  }
  testWidgets(
    'disabled access blocks detail and hides phone; no broad card tap',
    (t) async {
      var details = 0, calls = 0;
      final access = ValueNotifier(true);
      addTearDown(access.dispose);
      await t.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ValueListenableBuilder<bool>(
              valueListenable: access,
              builder: (_, enabled, _) => PeopleDirectoryEntry93(
                record: person,
                subtitle: '社員',
                canView: enabled,
                onDetails: () => details++,
                onCall: () => calls++,
              ),
            ),
          ),
        ),
      );
      expect(
        find.byKey(const ValueKey('people-call-button93-employee-a')),
        findsOneWidget,
      );
      access.value = false;
      await t.pumpAndSettle();
      final button = find.byKey(
        const ValueKey('people-detail-button93-employee-a'),
      );
      expect(t.widget<FilledButton>(button).onPressed, isNull);
      expect(
        find.byKey(const ValueKey('people-call-button93-employee-a')),
        findsNothing,
      );
      await t.tap(button);
      expect(details, 0);
      expect(calls, 0);
      expect(find.byType(ListTile), findsNothing);
    },
  );
  testWidgets('empty phone and partner detail keep separate entry semantics', (
    t,
  ) async {
    const partner = PersonRecord(
      id: 'partner-a',
      kind: PersonKind.partnerCompany,
      name: '協力会社',
    );
    var details = 0;
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PeopleDirectoryEntry93(
            record: partner,
            subtitle: '',
            canView: true,
            onDetails: () => details++,
            onCall: () => fail('no phone'),
          ),
        ),
      ),
    );
    expect(
      find.byKey(const ValueKey('people-call-button93-partner-a')),
      findsNothing,
    );
    await t.tap(find.byKey(const ValueKey('people-detail-button93-partner-a')));
    expect(details, 1);
  });
  testWidgets('render Japanese explicit employee detail button', (t) async {
    SkoLanguageController.pack.value = LanguagePackRegistry.resolve('ja');
    await (FontLoader('PeopleNoto93')..addFont(
          rootBundle.load('assets/fonts/web-ui/NotoSansJP-Regular.ttf'),
        ))
        .load();
    await (FontLoader(
      'MaterialIcons',
    )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
    t.view.physicalSize = const Size(320, 500);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      RepaintBoundary(
        key: const ValueKey('render93'),
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: ThemeData(fontFamily: 'PeopleNoto93'),
          home: Scaffold(
            body: SafeArea(
              child: PeopleDirectoryEntry93(
                record: person,
                subtitle: '社員 / 長谷川興業',
                canView: true,
                onDetails: () {},
                onCall: () {},
              ),
            ),
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
    expect(t.getSize(find.byType(Card)).height, lessThan(250));
    final dir = Platform.environment['SKO_PEOPLE_RENDER_DIR'];
    if (dir != null) {
      await t.runAsync(() async {
        final boundary = t.renderObject<RenderRepaintBoundary>(
          find.byKey(const ValueKey('render93')),
        );
        final image = await boundary.toImage(pixelRatio: 2);
        final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
        await Directory(dir).create(recursive: true);
        await File(
          '$dir/employee-detail-button93.png',
        ).writeAsBytes(bytes!.buffer.asUint8List());
        image.dispose();
      });
    }
    expect(t.takeException(), isNull);
  });
}
