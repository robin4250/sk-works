import 'package:shared_preferences/shared_preferences.dart';

/// Display-only preference. It never grants membership or changes invitation roles.
enum InvitationInstallationDestination {
  apple,
  android,
  web;

  static InvitationInstallationDestination? parse(String? value) =>
      switch (value) {
        'apple' => apple,
        'android' => android,
        'web' => web,
        _ => null,
      };

  Uri get url => Uri.parse(switch (this) {
    apple => 'https://testflight.apple.com/join/1rNHSpdC',
    android => 'https://play.google.com/apps/internaltest/4700107848298222406',
    web => 'https://app.skojapan.com/',
  });

  String get label => switch (this) {
    apple => 'TestFlightでSKOを入れる',
    android => 'Google Play内部テストでSKOを入れる',
    web => 'Web版SKOを開く',
  };

  /// Remember separately for each invitation, including refreshes after sign-in.
  /// No choice is inferred from another recipient's previous invitation.
  static Future<InvitationInstallationDestination?> load(Uri uri) async {
    final fragment = Uri.tryParse(uri.fragment);
    final invite = fragment?.queryParameters['guide_invite'];
    if (invite == null ||
        !RegExp(
          r'^[a-f0-9]{8}-[a-f0-9]{4}-4[a-f0-9]{3}-[89ab][a-f0-9]{3}-[a-f0-9]{12}$',
        ).hasMatch(invite)) {
      return null;
    }
    final values = uri.queryParametersAll['device'];
    final explicit = values != null;
    final selected = values?.length == 1 ? parse(values!.single) : null;
    try {
      final prefs = await SharedPreferences.getInstance();
      final key = 'sko_invitation_install_device_v1_$invite';
      if (explicit) {
        if (selected == null) {
          await prefs.remove(key);
        } else {
          await prefs.setString(key, selected.name);
        }
        return selected;
      }
      return parse(prefs.getString(key));
    } catch (_) {
      return selected;
    }
  }
}
