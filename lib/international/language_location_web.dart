import 'dart:js_interop';

import 'language_uri.dart';

@JS('window.location.href')
external JSString get _href;
@JS('document.documentElement.lang')
external set _documentLanguage(JSString value);
@JS('window.history.state')
external JSAny? get _state;
@JS('window.history.replaceState')
external void _replaceState(JSAny? state, JSString title, JSString url);

void writeLanguageLocation(String code) {
  try {
    _documentLanguage = code.toJS;
    final uri = Uri.parse(_href.toDart);
    _replaceState(_state, ''.toJS, withLanguageQuery(uri, code).toString().toJS);
  } catch (_) {
    // Language switching remains available if history changes are restricted.
  }
}
