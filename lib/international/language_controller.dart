import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/supabase_backend.dart';
import 'core/language_pack.dart';
import 'language_pack_registry.dart';
import 'language_location.dart';

class SkoLanguageController {
  SkoLanguageController._();

  static const _prefKey = 'sko_language_code';

  static final ValueNotifier<LanguagePack> pack = ValueNotifier<LanguagePack>(
    LanguagePackRegistry.resolve('ja'),
  );

  static bool _hasLocalPreference = false;

  static String get languageCode => pack.value.languageCode;
  static bool get isEnglish => languageCode == 'en';

  /// Subscribe an already-open page to locale changes without replacing its
  /// route or controllers. Call at the start of the page's build method.
  static void watch(BuildContext context) {
    Localizations.maybeLocaleOf(context);
  }

  static String tr(String source) => pack.value.translate(source);

  /// Translate known UI errors without modifying unknown server details.
  static String trError(String source) {
    final translated = tr(source);
    if (translated != source || !isEnglish) return translated;
    for (final prefix in const [
      'Bad state: ',
      'Exception: ',
      'FormatException: ',
    ]) {
      if (!source.startsWith(prefix)) continue;
      final message = source.substring(prefix.length);
      final localized = tr(message);
      if (localized != message) return localized;
    }
    return source;
  }

  static String trParams(String source, Map<String, Object?> parameters) =>
      pack.value.format(source, parameters);

  static Future<void> loadLocal({Uri? launchUri, Locale? deviceLocale}) async {
    final prefs = await SharedPreferences.getInstance();
    final stored = prefs.getString(_prefKey);
    final local = stored == 'ja' || stored == 'en' ? stored : null;
    final requested = (launchUri ?? Uri.base).queryParameters['lang'];
    final explicit = requested == 'ja' || requested == 'en' ? requested : null;
    final device =
        deviceLocale ?? WidgetsBinding.instance.platformDispatcher.locale;
    final selected =
        explicit ?? local ?? (device.languageCode == 'en' ? 'en' : 'ja');
    _hasLocalPreference =
        explicit != null || local != null;
    pack.value = LanguagePackRegistry.resolve(selected);
    if (explicit != null && stored != explicit) {
      await prefs.setString(_prefKey, explicit);
    }
  }

  static Future<void> syncFromCloud() async {
    if (_hasLocalPreference || !SupabaseBackend.isInitialized) return;
    final user = SupabaseBackend.client.auth.currentUser;
    if (user == null) return;

    final memberships = await SupabaseBackend.client
        .from('company_members')
        .select('company_id')
        .eq('user_id', user.id)
        .limit(1);
    if (memberships.isEmpty) return;

    final companyId = memberships.first['company_id']?.toString();
    if (companyId == null || companyId.isEmpty) return;

    final rows = await SupabaseBackend.client
        .from('company_language_preferences')
        .select('language')
        .eq('company_id', companyId)
        .limit(1);
    if (rows.isEmpty) return;

    final code = rows.first['language']?.toString();
    await _apply(code);
  }

  static Future<void> setLanguage(String code, {bool saveCloud = true}) async {
    final resolved = LanguagePackRegistry.resolve(code);
    await _apply(resolved.languageCode);
    writeLanguageLocation(resolved.languageCode);

    if (!saveCloud || !SupabaseBackend.isInitialized) return;
    final user = SupabaseBackend.client.auth.currentUser;
    if (user == null) return;

    final memberships = await SupabaseBackend.client
        .from('company_members')
        .select('company_id, role')
        .eq('user_id', user.id)
        .limit(1);
    if (memberships.isEmpty) return;

    final row = memberships.first;
    final role = row['role']?.toString() ?? 'viewer';
    if (role != 'owner' && role != 'admin') return;

    final companyId = row['company_id']?.toString();
    if (companyId == null || companyId.isEmpty) return;

    await SupabaseBackend.client.from('company_language_preferences').upsert({
      'company_id': companyId,
      'language': resolved.languageCode,
    });
  }

  static Future<void> _apply(String? code) async {
    final resolved = LanguagePackRegistry.resolve(code);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefKey, resolved.languageCode);
    _hasLocalPreference = true;
    if (pack.value.languageCode != resolved.languageCode) {
      pack.value = resolved;
    }
  }
}
