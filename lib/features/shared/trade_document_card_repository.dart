import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../auth/secondary_reset_session_guard.dart';
import 'trade_document_form_session.dart';
import 'standalone_trade_document_operation_gate.dart';
import 'trade_document_attachment.dart';

/// Exact company/card/session boundary. Saved documents never use live defaults.
class TradeDocumentCardRepository extends ChangeNotifier {
  TradeDocumentCardRepository(this.client, this.companyId)
    : _session = TradeDocumentFormSession(client),
      _actor = client.auth.currentUser?.id,
      _identity = SecondaryResetSessionGuard.identityOf(
        client.auth.currentSession,
      ) {
    _session.addListener(_changed);
    _poll = Timer.periodic(const Duration(seconds: 5), (_) => _refreshScope());
  }
  final SupabaseClient client;
  final String companyId;
  final TradeDocumentFormSession _session;
  final String? _actor, _identity;
  Timer? _poll;
  bool _closed = false, _invalid = false, _polling = false;
  String? _mode, _role;
  bool get canEdit => !_invalid && _mode == 'edit';
  List<Map<String, dynamic>> saved = const [],
      sources = const [],
      parties = const [];
  bool canGenerate = false;
  void _changed() {
    if (!_closed) notifyListeners();
  }

  void requireCurrent() {
    if (_closed ||
        _invalid ||
        _actor == null ||
        _identity == null ||
        client.auth.currentUser?.id != _actor ||
        SecondaryResetSessionGuard.identityOf(client.auth.currentSession) !=
            _identity) {
      throw StateError('書類の権限を確認するため開き直してください。');
    }
    _session.requireScope();
  }

  void _retire() {
    _invalid = true;
    saved = sources = parties = const [];
    canGenerate = false;
    if (!_closed) notifyListeners();
  }

  Map<String, dynamic> _scope(Object? raw) {
    const keys = {
      'contract_version',
      'actor_id',
      'session_id',
      'company_id',
      'card',
      'role',
      'access',
      'can_edit',
      'can_administer',
    };
    if (raw is! Map ||
        raw.keys.where((k) => keys.contains(k)).length != keys.length ||
        raw['contract_version'] != 2 ||
        raw['actor_id'] != _actor ||
        raw['session_id'] != _identity?.substring((_actor?.length ?? 0) + 1) ||
        raw['company_id'] != companyId ||
        raw['card'] != 'trade_documents' ||
        !const {'owner', 'admin', 'manager', 'viewer'}.contains(raw['role']) ||
        !const {'read', 'edit'}.contains(raw['access']) ||
        raw['can_edit'] != (raw['access'] == 'edit') ||
        raw['can_administer'] !=
            const {'owner', 'admin'}.contains(raw['role'])) {
      throw StateError('会社と書類の権限を確認できません。');
    }
    if ((_mode != null && raw['access'] != _mode) ||
        (_role != null && raw['role'] != _role)) {
      throw StateError('書類の権限が変更されました。開き直してください。');
    }
    _mode = raw['access'] as String;
    _role = raw['role'] as String;
    return Map<String, dynamic>.from(raw);
  }

  Future<Map<String, dynamic>> _rpc(
    String name, [
    Map<String, dynamic> params = const {},
  ]) async {
    try {
      final raw = await _session.rpc(name, {
        'p_company_id': companyId,
        ...params,
      });
      requireCurrent();
      return _scope(raw);
    } catch (_) {
      _retire();
      rethrow;
    }
  }

  Future<void> refresh() async {
    await _rpc('trade_document_access61');
  }

  Future<void> _refreshScope() async {
    if (_polling || _closed || _invalid) return;
    _polling = true;
    try {
      await refresh();
    } catch (_) {
      _retire();
    } finally {
      _polling = false;
    }
  }

  List<Map<String, dynamic>> _rows(Object? raw) {
    if (raw is! List || raw.any((r) => r is! Map)) {
      throw StateError('書類一覧を確認できません。');
    }
    return raw
        .map(
          (r) => Map<String, dynamic>.unmodifiable(
            Map<String, dynamic>.from(r as Map),
          ),
        )
        .toList(growable: false);
  }

