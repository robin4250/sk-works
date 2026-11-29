import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:sk_works/features/payroll/common_allowance_override_repository.dart';
import 'package:sk_works/features/payroll/common_allowance_override_panel.dart';
import 'package:sk_works/international/language_controller.dart';
import 'package:sk_works/international/language_pack_registry.dart';

const cid = '00000000-0000-0000-0000-000000000001';
const wid = '00000000-0000-0000-0000-000000000020';
Map<String, dynamic> raw() =>
    jsonDecode(
          File(
            'test/fixtures/common_allowance_override/workspace.json',
          ).readAsStringSync(),
        )
        as Map<String, dynamic>;
CommonAllowanceOverrideWorkspace parse(Map<String, dynamic> x) =>
    CommonAllowanceOverrideWorkspace.parse(
      x,
      companyId: cid,
      workerId: wid,
      month: '2021-06-01',
    );
void resnapshot(Map<String, dynamic> x) {
  x['source_snapshot'] = {
    for (final k in [
      'company_id',
      'worker_id',
      'month',
      'revision',
      'sources',
      'legacy_slots',
      'frozen',
    ])
      k: jsonDecode(jsonEncode(x[k])),
  };
}

class Fake implements CommonAllowanceOverrideGateway {
  Fake(this.value);
  CommonAllowanceOverrideWorkspace value;
  String? identity = 'sessionA';
  final auth = StreamController<String?>.broadcast(sync: true);
  int saves = 0, checks = 0;
  bool timeout = false;
  Object? failure;
  CommonAllowanceOverrideCommand? sent;
  @override
  String? get sessionIdentity => identity;
  @override
  Stream<String?> get sessionChanges => auth.stream;
  @override
  Future<CommonAllowanceOverrideWorkspace> load(
    String c,
    String w,
    String m,
  ) async => value;
  @override
  Future<CommonAllowanceOverrideWorkspace> save(
    CommonAllowanceOverrideCommand c,
  ) async {
    saves++;
    sent = c;
    if (failure != null) throw failure!;
    if (timeout) throw TimeoutException('unknown');
    return value;
  }

