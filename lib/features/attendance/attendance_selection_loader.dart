import 'package:supabase_flutter/supabase_flutter.dart';

// Read the selection workspace in order. Some legacy read RPCs also ensure the
// current worker exists and take the account barrier exclusively. Running them
// together can reject another request at the Data API pre-request hook.
Future<List<Object?>> loadAttendanceSelectionValues({
  required List<Future<Object?> Function()> reads,
  required bool Function() isCurrent,
  Future<void> Function(Duration)? pause,
}) async {
  final values = <Object?>[];
  void checkActor() {
    if (!isCurrent()) {
      throw StateError('ログイン情報が変更されました。再読み込みしてください。');
    }
  }

  for (final read in reads) {
    for (var attempt = 0; ; attempt++) {
      checkActor();
      try {
        final value = await read();
        checkActor();
        values.add(value);
        break;
      } on PostgrestException catch (error) {
        checkActor();
        // Only this pre-request conflict is transient. Actual access denial,
        // network failures and mutations must never be replayed here.
        if (error.code != '42501' ||
            error.message != 'account_access_transition' ||
            attempt >= 2) {
          rethrow;
        }
        final delay = Duration(milliseconds: 180 * (attempt + 1));
        if (pause != null) {
          await pause(delay);
        } else {
          await Future<void>.delayed(delay);
        }
      }
    }
  }
  return values;
}