  Future<void> load() async {
    try {
      final ws = await _rpc('trade_document_saved_rows61');
      saved = _rows(ws['rows']);
      if (canEdit) {
        sources = _rows((await _rpc('trade_document_source_rows61'))['rows']);
        parties = const [];
        // A disabled master feature affects generation, not saved originals.
        try {
          final access = await _session.rpc(
            'trade_document_generate_access61',
            {'p_company_id': companyId},
          );
          requireCurrent();
          canGenerate =
              access is Map &&
              access.length == 8 &&
              access['contract_version'] == 1 &&
              access['context_contract_version'] == 1 &&
              access['role'] == _role &&
              access['actor_id'] == _actor &&
              access['company_id'] == companyId &&
              access['session_id'] ==
                  _identity?.substring(_actor!.length + 1) &&
              access['can_generate'] == true &&
              access['master_enabled'] == true;
        } on PostgrestException catch (e) {
          if (e.code != '42501') rethrow;
          canGenerate = false;
        }
        if (canGenerate) {
          final rawParties = await _session.rpc(
            'trade_company_document_parties61',
            {'p_company_id': companyId},
          );
          requireCurrent();
          parties = _rows(rawParties);
        }
        await refresh();
      }
      requireCurrent();
      notifyListeners();
    } catch (_) {
      _retire();
      rethrow;
    }
  }

  Future<Map<String, dynamic>> copy(Map<String, dynamic> row) async {
    final value = await _rpc('trade_document_saved_copy61', {
      'p_kind': row['subject_kind'],
      'p_subject': row['subject_id'],
      'p_version': row['version'],
      'p_source_revision': row['source_revision'],
    });
    if (value['subject_kind'] != row['subject_kind'] ||
        value['subject_id'] != row['subject_id'] ||
        value['version'] != row['version'] ||
        value['source_revision'] != row['source_revision'] ||
        value['archived'] is! bool ||
        value['payload'] is! Map) {
      _retire();
      throw StateError('保存された書類の版を確認できません。');
    }
    TradeDocumentAttachment.fromJson({
      'version': value['version'],
      'payload': value['payload'],
    });
    return value;
  }

  Future<void> verifyCopy(
    Map<String, dynamic> row,
    Map<String, dynamic> initial,
  ) async {
    final value = await copy(row);
    if (value['archived'] != initial['archived'] ||
        jsonEncode(value['payload']) != jsonEncode(initial['payload'])) {
      _retire();
      throw StateError('原本の版が変更されています。開き直してください。');
    }
  }

  @override
  void dispose() {
    _closed = true;
    _poll?.cancel();
    _session.removeListener(_changed);
    _session.dispose();
    super.dispose();
  }
}

class TradeDocumentCardGenerationLease extends ChangeNotifier
    implements CardScopedStandaloneTradeDocumentOperationGate {
  TradeDocumentCardGenerationLease(
    this.repository,
    this.tradeCompanyId,
    this.acceptance, {
    this.documentOnly = false,
  }) {
    repository.addListener(_changed);
  }
  final TradeDocumentCardRepository repository;
  final bool documentOnly;
  @override
  String get companyId => repository.companyId;
  @override
  final String tradeCompanyId;
  @override
  final bool acceptance;
  bool _closed = false;
  void _changed() {
    if (!_closed) notifyListeners();
  }

  @override
  void requireCurrent() {
    repository.requireCurrent();
    if (_closed ||
        (documentOnly && tradeCompanyId.isNotEmpty) ||
        !repository.canEdit ||
        !repository.canGenerate ||
        (!documentOnly &&
            !repository.parties.any(
              (p) =>
                  p['id'] == tradeCompanyId &&
                  (acceptance
                          ? const {'customer', 'both'}
                          : const {'subcontractor', 'both'})
                      .contains(p['trade_role']),
            ))) {
      throw StateError('生成権限を確認できません。');
    }
  }

  @override
  Future<void> refresh() async {
    await repository.load();
    requireCurrent();
  }

  @override
  void dispose() {
    _closed = true;
    repository.removeListener(_changed);
    super.dispose();
  }
}