  @override
  Future<bool> applied(CommonAllowanceOverrideCommand c) async {
    checks++;
    return false;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('actual SQL workspace contract parses and original slot remains', () {
    final w = parse(raw());
    expect(w.sources.last.active!.rateYen, 700);
    expect(w.legacySlots.first['rate_yen'], 1000.25);
    expect(w.history, isNotEmpty);
  });
  test('zero override carries exact source receipt and no additive field', () {
    final w = parse(raw());
    final c = CommonAllowanceOverrideCommand(
      workspace: w,
      source: w.sources.last,
      mode: 'override',
      rateYen: 0,
      legacySlot: 1,
    );
    expect(c.params['p_rate_yen'], 0);
    expect(c.params['p_expected_source'], w.sourceSnapshot);
    expect(c.params['p_source_id'], w.sources.last.id);
    expect(c.params, hasLength(13));
  });
  for (final field in [
    'company_id',
    'worker_id',
    'month',
    'revision',
    'sources',
    'legacy_slots',
    'frozen',
  ]) {
    test('tampered snapshot $field rejected', () {
      final x = raw();
      (x['source_snapshot'] as Map)[field] = null;
      expect(() => parse(x), throwsFormatException);
    });
  }
  test('other company response rejected', () {
    final x = raw();
    x['company_id'] = '00000000-0000-0000-0000-000000000002';
    resnapshot(x);
    expect(() => parse(x), throwsFormatException);
  });
  test('read capability blocks command', () {
    final x = raw()..['can_edit'] = false;
    final w = parse(x);
    expect(
      () => CommonAllowanceOverrideCommand(
        workspace: w,
        source: w.sources.last,
        mode: 'override',
        rateYen: 0,
        legacySlot: null,
      ),
      throwsFormatException,
    );
  });
  test('same name detached identity cannot be substituted', () {
    final w = parse(raw());
    final other = parse(raw());
    expect(
      () => CommonAllowanceOverrideCommand(
        workspace: w,
        source: other.sources.last,
        mode: 'override',
        rateYen: 700,
        legacySlot: 1,
      ),
      throwsFormatException,
    );
  });
  test('retired source permits only release with null binding', () {
    final x = raw();
    (x['sources'] as List).last['available'] = false;
    resnapshot(x);
    final w = parse(x), s = w.sources.last;
    expect(
      () => CommonAllowanceOverrideCommand(
        workspace: w,
        source: s,
        mode: 'override',
        rateYen: 700,
        legacySlot: 1,
      ),
      throwsFormatException,
    );
    expect(
      () => CommonAllowanceOverrideCommand(
        workspace: w,
        source: s,
        mode: 'inherit',
        rateYen: null,
        legacySlot: 1,
      ),
      throwsFormatException,
    );
    expect(
      CommonAllowanceOverrideCommand(
        workspace: w,
        source: s,
        mode: 'inherit',
        rateYen: null,
        legacySlot: null,
      ).params['p_legacy_slot'],
      null,
    );
  });
  test('workspace data immutable after parsing', () {
    final x = raw(), w = parse(x);
    (x['legacy_slots'] as List).first['rate_yen'] = 99;
    expect(w.legacySlots.first['rate_yen'], 1000.25);
    expect(() => w.sourceSnapshot['revision'] = 9, throwsUnsupportedError);
  });
  Future<void> mount(
    WidgetTester t,
    Fake f, {
    double width = 390,
    double scale = 1,
  }) async {
    t.view.reset();
    t.view.physicalSize = Size(width, 1800);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(
            size: Size(width, 1800),
            textScaler: TextScaler.linear(scale),
          ),
          child: Scaffold(
            body: SingleChildScrollView(
              child: CommonAllowanceOverridePanel(
                gateway: f,
                companyId: cid,
                workerId: wid,
                month: '2021-06-01',
                parentCanEdit: true,
              ),
            ),
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
    final tile = find.byKey(
      ValueKey('common-override-item-${f.value.sources.last.key}'),
    );
    await t.ensureVisible(tile);
    await t.tap(tile);
    await t.pumpAndSettle();
  }

  for (final language in ['ja', 'en']) {
    testWidgets(
      '$language narrow enlarged panel stays in bounds and revokes open controls',
      (t) async {
        SkoLanguageController.pack.value = LanguagePackRegistry.resolve(
          language,
        );
        final f = Fake(parse(raw()));
        addTearDown(f.auth.close);
        await mount(t, f, width: 320, scale: 1.5);
        expect(t.takeException(), null);
        expect(find.byType(TextField), findsWidgets);
        f.identity = null;
        f.auth.add(null);
        await t.pumpAndSettle();
        expect(find.byType(TextField), findsNothing);
        expect(f.saves, 0);
      },
    );
  }
  testWidgets('unknown save blocks repeat and only queries durable status', (
    t,
  ) async {
    SkoLanguageController.pack.value = LanguagePackRegistry.resolve('en');
    final f = Fake(parse(raw()))..timeout = true;
    addTearDown(f.auth.close);
    await mount(t, f);
    final button = find.text('Use individual amount').last;
    await t.ensureVisible(button);
    await t.tap(button);
    await t.pumpAndSettle();
    expect(find.textContaining('whole payroll month'), findsOneWidget);
    expect(find.textContaining('¥1000'), findsWidgets);
    await t.tap(find.text('Save change'));
    await t.pumpAndSettle();
    expect(f.saves, 1);
    final state = find.text('Check saved state');
    await t.ensureVisible(state);
    await t.tap(state);
    await t.pumpAndSettle();
    expect(f.checks, 1);
    expect(f.saves, 1);
    expect(t.takeException(), null);
  });
  testWidgets(
    'definitive CAS rejection unlocks explicit reload without resending',
    (t) async {
      SkoLanguageController.pack.value = LanguagePackRegistry.resolve('en');
      final f = Fake(parse(raw()))
        ..failure = const PostgrestException(message: 'stale', code: '40001');
      addTearDown(f.auth.close);
      await mount(t, f);
      final button = find.text('Use individual amount').last;
      await t.ensureVisible(button);
      await t.tap(button);
      await t.pumpAndSettle();
      await t.tap(find.text('Save change'));
      await t.pumpAndSettle();
      expect(f.saves, 1);
      expect(find.text('Check saved state'), findsNothing);
      expect(find.text('Reload'), findsOneWidget);
      expect(find.byType(TextField), findsNothing);
    },
  );
}
