import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import '../data/supabase_backend.dart';

class CompanyLogoEntry113 {
  const CompanyLogoEntry113(this.companyId, this.name, this.enabled, this.bytes, this.revision);
  final String companyId, name;
  final bool enabled;
  final Uint8List? bytes;
  final int revision;
  factory CompanyLogoEntry113.fromJson(Map<String, dynamic> row) => CompanyLogoEntry113(
    row['company_id'] as String, row['company_name'] as String,
    row['enabled'] == true,
    row['image_base64'] == null ? null : base64Decode(row['image_base64'] as String),
    (row['revision'] as num).toInt());
}

/// Shared, session-scoped small corporate images; never blocks app startup.
class CompanyLogo113 {
  static final changes = ValueNotifier<int>(0);
  static List<CompanyLogoEntry113> _entries = const [];
  static String? _actor;
  static Future<void>? _pending;
  static bool _loaded = false;
  static int _epoch = 0;
  static DateTime? _loadedAt;
  static StreamSubscription<dynamic>? _auth;
  static String? get _current => SupabaseBackend.isInitialized
      ? SupabaseBackend.client.auth.currentUser?.id : null;
  static List<CompanyLogoEntry113> get entries => _actor == _current ? _entries : const [];
  static Iterable<CompanyLogoEntry113> matching(String value) => entries.where(
    (e) => e.enabled && e.bytes != null && e.name.isNotEmpty && value.contains(e.name));
  static bool applies(String value) => matching(value).isNotEmpty;
  static RegExp pattern(String value) => RegExp(matching(value).map((e) => RegExp.escape(e.name)).join('|'));
  static CompanyLogoEntry113 entry(String name) => matching(name).firstWhere((e) => e.name == name);
  static void bind() {
    _auth ??= SupabaseBackend.client.auth.onAuthStateChange.listen((_) {
      if (_actor != _current || _current == null) {
        _epoch++;
        _actor = _current; _entries = const []; _loaded = false; _pending = null;
        changes.value++;
        unawaited(Future<void>.delayed(Duration.zero, ensureLoaded));
      }
    });
    unawaited(ensureLoaded());
  }
  static Future<void> ensureLoaded({bool refresh = false}) async {
    final actor = _current;
    if (actor == null) return;
    if (_actor != actor) { _actor = actor; _entries = const []; _loaded = false; _pending = null; }
    if (!refresh && _loaded && _loadedAt != null && DateTime.now().difference(_loadedAt!) < const Duration(minutes: 5)) return;
    if (_pending != null) return _pending;
    final job = _load(actor, _epoch);
    _pending = job;
    try { await job; } finally { if (identical(_pending, job)) _pending = null; }
  }
  static Future<void> _load(String actor, int epoch) async {
    try {
      final rows = await SupabaseBackend.client.rpc('company_logos113');
      final parsed = (rows as List).map((r) => CompanyLogoEntry113.fromJson(Map<String,dynamic>.from(r as Map))).toList();
      if (_current != actor || _actor != actor || epoch != _epoch) return;
      // Identical company names are ambiguous: do not attach another company's logo.
      final names = <String,int>{};
      for (final e in parsed) { names[e.name] = (names[e.name] ?? 0) + 1; }
      _entries = parsed.where((e) => names[e.name] == 1).toList(growable:false);
      _loaded = true; _loadedAt = DateTime.now(); changes.value++;
    } catch (_) { /* Branding is optional. A later explicit read retries safely. */ }
  }
}
