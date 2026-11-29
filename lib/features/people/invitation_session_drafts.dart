/// Short-lived memory only. Never serializes first-login passwords to disk.
/// A different bearer session (including refresh) discards the old drafts.
class InvitationSessionDrafts<T> {
  InvitationSessionDrafts({DateTime Function()? now})
    : _now = now ?? DateTime.now;

  final DateTime Function() _now;
  String? _actor;
  String? _session;
  final _items = <String, (DateTime, T)>{};

  void clear() {
    _items.clear();
    _actor = null;
    _session = null;
  }

  void _scope(String actor, String session) {
    if (actor != _actor || session != _session || session.isEmpty) {
      _items.clear();
      _actor = actor;
      _session = session;
    }
    final cutoff = _now().subtract(const Duration(minutes: 30));
    _items.removeWhere((_, entry) => !entry.$1.isAfter(cutoff));
  }

  T? read(String actor, String session, String worker) {
    _scope(actor, session);
    return actor.isEmpty || session.isEmpty ? null : _items[worker]?.$2;
  }

  void remember(String actor, String session, String worker, T value) {
    _scope(actor, session);
    if (actor.isEmpty || session.isEmpty || worker.isEmpty) return;
    if (_items.length >= 100 && !_items.containsKey(worker)) {
      _items.remove(_items.keys.first);
    }
    _items[worker] = (_now(), value);
  }
}
