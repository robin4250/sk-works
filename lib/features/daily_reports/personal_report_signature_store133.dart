import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'signature_capture_page.dart';

/// A device-local shortcut scoped to the authenticated person and company.
/// It is never used for a supervisor or as proof that a report is finalized.
class PersonalReportSignatureStore133 {
  PersonalReportSignatureStore133(this.preferences);
  final SharedPreferences preferences;
  static final _pending = <String, Future<void>>{};
  String _key(String actor, String company) =>
      'sko-own-report-signature133:$actor:$company';
  SignatureResult? read({
    required String actor,
    required String company,
    required String name,
  }) {
    try {
      final text = preferences.getString(_key(actor, company));
      if (text == null) return null;
      final row = jsonDecode(text);
      if (row is! Map ||
          row['version'] != 1 ||
          row['actor'] != actor ||
          row['company'] != company ||
          row['name'] != name) {
        return null;
      }
      final result = SignatureResult(
        signerName: name,
        strokes: SignatureResult.fromJson(row['signature']),
        canvasSize: SignatureResult.sizeFromJson(row['signature']),
      );
      return result.hasDrawableInk ? result : null;
    } catch (_) {
      return null;
    }
  }

  Future<void> save({
    required String actor,
    required String company,
    required String name,
    required SignatureResult signature,
  }) async {
    if (actor.isEmpty ||
        company.isEmpty ||
        name.isEmpty ||
        signature.signerName != name ||
        !signature.hasDrawableInk) {
      throw const FormatException('本人のサインを確認できません。');
    }
    final key = _key(actor, company);
    final before = _pending[key];
    final operation = () async {
      if (before != null) {
        try {
          await before;
        } catch (_) {
          /* A later explicit retry can proceed. */
        }
      }
      await _save(key, actor, company, name, signature);
    }();
    _pending[key] = operation;
    try {
      await operation;
    } finally {
      if (identical(_pending[key], operation)) _pending.remove(key);
    }
  }

  Future<void> _save(
    String key,
    String actor,
    String company,
    String name,
    SignatureResult signature,
  ) async {
    final previous = preferences.getString(key);
    final encoded = jsonEncode({
      'version': 1,
      'actor': actor,
      'company': company,
      'name': name,
      'signature': signature.toJson(),
    });
    try {
      final saved = await preferences.setString(key, encoded);
      if (!saved || preferences.getString(key) != encoded) {
        throw StateError('この端末にサインを保存できませんでした。');
      }
    } catch (_) {
      // SharedPreferences updates its cache before the native ACK. Restore the
      // previous shortcut on a failed replacement; never display it as saved.
      try {
        if (previous == null) {
          await preferences.remove(key);
        } else {
          await preferences.setString(key, previous);
        }
      } catch (_) {
        /* The caller must keep the registration marked failed. */
      }
      rethrow;
    }
  }
}
