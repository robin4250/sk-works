import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sk_works/data/supabase_backend.dart';
import 'package:sk_works/features/auth/secondary_entry_access.dart';
import 'package:sk_works/features/auth/secondary_protected_page.dart';
import 'common_allowance_entry_access_test.dart' show session;

class Entry extends SecondaryEntryAccess {
  bool opened = false, suspended = false;
  int closed = 0;
  Completer<bool>? pending;
  Completer<void>? preparation;
  final passwords = <String>[];
  @override
  bool get requiredByServer => true;
  @override
  bool get isOpen => opened && !suspended;
  @override
  bool get canResumeAfterBackground => true;
  @override
  bool get isSuspended => suspended;
  @override
  Future<void> prepare() async {}
  @override
  Future<bool> unlock(String password) async {
    passwords.add(password);
    opened = true;
    return true;
  }

  @override
  Future<void> prepareForPasswordAttempt() async {
    await preparation?.future;
  }

  @override
  void suspendForBackground() {
    suspended = true;
    notifyListeners();
  }

  @override
  Future<bool> resumeAfterBackground() async {
    final ok = await pending!.future;
    suspended = false;
    opened = ok;
    notifyListeners();
    return ok;
  }

  @override
  void invalidate() {
    opened = false;
    suspended = false;
    notifyListeners();
  }

  @override
  Future<void> close() async {
    closed++;
    invalidate();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('plugins.flutter.io/local_auth'),
          (_) async => false,
        );
    await SupabaseBackend.initializeForTesting(
      url: 'https://secondary-resume.invalid',
      publishableKey: 'synthetic-public',
      httpClient: MockClient(
        (r) async => http.Response(
          'true',
          200,
          headers: {'content-type': 'application/json'},
          request: r,
        ),
      ),
    );
    await SupabaseBackend.client.auth.setInitialSession(
      jsonEncode(session('00000000-0000-4000-8000-000000000099')),
    );
  });
  tearDown(() => SupabaseBackend.client.auth.stopAutoRefresh());
  Future<Entry> open(WidgetTester t) async {
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    SupabaseBackend.client.auth.stopAutoRefresh();
    final e = Entry();
    await t.pumpWidget(
      MaterialApp(
        home: SecondaryProtectedPage(
          title: '個別給与設定',
          entryAccess: () => e,
          child: const Scaffold(body: TextField(key: ValueKey('draft-value'))),
        ),
      ),
    );
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField).first, 'synthetic-secret');
    await t.tap(find.text('第2パスワードで開く'));
    await t.pumpAndSettle();
    await t.enterText(
      find.byKey(const ValueKey('draft-value')),
      'unsaved-value',
    );
    return e;
  }

  testWidgets(
    'background hides form and server-confirmed return retains unsaved state',
    (t) async {
      final e = await open(t);
      e.pending = Completer<bool>();
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      await t.pump();
      expect(find.byKey(const ValueKey('draft-value')), findsNothing);
      expect(e.isOpen, false);
      expect(e.closed, 0);
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      SupabaseBackend.client.auth.stopAutoRefresh();
      await t.pump();
      expect(find.byKey(const ValueKey('draft-value')), findsNothing);
      e.pending!.complete(true);
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('draft-value')), findsOneWidget);
      expect(find.text('unsaved-value'), findsOneWidget);
      await t.pumpWidget(const SizedBox());
      await t.pump();
    },
  );
  testWidgets(
    'failed revalidation returns password entry with no stale financial form',
    (t) async {
      final e = await open(t);
      e.pending = Completer<bool>();
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      await t.pump();
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      SupabaseBackend.client.auth.stopAutoRefresh();
      await t.pump();
      e.pending!.complete(false);
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('draft-value')), findsNothing);
      expect(find.text('第2パスワードで開く'), findsOneWidget);
      await t.pumpWidget(const SizedBox());
      await t.pump();
    },
  );
  testWidgets(
    'background during password reprepare cancels old input and fresh input recovers',
    (t) async {
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      SupabaseBackend.client.auth.stopAutoRefresh();
      final e = Entry();
      e.preparation = Completer<void>();
      await t.pumpWidget(
        MaterialApp(
          home: SecondaryProtectedPage(
            title: '個別給与設定',
            entryAccess: () => e,
            child: const Scaffold(body: Text('financial-ready')),
          ),
        ),
      );
      await t.pumpAndSettle();
      await t.enterText(find.byType(TextField).first, 'old-entry');
      await t.tap(find.text('第2パスワードで開く'));
      await t.pump();
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      await t.pump();
      e.preparation!.complete();
      e.preparation = null;
      await t.pump();
      expect(e.passwords, isEmpty);
      expect(find.text('financial-ready'), findsNothing);
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      SupabaseBackend.client.auth.stopAutoRefresh();
      await t.pump();
      await t.enterText(find.byType(TextField).first, 'new-entry');
      await t.tap(find.text('第2パスワードで開く'));
      await t.pumpAndSettle();
      expect(e.passwords, ['new-entry']);
      expect(find.text('financial-ready'), findsOneWidget);
      await t.pumpWidget(const SizedBox());
      await t.pump();
    },
  );
  for (final approved in [true, false]) {
    testWidgets(
      'root curtain protects child route and ${approved ? 'retains' : 'closes'} it after recheck',
      (t) async {
        final e = await open(t);
        var taps = 0;
        final navigation = Navigator.of(
          t.element(find.byKey(const ValueKey('draft-value'))),
        );
        unawaited(
          navigation.push(
            MaterialPageRoute<void>(
              builder: (_) => Scaffold(
                body: Center(
                  child: TextButton(
                    key: const ValueKey('nested-financial'),
                    onPressed: () => taps++,
                    child: const Text('nested-secret'),
                  ),
                ),
              ),
            ),
          ),
        );
        await t.pumpAndSettle();
        final target = t.getCenter(
          find.byKey(const ValueKey('nested-financial')),
        );
        e.pending = Completer<bool>();
        t.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
        await t.pump();
        expect(
          find.byKey(const ValueKey('secondary-entry-privacy-curtain')),
          findsOneWidget,
        );
        final cover = t.getRect(
          find.byKey(const ValueKey('secondary-entry-privacy-curtain')),
        );
        expect(cover.contains(target), isTrue);
        await t.tapAt(target);
        await t.pump();
        expect(taps, 0);
        t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
        SupabaseBackend.client.auth.stopAutoRefresh();
        await t.pump();
        expect(
          find.byKey(const ValueKey('secondary-entry-privacy-curtain')),
          findsOneWidget,
        );
        e.pending!.complete(approved);
        await t.pumpAndSettle();
        expect(
          find.byKey(const ValueKey('secondary-entry-privacy-curtain')),
          findsNothing,
        );
        if (approved) {
          expect(
            find.byKey(const ValueKey('nested-financial')),
            findsOneWidget,
          );
          await t.tapAt(target);
          expect(taps, 1);
          navigation.pop();
          await t.pumpAndSettle();
          expect(find.text('unsaved-value'), findsOneWidget);
        } else {
          expect(find.byKey(const ValueKey('nested-financial')), findsNothing);
          expect(find.text('第2パスワードで開く'), findsOneWidget);
        }
        await t.pumpWidget(const SizedBox());
        await t.pump();
      },
    );
  }
}
