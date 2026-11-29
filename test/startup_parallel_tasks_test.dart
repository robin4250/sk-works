import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:sk_works/startup/app_startup.dart';

void main() {
  test('independent startup tasks start together; language waits for link', () async {
    final started = <String>[];
    final orientation = Completer<void>(), theme = Completer<void>(), backend = Completer<void>();
    final link = Completer<Uri>();
    var completed = false;
    final pending = prepareAppStartup(
      initializeOrientation: () { started.add('orientation'); return orientation.future; },
      loadTheme: () { started.add('theme'); return theme.future; },
      initializeBackend: () { started.add('backend'); return backend.future; },
      resolveLaunchUri: () { started.add('link'); return link.future; },
      loadLanguage: (uri) async { expect(uri.queryParameters['lang'], 'en'); started.add('language'); },
    ).then((v) { completed = true; return v; });
    expect(started.toSet(), {'orientation', 'theme', 'backend', 'link'});
    theme.complete(); backend.complete();
    final uri = Uri.parse('https://synthetic.invalid/?lang=en#/?guide_invite=invalid');
    link.complete(uri);
    await Future<void>.delayed(Duration.zero);
    expect(started.last, 'language');
    expect(completed, false, reason: 'orientation policy must be ready before showing the app');
    orientation.complete();
    expect(await pending, uri);
  });

  test('optional failures preserve link and allow existing fail-closed UI', () async {
    final uri = Uri.parse('https://synthetic.invalid/#/?guide_invite=invalid');
    Future<void> fail() async => throw StateError('synthetic unavailable');
    expect(await prepareAppStartup(
      initializeOrientation: () async {}, loadTheme: fail,
      initializeBackend: fail, resolveLaunchUri: () async => uri,
      loadLanguage: (_) => fail(),
    ), uri);
  });

  test('orientation failure is not swallowed', () async {
    await expectLater(prepareAppStartup(
      initializeOrientation: () async => throw StateError('orientation'),
      loadTheme: () async {}, initializeBackend: () async {},
      resolveLaunchUri: () async => Uri.base, loadLanguage: (_) async {},
    ), throwsStateError);
  });
}
