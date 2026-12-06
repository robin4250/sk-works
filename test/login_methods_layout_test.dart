import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:sk_works/features/auth/secure_onboarding_pages.dart';
import 'package:sk_works/international/language_controller.dart';
import 'package:sk_works/international/language_pack_registry.dart';

import 'existing_google_login_test.dart' show FakeGoogle;

void main() {
  late SupabaseClient client;
  late FakeGoogle google;
  setUp(() {
    client = SupabaseClient(
      'https://login-layout.invalid',
      'public-fixture',
      authOptions: const AuthClientOptions(autoRefreshToken: false),
      httpClient: MockClient(
        (_) async => throw StateError('No external authentication'),
      ),
    );
    google = FakeGoogle(client);
  });
  tearDown(() async {
    await google.events.close();
    await client.dispose();
  });
  for (final platform in [TargetPlatform.iOS, TargetPlatform.android]) {
    for (final language in ['ja', 'en']) {
      testWidgets(
        'four login choices fit ${platform.name} $language at 320px and 160% text',
        (tester) async {
          debugDefaultTargetPlatformOverride = platform;
          SkoLanguageController.pack.value = LanguagePackRegistry.resolve(
            language,
          );
          await tester.binding.setSurfaceSize(const Size(320, 900));
          try {
            await tester.pumpWidget(
              MaterialApp(
                locale: Locale(language),
                supportedLocales: const [Locale('ja'), Locale('en')],
                localizationsDelegates: GlobalMaterialLocalizations.delegates,
                builder: (context, child) => MediaQuery(
                  data: MediaQuery.of(
                    context,
                  ).copyWith(textScaler: TextScaler.linear(1.6)),
                  child: child!,
                ),
                home: SecureAuthPage(
                  googleLogin: google,
                  onAuthenticated: () {},
                ),
              ),
            );
            await tester.pumpAndSettle();
            await tester.tap(
              find.byKey(const ValueKey('other-login-methods131')),
            );
            await tester.pumpAndSettle();
            for (final method in ['google', 'apple', 'phone', 'email']) {
              expect(
                find.byKey(ValueKey('login-method-$method')),
                findsOneWidget,
              );
            }
            expect(tester.takeException(), isNull);
            final email = find.byKey(const ValueKey('login-method-email'));
            await tester.ensureVisible(email);
            await tester.tap(email);
            await tester.pumpAndSettle();
            expect(
              tester
                  .widget<TextField>(find.byType(TextField).first)
                  .keyboardType,
              TextInputType.emailAddress,
            );
            expect(tester.takeException(), isNull);
            expect(google.launches, 0);
            expect(client.auth.currentSession, isNull);
          } finally {
            await tester.pumpWidget(const SizedBox());
            debugDefaultTargetPlatformOverride = null;
            SkoLanguageController.pack.value = LanguagePackRegistry.resolve(
              'ja',
            );
            await tester.binding.setSurfaceSize(null);
          }
        },
      );
    }
  }
}
