import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'signature_capture_page.dart';

/// A device-local shortcut scoped to the authenticated person and company.
/// It is never used for a supervisor or as proof that a report is finalized.
class PersonalReportSignatureStore133 {
  PersonalReportSignatureStore133(this.preferences);
  final SharedPreferences preferences;
  String _key(String actor, String company) => 'sko-own-report-signature133:$actor:$company';
  SignatureResult? read({required String actor, required String company, required String name}) {
    try {
      final text = preferences.getString(_key(actor, company));
      if (text == null) return null;
      final row = jsonDecode(text);
      if (row is! Map || row['version'] != 1 || row['actor'] != actor || row['company'] != company || row['name'] != name) return null;
      final result = SignatureResult(signerName: name,
        strokes: SignatureResult.fromJson(row['signature']),
        canvasSize: SignatureResult.sizeFromJson(row['signature']));
      return result.hasDrawableInk ? result : null;
    } catch (_) { return null; }
  }
  Future<void> save({required String actor, required String company, required String name, required SignatureResult signature}) async {
    if (actor.isEmpty || company.isEmpty || name.isEmpty || signature.signerName != name || !signature.hasDrawableInk) {
      throw const FormatException('本人のサインを確認できません。');
    }
    final saved = await preferences.setString(_key(actor, company), jsonEncode({
      'version': 1, 'actor': actor, 'company': company, 'name': name, 'signature': signature.toJson(),
    }));
    if (!saved) throw StateError('この端末にサインを保存できませんでした。');
  }
}
