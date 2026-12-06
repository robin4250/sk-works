import 'package:supabase_flutter/supabase_flutter.dart';
import '../../data/supabase_backend.dart';
import 'line_auto_reply_rule.dart';

abstract class LineAutoReplyRulesStore {
  Future<LineAutoReplyWorkspace> load();
  Future<LineAutoReplyWorkspace> save(LineAutoReplyRule rule);
}

class LineAutoReplyRulesRepository implements LineAutoReplyRulesStore {
  LineAutoReplyRulesRepository(this.client)
    : _session = client.auth.currentSession;
  final SupabaseClient client;
  final Session? _session;

  static LineAutoReplyRulesRepository? maybeCreate() =>
      SupabaseBackend.isInitialized &&
          SupabaseBackend.client.auth.currentSession != null
      ? LineAutoReplyRulesRepository(SupabaseBackend.client)
      : null;

  void _check() {
    if (_session == null ||
        !identical(_session, client.auth.currentSession) ||
        _session.isExpired) {
      throw StateError('ログイン状態が変わりました。ページを開き直してください。');
    }
  }

  Future<LineAutoReplyWorkspace> _call(
    String name,
    Map<String, dynamic> params,
  ) async {
    _check();
    final raw = await client.rpc(name, params: params);
    _check();
    if (raw is! Map) throw const FormatException('設定を取得できません。');
    return LineAutoReplyWorkspace.fromJson(Map<String, dynamic>.from(raw));
  }

  @override
  Future<LineAutoReplyWorkspace> load() =>
      _call('line_auto_reply_rules_workspace141', {});

  @override
  Future<LineAutoReplyWorkspace> save(LineAutoReplyRule rule) {
    final error = rule.validate();
    if (error != null) throw ArgumentError(error);
    return _call('save_line_auto_reply_rule_draft141', {
      'p_id': rule.id,
      'p_expected_revision': rule.revision,
      'p_config': rule.toConfig(),
    });
  }
}
