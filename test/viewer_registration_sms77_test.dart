import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sk_works/features/people/viewer_registration_repository71.dart';
import 'package:sk_works/features/people/viewer_registration_list_page71.dart';
import 'package:sk_works/features/people/viewer_registration_support_card77.dart';
import 'package:sk_works/features/people/member_card_permission.dart';

import 'viewer_registration_support77_test.dart' show viewer77, wid77;

class Gateway77 implements ViewerRegistrationGateway71 {
  Gateway77(this.raw);
  Map<String, dynamic> raw;
  bool fail = false;
  int loads = 0, saves = 0;
  @override
  String? get companyId => '00000000-0000-4000-8000-000000000004';
  @override
  Future<List<ViewerRegistrationRow71>> load() async {
    loads++;
    if (fail) throw StateError('denied');
    return [ViewerRegistrationRow71.fromJson(raw)];
  }

  @override
  Future<void> savePending(
    ViewerRegistrationRow71 row,
    Map<String, MemberCardAccess> cards,
  ) async {
    saves++;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  Future<Gateway77> showCard(
    WidgetTester t, {
    Map<String, dynamic>? raw,
    Future<bool> Function(Uri)? compose,
  }) async {
    final g = Gateway77(raw ?? viewer77(status: 'profile_pending'));
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: ViewerRegistrationSupportCard77(
              row: ViewerRegistrationRow71.fromJson(g.raw),
              english: false,
              gateway: g,
              openSmsComposer: compose ?? (_) async => true,
            ),
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
    return g;
  }

  Future<void> clickSms(WidgetTester t) async {
    final f = find.byKey(const ValueKey('viewer-advice-sms-$wid77'));
    await t.ensureVisible(f);
    await t.tap(f);
    await t.pumpAndSettle();
  }

  test('SMS only before registered; credential setup does not end support', () {
    expect(
      viewerAdviceSmsAllowed77(
        ViewerRegistrationRow71.fromJson(viewer77(status: 'password_changed')),
      ),
      true,
    );
    expect(
      viewerAdviceSmsAllowed77(
        ViewerRegistrationRow71.fromJson(
          viewer77(status: 'approval_pending', state: 'awaiting_approval'),
        ),
      ),
      true,
    );
    expect(
      viewerAdviceSmsAllowed77(
        ViewerRegistrationRow71.fromJson(
          viewer77(status: 'approved', state: 'registered', registered: true),
        ),
      ),
      false,
    );
  });
  test(
    'unknown/cancelled/no invitation/invalid phone never enables composer',
    () {
      for (final raw in [
        viewer77(state: 'needs_review'),
        viewer77(status: 'cancelled'),
        viewer77(state: 'not_invited', status: null),
        viewer77(phone: '0312345678'),
      ]) {
        expect(
          viewerAdviceSmsAllowed77(ViewerRegistrationRow71.fromJson(raw)),
          false,
        );
      }
    },
  );
  testWidgets('registered row has supporter copy but no SMS action', (t) async {
    await showCard(
      t,
      raw: viewer77(status: 'approved', state: 'registered', registered: true),
    );
    expect(
      find.byKey(const ValueKey('viewer-advice-copy-$wid77')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('viewer-advice-sms-$wid77')),
      findsNothing,
    );
  });
  testWidgets(
    'preview does not compose until explicit confirmation and live recheck',
    (t) async {
      final uris = <Uri>[];
      final g = await showCard(
        t,
        compose: (u) async {
          uris.add(u);
          return true;
        },
      );
      await clickSms(t);
      expect(uris, isEmpty);
      expect(g.loads, 0);
      expect(find.text('サポートSMSの内容確認'), findsOneWidget);
      expect(find.textContaining('この画面では送信しません'), findsOneWidget);
      await t.tap(find.text('SMS作成画面を開く'));
      await t.pumpAndSettle();
      expect(g.loads, 1);
      expect(g.saves, 0);
      expect(uris.single.scheme, 'sms');
      expect(uris.single.path, '+819000000000');
      expect(uris.single.queryParameters['body'], contains('承認一覧にはまだ表示されません'));
    },
  );
  testWidgets(
    'preview cancellation has no permission read or composer side effect',
    (t) async {
      var composed = 0;
      final g = await showCard(
        t,
        compose: (_) async {
          composed++;
          return true;
        },
      );
      await clickSms(t);
      await t.tap(find.text('戻る'));
      await t.pumpAndSettle();
      expect(composed, 0);
      expect(g.loads, 0);
      expect(g.saves, 0);
    },
  );
  testWidgets('registration completed during preview blocks stale advice', (
    t,
  ) async {
    var composed = 0;
    final g = await showCard(
      t,
      compose: (_) async {
        composed++;
        return true;
      },
    );
    await clickSms(t);
    g.raw = viewer77(status: 'approved', state: 'registered', registered: true);
    await t.tap(find.text('SMS作成画面を開く'));
    await t.pumpAndSettle();
    expect(composed, 0);
    expect(find.textContaining('再読み込みしてから案内'), findsOneWidget);
    expect(g.saves, 0);
  });
  testWidgets('permission loss during preview blocks composer', (t) async {
    var composed = 0;
    final g = await showCard(
      t,
      compose: (_) async {
        composed++;
        return true;
      },
    );
    await clickSms(t);
    g.fail = true;
    await t.tap(find.text('SMS作成画面を開く'));
    await t.pumpAndSettle();
    expect(composed, 0);
    expect(find.textContaining('現在の登録状況を確認できません'), findsOneWidget);
  });
  testWidgets('phone change during preview never sends to old number', (
    t,
  ) async {
    var composed = 0;
    final g = await showCard(
      t,
      compose: (_) async {
        composed++;
        return true;
      },
    );
    await clickSms(t);
    g.raw = viewer77(status: 'profile_pending', phone: '08000000000');
    await t.tap(find.text('SMS作成画面を開く'));
    await t.pumpAndSettle();
    expect(composed, 0);
  });
  testWidgets('additional raw secrets never enter advice URI', (t) async {
    final uris = <Uri>[];
    final raw = viewer77(status: 'profile_pending')
      ..addAll({
        'initial_password': 'synthetic-secret-not-for-advice',
        'approval_code': 'synthetic-code-not-for-advice',
      });
    await showCard(
      t,
      raw: raw,
      compose: (u) async {
        uris.add(u);
        return true;
      },
    );
    await clickSms(t);
    await t.tap(find.text('SMS作成画面を開く'));
    await t.pumpAndSettle();
    expect(uris.single.toString(), isNot(contains('synthetic-secret')));
    expect(uris.single.toString(), isNot(contains('synthetic-code')));
  });
  testWidgets('support text copy does not compose or mutate grants', (t) async {
    String? copied;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async {
          if (call.method == 'Clipboard.setData') {
            copied = (call.arguments as Map)['text'] as String;
          }
          return null;
        });
    addTearDown(
      () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, null),
    );
    var composed = 0;
    final g = await showCard(
      t,
      compose: (_) async {
        composed++;
        return true;
      },
    );
    final f = find.byKey(const ValueKey('viewer-advice-copy-$wid77'));
    await t.ensureVisible(f);
    await t.tap(f);
    await t.pumpAndSettle();
    expect(copied, contains('サポートする方へ'));
    expect(copied, contains('次の画面'));
    expect(composed, 0);
    expect(g.saves, 0);
  });
  testWidgets(
    'list groups pending and completed; registration contains no employee setup requirement',
    (t) async {
      final first = viewer77(status: 'profile_pending');
      final done =
          viewer77(status: 'approved', state: 'registered', registered: true)
            ..['worker_id'] = '00000000-0000-4000-8000-000000000011'
            ..['registration'] = {
              ...(viewer77(
                    status: 'approved',
                    state: 'registered',
                    registered: true,
                  )['registration']
                  as Map),
              'id': '00000000-0000-4000-8000-000000000011',
            };
      await t.pumpWidget(
        MaterialApp(
          home: ViewerRegistrationListPage71(
            gateway: MultiGateway77([first, done]),
          ),
        ),
      );
      await t.pumpAndSettle();
      expect(find.text('進行中 1人'), findsOneWidget);
      expect(find.text('完了済み 1人'), findsOneWidget);
      expect(find.textContaining('ひとり立ち'), findsNothing);
      expect(find.textContaining('ひと安心'), findsNothing);
    },
  );
  testWidgets('mobile large text support controls do not overflow', (t) async {
    t.view.physicalSize = const Size(320, 1100);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    final g = Gateway77(viewer77(status: 'profile_pending'));
    await t.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(textScaler: TextScaler.linear(1.6)),
          child: ViewerRegistrationListPage71(
            gateway: g,
            openAdviceSmsComposer: (_) async => true,
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
  });
}

class MultiGateway77 extends Gateway77 {
  MultiGateway77(this.all) : super(all.first);
  final List<Map<String, dynamic>> all;
  @override
  Future<List<ViewerRegistrationRow71>> load() async =>
      all.map(ViewerRegistrationRow71.fromJson).toList();
}
