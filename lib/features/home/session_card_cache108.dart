/// Display-only snapshots. The weak session key prevents reuse after sign-in;
/// a different company never sees another company's previous display.
class SessionCardCache108<T> {
  final _sessions = Expando<Map<String, ({T value, DateTime readAt})>>();

  ({T value, DateTime readAt})? peek(Object session, String company) =>
      _sessions[session]?[company];

  bool fresh(Object session, String company, DateTime now) {
    final entry = peek(session, company);
    if (entry == null) return false;
    final age = now.difference(entry.readAt);
    return !age.isNegative && age < const Duration(minutes: 5);
  }

  void save(Object session, String company, T value, DateTime now) {
    (_sessions[session] ??= {})[company] = (value: value, readAt: now);
  }

  void invalidate(Object session, String company) =>
      _sessions[session]?.remove(company);
}
