import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sk_works/features/companies/trade_company_invitation_page.dart';
import 'package:sk_works/international/language_controller.dart';
import 'package:sk_works/international/language_pack_registry.dart';
import 'package:sk_works/international/language_uri.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  tearDown(() {
    SkoLanguageController.pack.value = LanguagePackRegistry.resolve('ja');
  });

  test(
    'English invitation URL overrides saved Japanese without changing its token',
    () async {
      const token = '0123456789abcdef0123456789abcdef0123456789abcdef';
      final uri = Uri.parse(
        'https://app.skojapan.com/?lang=en#/?customer_invite=$token',
      );
      final original = uri.toString();
      final invitation = readTradeCompanyInvitation(uri)!;
      SharedPreferences.setMockInitialValues({
        'sko_language_code': 'ja',
        'test_invitation_token': token,
      });

      await SkoLanguageController.loadLocal(
        launchUri: uri,
        deviceLocale: const Locale('ja', 'JP'),
      );

      expect(SkoLanguageController.languageCode, 'en');
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('sko_language_code'), 'en');
      expect(prefs.getString('test_invitation_token'), token);
      expect(uri.toString(), original);
      expect(readTradeCompanyInvitation(uri), invitation);
      expect(readTradeCompanyInvitation(uri)!.code, token);
    },
  );

  test(
    'explicit Japanese URL overrides saved English and English device',
    () async {
      SharedPreferences.setMockInitialValues({'sko_language_code': 'en'});
      await SkoLanguageController.loadLocal(
        launchUri: Uri.parse(
          'https://app.skojapan.com/?lang=ja#/?guide_invite=unchanged',
        ),
        deviceLocale: const Locale('en', 'US'),
      );
      expect(SkoLanguageController.languageCode, 'ja');
      expect(
        (await SharedPreferences.getInstance()).getString('sko_language_code'),
        'ja',
      );
    },
  );

  test(
    'unsupported URL language preserves an existing local preference',
    () async {
      SharedPreferences.setMockInitialValues({'sko_language_code': 'ja'});
      await SkoLanguageController.loadLocal(
        launchUri: Uri.parse('https://app.skojapan.com/?lang=unsupported'),
        deviceLocale: const Locale('en', 'GB'),
      );
      expect(SkoLanguageController.languageCode, 'ja');
      expect(
        (await SharedPreferences.getInstance()).getString('sko_language_code'),
        'ja',
      );
    },
  );

  test(
    'unsupported URL language falls through to English device on first visit',
    () async {
      SharedPreferences.setMockInitialValues({});
      await SkoLanguageController.loadLocal(
        launchUri: Uri.parse('https://app.skojapan.com/?lang=unsupported'),
        deviceLocale: const Locale('en', 'US'),
      );
      expect(SkoLanguageController.languageCode, 'en');
    },
  );

  test('saved local language takes precedence over device language', () async {
    SharedPreferences.setMockInitialValues({'sko_language_code': 'en'});
    await SkoLanguageController.loadLocal(
      launchUri: Uri.parse('https://app.skojapan.com/'),
      deviceLocale: const Locale('ja', 'JP'),
    );
    expect(SkoLanguageController.languageCode, 'en');
  });

  test('first visit on a non-English device starts in Japanese', () async {
    SharedPreferences.setMockInitialValues({});
    await SkoLanguageController.loadLocal(
      launchUri: Uri.parse('https://app.skojapan.com/'),
      deviceLocale: const Locale('fr', 'FR'),
    );
    expect(SkoLanguageController.languageCode, 'ja');
  });
  test(
    'manual URL language change preserves repeated query values and exact invitation fragment',
    () {
      const token = '0123456789abcdef0123456789abcdef0123456789abcdef';
      final original = Uri.parse(
        'https://app.skojapan.com/invite/path?lang=ja&tag=read&tag=edit&token=a%2Bb%3Dc%26d&redirect_uri=https%3A%2F%2Fapp.skojapan.com%2Fcontinue%3Fx%3D1%26y%3D2#/?customer_invite=$token',
      );
      final changed = withLanguageQuery(original, 'en');
      expect(changed.scheme, original.scheme);
      expect(changed.userInfo, original.userInfo);
      expect(changed.host, original.host);
      expect(changed.port, original.port);
      expect(changed.path, original.path);
      expect(changed.fragment, original.fragment);
      expect(
        changed.toString().split('#').last,
        original.toString().split('#').last,
      );
      expect(changed.queryParametersAll['lang'], ['en']);
      final originalOther = Map<String, List<String>>.from(
        original.queryParametersAll,
      )..remove('lang');
      final changedOther = Map<String, List<String>>.from(
        changed.queryParametersAll,
      )..remove('lang');
      expect(changedOther, originalOther);
      expect(changed.queryParametersAll['tag'], ['read', 'edit']);
      expect(changed.queryParameters['token'], 'a+b=c&d');
      expect(
        readTradeCompanyInvitation(changed),
        readTradeCompanyInvitation(original),
      );
      expect(readTradeCompanyInvitation(changed)!.code, token);
      final japanese = withLanguageQuery(changed, 'ja');
      expect(japanese.queryParametersAll['lang'], ['ja']);
      expect(japanese.fragment, original.fragment);
      expect(
        japanese.queryParametersAll['token'],
        original.queryParametersAll['token'],
      );
    },
  );

  test(
    'manual URL language change does not alter OAuth state or callback data',
    () {
      final original = Uri.parse(
        'https://app.skojapan.com/?state=opaque%2Bstate%3D&code=single-use-code&code_verifier=verifier%26data#access_token=opaque.jwt.token&refresh_token=retained-refresh&type=recovery',
      );
      final changed = withLanguageQuery(original, 'en');
      for (final key in ['state', 'code', 'code_verifier']) {
        expect(
          changed.queryParametersAll[key],
          original.queryParametersAll[key],
        );
      }
      expect(changed.fragment, original.fragment);
      expect(changed.queryParameters['lang'], 'en');
    },
  );

  test('unsupported manual URL language leaves the original URI unchanged', () {
    final original = Uri.parse(
      'https://app.skojapan.com/?lang=ja&token=retained#/?guide_invite=10000000-0000-4000-8000-000000000042',
    );
    expect(withLanguageQuery(original, 'unsupported'), same(original));
    expect(original.queryParameters['lang'], 'ja');
  });
}
