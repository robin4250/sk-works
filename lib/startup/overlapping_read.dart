/// Starts an independent read now, but reports its failure only if needed.
/// This stores no result across sign-ins or app launches.
class OverlappingRead<T> {
  OverlappingRead(Future<T> Function() read)
    : _settled = Future<T>.sync(read)
          .then<({T? value, Object? error, StackTrace? trace})>(
            (value) => (value: value, error: null, trace: null),
            onError: (Object error, StackTrace trace) =>
                (value: null, error: error, trace: trace),
          );
  final Future<({T? value, Object? error, StackTrace? trace})> _settled;
  Future<T> get value async {
    final result = await _settled;
    if (result.error != null) {
      Error.throwWithStackTrace(result.error!, result.trace!);
    }
    return result.value as T;
  }
}
