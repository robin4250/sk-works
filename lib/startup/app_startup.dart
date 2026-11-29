/// Start independent device/storage work together. Language selection still
/// waits for the launch link, and no authenticated UI opens before completion.
Future<Uri> prepareAppStartup({
  required Future<void> Function() initializeOrientation,
  required Future<void> Function() loadTheme,
  required Future<Uri> Function() resolveLaunchUri,
  required Future<void> Function(Uri) loadLanguage,
  required Future<void> Function() initializeBackend,
}) async {
  Future<void> optional(Future<void> Function() operation) async {
    try {
      await operation();
    } catch (_) {
      // The existing UI keeps defaults or fails closed for an absent backend.
    }
  }

  late Uri launchUri;
  await Future.wait<void>([
    initializeOrientation(),
    optional(loadTheme),
    () async {
      launchUri = await resolveLaunchUri();
      await optional(() => loadLanguage(launchUri));
    }(),
    optional(initializeBackend),
  ]);
  return launchUri;
}
