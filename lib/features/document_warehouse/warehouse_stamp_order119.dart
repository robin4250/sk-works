import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

/// Device-local ordering metadata only; never stores seal images or authorizes
/// access. Callers still supply the freshly authorized warehouse asset list.
class WarehouseStampOrder119 {
  WarehouseStampOrder119(String userId)
    : _key = 'warehouse.stampOrder119.$userId';
  final String _key;
  final Map<String, Map<String, dynamic>> _items = {};
  bool _loaded = false;
  Future<void> load() async {
    if (_loaded) return;
    _loaded = true;
    try {
      final value = jsonDecode(
        (await SharedPreferences.getInstance()).getString(_key) ?? '{}',
      );
      if (value is Map) {
        for (final entry in value.entries.take(256)) {
          if (entry.key is String && entry.value is Map) {
            final v = entry.value as Map;
            _items[entry.key as String] = {
              'favorite': v['favorite'] == true,
              'count': v['count'] is int && v['count'] >= 0 ? v['count'] : 0,
              'last': v['last'] is int ? v['last'] : 0,
            };
          }
        }
      }
    } catch (_) {
      /* Ordering remains usable when preferences are unavailable. */
    }
  }

  bool favorite(String id) => _items[id]?['favorite'] == true;
  List<MapEntry<String, String>> sorted(Map<String, String> allowed) {
    final entries = allowed.entries.toList();
    final index = {for (var i = 0; i < entries.length; i++) entries[i].key: i};
    entries.sort((a, b) {
      final f = (favorite(b.key) ? 1 : 0).compareTo(favorite(a.key) ? 1 : 0);
      if (f != 0) return f;
      final count = ((_items[b.key]?['count'] ?? 0) as int).compareTo(
        (_items[a.key]?['count'] ?? 0) as int,
      );
      if (count != 0) return count;
      final recent = ((_items[b.key]?['last'] ?? 0) as int).compareTo(
        (_items[a.key]?['last'] ?? 0) as int,
      );
      return recent != 0 ? recent : index[a.key]!.compareTo(index[b.key]!);
    });
    return entries;
  }

  Future<void> replaced(String oldId, String newId) async {
    await load();
    if (_items.containsKey(oldId)) _items[newId] = Map.of(_items[oldId]!);
    await _save();
  }

  Future<void> toggle(String id) async {
    await load();
    final value = _items.putIfAbsent(id, () => {'count': 0, 'last': 0});
    value['favorite'] = !favorite(id);
    await _save();
  }

  Future<void> used(String id) async {
    await load();
    final value = _items.putIfAbsent(id, () => {'count': 0, 'last': 0});
    value['count'] = ((value['count'] ?? 0) as int) + 1;
    value['last'] = DateTime.now().millisecondsSinceEpoch;
    await _save();
  }

  Future<void> _save() async {
    if (_items.length > 256) {
      final ids = _items.keys.toList()
        ..sort(
          (a, b) => ((_items[a]?['last'] ?? 0) as int).compareTo(
            (_items[b]?['last'] ?? 0) as int,
          ),
        );
      for (final id in ids.take(_items.length - 256)) {
        _items.remove(id);
      }
    }
    try {
      await (await SharedPreferences.getInstance()).setString(
        _key,
        jsonEncode(_items),
      );
    } catch (_) {
      /* Do not block document output for an optional preference. */
    }
  }
}
