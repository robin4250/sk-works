import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_platform_interface.dart';
import 'package:sk_works/features/daily_reports/personal_report_signature_store133.dart';
import 'package:sk_works/features/daily_reports/signature_capture_page.dart';
import 'package:sk_works/features/profile/profile_signature_card139.dart';

class Access extends ProfileSignatureAccess139 {
  String? value = 'actor/sid/company';
  final events = StreamController<String?>.broadcast();
  ProfileSignatureIdentity139? identity = const ProfileSignatureIdentity139(
    actor: 'actor',
    company: 'company',
    worker: 'worker',
    name: '本人',
  );
  @override
  String? get scope => value;
  @override
  Stream<String?> get changes => events.stream;
  @override
  Future<ProfileSignatureIdentity139?> loadIdentity() async => identity;
  @override
  Future<PersonalReportSignatureStore133> loadStore() async =>
      PersonalReportSignatureStore133(await SharedPreferences.getInstance());
}

class FailOncePlatform extends InMemorySharedPreferencesStore {
  FailOncePlatform() : super.empty();
  bool fail = false;
  @override
  Future<bool> setValue(String type, String key, Object value) async {
    if (fail) {
      fail = false;
      return false;
    }
    return super.setValue(type, key, value);
  }
}

const oldInk = SignatureResult(
  signerName: '本人',
  canvasSize: Size(500, 150),
  strokes: [
    [Offset(.1, .1), Offset(.3, .8)],
  ],
);

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));
  Future<void> show(WidgetTester t, Access access, {Key? key}) async {
    t.view.physicalSize = const Size(844, 390);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: ProfileSignatureCard139(key: key, access: access),
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
  }

  Future<void> draw(WidgetTester t) async {
    final surface = find.byKey(const ValueKey('signature-drawing-surface'));
    final rect = t.getRect(surface);
    final gesture = await t.startGesture(rect.topLeft + const Offset(25, 25));
    await gesture.moveBy(const Offset(30, 10));
    await gesture.moveBy(const Offset(30, 20));
    await gesture.up();
    await t.pump();
  }

  Future<void> open(WidgetTester t) async {
    await t.tap(find.byKey(const ValueKey('profile-signature-register139')));
    await t.pumpAndSettle();
    expect(find.byType(SignatureCapturePage), findsOneWidget);
  }

  Future<PersonalReportSignatureStore133> store() async =>
      PersonalReportSignatureStore133(await SharedPreferences.getInstance());
  Future<void> clean(WidgetTester t, Access access) async {
    await t.pumpWidget(const SizedBox());
    await t.pumpAndSettle();
    await access.events.close();
  }

  testWidgets(
    'profile tap draw register and reopen share the daily-report shortcut',
    (t) async {
      final access = Access();
      await show(t, access);
      await open(t);
      await draw(t);
      await t.tap(find.text('登録'));
      await t.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('profile-signature-preview139')),
        findsOneWidget,
      );
      expect(find.text('書き直して登録'), findsOneWidget);
      final saved = (await store()).read(
        actor: 'actor',
        company: 'company',
        name: '本人',
      );
      expect(saved?.hasDrawableInk, isTrue);
      expect(
        (await store()).read(actor: 'other', company: 'company', name: '本人'),
        isNull,
      );
      await show(t, access, key: const ValueKey('reopened'));
      expect(
        find.byKey(const ValueKey('profile-signature-preview139')),
        findsOneWidget,
      );
      expect(t.takeException(), isNull);
      await clean(t, access);
    },
  );
  testWidgets(
    'cancel and an unconfirmed replacement retain the old signature',
    (t) async {
      final s = await store();
      await s.save(
        actor: 'actor',
        company: 'company',
        name: '本人',
        signature: oldInk,
      );
      final access = Access();
      await show(t, access);
      await open(t);
      await t.tap(find.byType(CloseButton));
      await t.pumpAndSettle();
      expect(
        jsonEncode(
          s.read(actor: 'actor', company: 'company', name: '本人')!.toJson(),
        ),
        jsonEncode(oldInk.toJson()),
      );
      await open(t);
      await draw(t);
      access.identity = null;
      await t.tap(find.text('登録'));
      await t.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('profile-signature-error139')),
        findsOneWidget,
      );
      expect(
        jsonEncode(
          s.read(actor: 'actor', company: 'company', name: '本人')!.toJson(),
        ),
        jsonEncode(oldInk.toJson()),
      );
      await clean(t, access);
    },
  );
  testWidgets(
    'session A B A during drawing closes only its capture and saves nothing',
    (t) async {
      final access = Access();
      await show(t, access);
      await open(t);
      await draw(t);
      access.value = 'other/sid/company';
      access.events.add(access.value);
      access.value = 'actor/sid/company';
      access.events.add(access.value);
      await t.pumpAndSettle();
      expect(find.byType(SignatureCapturePage), findsNothing);
      expect(
        (await store()).read(actor: 'actor', company: 'company', name: '本人'),
        isNull,
      );
      expect(t.takeException(), isNull);
      await clean(t, access);
    },
  );
  testWidgets(
    'new registration overwrites only after success and small layout stays readable',
    (t) async {
      final s = await store();
      await s.save(
        actor: 'actor',
        company: 'company',
        name: '本人',
        signature: oldInk,
      );
      final access = Access();
      await show(t, access);
      await open(t);
      await draw(t);
      await t.tap(find.text('登録'));
      await t.pumpAndSettle();
      expect(
        jsonEncode(
          s.read(actor: 'actor', company: 'company', name: '本人')!.toJson(),
        ),
        isNot(jsonEncode(oldInk.toJson())),
      );
      t.view.physicalSize = const Size(320, 640);
      await t.pumpWidget(
        MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: const TextScaler.linear(2)),
            child: child!,
          ),
          home: Scaffold(
            body: SingleChildScrollView(
              child: ProfileSignatureCard139(
                key: const ValueKey('narrow'),
                access: access,
              ),
            ),
          ),
        ),
      );
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
      await clean(t, access);
    },
  );
  test(
    'failed native replacement ACK restores both the old cache and persisted value',
    () async {
      SharedPreferences.resetStatic();
      final platform = FailOncePlatform();
      SharedPreferencesStorePlatform.instance = platform;
      final s = await store();
      await s.save(
        actor: 'actor',
        company: 'company',
        name: '本人',
        signature: oldInk,
      );
      platform.fail = true;
      const next = SignatureResult(
        signerName: '本人',
        canvasSize: Size(500, 150),
        strokes: [
          [Offset(.2, .1), Offset(.8, .8)],
        ],
      );
      await expectLater(
        s.save(actor: 'actor', company: 'company', name: '本人', signature: next),
        throwsStateError,
      );
      expect(
        jsonEncode(
          s.read(actor: 'actor', company: 'company', name: '本人')!.toJson(),
        ),
        jsonEncode(oldInk.toJson()),
      );
      SharedPreferences.resetStatic();
      final reopened = await store();
      expect(
        jsonEncode(
          reopened
              .read(actor: 'actor', company: 'company', name: '本人')!
              .toJson(),
        ),
        jsonEncode(oldInk.toJson()),
      );
    },
  );
}
