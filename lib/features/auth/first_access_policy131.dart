import 'package:shared_preferences/shared_preferences.dart';

/// Presentation preference only. The server remains the authority for access.
class FirstAccessPresentation131 {
  static const key = 'sko_first_access_completed131';
  static Future<bool> completed() async {
    try {
      return (await SharedPreferences.getInstance()).getBool(key) ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<void> remember() async {
    try {
      await (await SharedPreferences.getInstance()).setBool(key, true);
    } catch (_) {
      /* A presentation preference must never block authentication. */
    }
  }
}

enum FirstAccessCredential131 { employee, approval, unavailable }

FirstAccessCredential131 classifyFirstAccess131(String code) {
  if (RegExp(
    r'^SKO-B-[ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnopqrstuvwxyz23456789]{14}$',
  ).hasMatch(code)) {
    return FirstAccessCredential131.employee;
  }
  if (RegExp(r'^[a-fA-F0-9]{48}$').hasMatch(code)) {
    return FirstAccessCredential131.approval;
  }
  // Referral UUIDs identify a guide, not permission to create an account.
  return FirstAccessCredential131.unavailable;
}

String extractFirstAccessCode131(String raw) {
  final text = raw.trim();
  if (classifyFirstAccess131(text) != FirstAccessCredential131.unavailable) {
    return text.startsWith('SKO-B-') ? text : text.toLowerCase();
  }
  final candidates = RegExp(
    r'(?:^|[^a-zA-Z0-9-])(SKO-B-[ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnopqrstuvwxyz23456789]{14}|[a-fA-F0-9]{48})(?=$|[^a-zA-Z0-9-])',
  ).allMatches(text).map((m) => m.group(1)!).toSet();
  if (candidates.length != 1) return text;
  final result = candidates.single;
  return result.startsWith('SKO-B-') ? result : result.toLowerCase();
}
