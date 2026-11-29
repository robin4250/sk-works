import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:sk_works/features/notifications/sko_announcements.dart';
import 'package:sk_works/international/language_controller.dart';
import 'package:sk_works/international/language_pack_registry.dart';
import 'scoped_required_document_attention_test.dart' as base;

class _Fixture extends base.Fixture {
  int reads = 0;
  @override
  Future<http.Response> respond(http.Request request) async {
    if (request.url.path != '/rest/v1/sko_announcements') {
      return super.respond(request);
    }
    reads++;
    return http.Response(
      jsonEncode([
        {
          'id': 'synthetic-notice',
          'kind': 'operations',
          'body': '入力された本文 Custom text',
          'published_at': '2026-11-29T00:00:00Z',
          'sko_announcement_confirmations': [],
        },
      ]),
      200,
      headers: {'content-type': 'application/json'},
      request: request,
    );
  }
}

void main() {
  final original = SkoLanguageController.pack.value;
  tearDown(() => SkoLanguageController.pack.value = original);
  for (final width in [320.0, 768.0]) {
    testWidgets(
      'cached announcement switches JA/EN/JA without another read at $width',
      (tester) async {
        final fixture = _Fixture();
        await tester.runAsync(() => fixture.login(base.sidA));
        tester.view.physicalSize = Size(width, 1000);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        Widget host(String company, [int refresh = 0]) =>
            ValueListenableBuilder(
              valueListenable: SkoLanguageController.pack,
              builder: (_, language, _) => MaterialApp(
                locale: Locale(language.languageCode),
                supportedLocales: const [Locale('ja'), Locale('en')],
                localizationsDelegates: GlobalMaterialLocalizations.delegates,
                home: Scaffold(
                  body: MediaQuery(
                    data: MediaQueryData(
                      size: Size(width, 1000),
                      textScaler: const TextScaler.linear(1.6),
                    ),
                    child: SkoAnnouncementCards(
                      home: true,
                      companyId: company,
                      client: fixture.client,
                      refreshToken: refresh,
                    ),
                  ),
                ),
              ),
            );
        Future<void> settleReads() async {
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 20)),
          );
          await tester.pumpAndSettle();
        }

        SkoLanguageController.pack.value = LanguagePackRegistry.resolve('ja');
        await tester.pumpWidget(host(base.company));
        await settleReads();
        expect(fixture.reads, 1);
        expect(
          find.text(SkoLanguageController.tr('SKOJAPAN.com運営チーム')),
          findsOneWidget,
        );
        // Recreate the home card: the previous snapshot must be available immediately.
        await tester.pumpWidget(const SizedBox());
        await tester.pumpWidget(host(base.company));
        await tester.pump();
        expect(fixture.reads, 1);
        for (final language in ['en', 'ja']) {
          SkoLanguageController.pack.value = LanguagePackRegistry.resolve(
            language,
          );
          await tester.pumpAndSettle();
          expect(
            find.text(SkoLanguageController.tr('SKOJAPAN.com運営チーム')),
            findsOneWidget,
          );
          expect(find.textContaining('入力された本文 Custom text'), findsOneWidget);
          expect(fixture.reads, 1);
          expect(tester.takeException(), isNull);
        }
        // An explicit refresh and a company switch both bypass the old snapshot.
        await tester.pumpWidget(host(base.company, 1));
        await settleReads();
        expect(fixture.reads, 2);
        await tester.pumpWidget(host(base.other, 1));
        await settleReads();
        expect(fixture.reads, 3);
        await tester.pumpWidget(const SizedBox());
        await tester.runAsync(() => fixture.login(base.sidB));
        await tester.pumpWidget(host(base.company));
        await settleReads();
        expect(
          fixture.reads,
          4,
          reason: 'A fresh login must not reuse the old session display.',
        );
        await tester.pumpWidget(const SizedBox());
        await tester.runAsync(fixture.client.dispose);
      },
    );
  }
}
