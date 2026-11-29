import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../auth/secondary_reset_session_guard.dart';
import 'trade_document_authorization61.dart';
import 'trade_document_form_session.dart';
import 'monthly_trade_document_model99.dart';

abstract class MonthlyTradeDocumentGateway99 extends ChangeNotifier {
  MonthlyTradeWorkspace99? get workspace;
  List<MonthlyTradeSaved99> get saved;
  bool get uncertain;
  bool get canEdit;
  bool get requiresReopen;
  void requireCurrent();
  Future<void> load({bool more = false});
  Future<int> save(MonthlyTradeValues99 values);
  Future<MonthlyTradeCopy99> copy(MonthlyTradeSaved99 row);
  Future<void> verifyCopy(MonthlyTradeCopy99 initial);
}

class MonthlyTradeDocumentRepository99 extends MonthlyTradeDocumentGateway99 {
  MonthlyTradeDocumentRepository99(
    this.client,
    this.companyId,
    this.tradeCompanyId,
  ) : _actor = client.auth.currentUser?.id,
      _identity = SecondaryResetSessionGuard.identityOf(
        client.auth.currentSession,
      ),
      _session = TradeDocumentFormSession(client) {
    monthlyUuid99(companyId);
    monthlyUuid99(tradeCompanyId);
    _session.addListener(_changed);
  }
  final SupabaseClient client;
  final String companyId, tradeCompanyId;
  final String? _actor, _identity;
  final TradeDocumentFormSession _session;
  MonthlyTradeWorkspace99? _workspace;
  List<MonthlyTradeSaved99> _saved = const [];
  bool _closed = false, _revoked = false, _uncertain = false, _saving = false;
  String? _role, _access;
  @override
  MonthlyTradeWorkspace99? get workspace => _workspace;
  @override
  List<MonthlyTradeSaved99> get saved => List.unmodifiable(_saved);
  @override
  bool get uncertain => _uncertain;
  @override
  bool get requiresReopen => _closed || _revoked || !_session.isCurrent;
  @override
  bool get canEdit =>
      !_closed &&
      !_revoked &&
      !_uncertain &&
      !_saving &&
      _session.isCurrent &&
      (_workspace?.canEdit ?? false);
  String get _sid => _identity!.substring(_actor!.length + 1);
  void _retire() {
    _revoked = true;
    _workspace = null;
    _saved = const [];
    if (!_closed) notifyListeners();
  }

  void _changed() {
    if (_closed) return;
    try {
      requireCurrent();
    } catch (_) {
      _retire();
      return;
    }
    notifyListeners();
  }

  @override
  void requireCurrent() {
    if (_closed ||
        _revoked ||
        _actor == null ||
        _identity == null ||
        client.auth.currentUser?.id != _actor ||
        SecondaryResetSessionGuard.identityOf(client.auth.currentSession) !=
            _identity) {
      throw StateError('Document session changed');
    }
    _session.requireScope();
  }

  void _authorize(Object? raw, {bool editing = false}) {
    verifyTradeDocumentAuthorization61(
      client,
      companyId,
      raw,
      editing: editing,
    );
    final m = raw as Map;
    if ((_role != null && _role != m['role']) ||
        (_access != null && _access != m['access'])) {
      _retire();
      throw StateError('Document permission changed');
    }
    _role = m['role'] as String;
    _access = m['access'] as String;
  }

  Future<Map<String, dynamic>> _rpc(
    String name,
    Map<String, dynamic> args, {
    bool editing = false,
  }) async {
    try {
      final raw = await _session.rpc(name, {
        'p_company_id': companyId,
        'p_trade_company_id': tradeCompanyId,
        ...args,
      });
      requireCurrent();
      if (raw is! Map) throw const FormatException('Invalid document reply');
      _authorize(raw['authorization'], editing: editing);
      return Map<String, dynamic>.from(raw);
    } on PostgrestException catch (e) {
      if (e.code == '42501') _retire();
      rethrow;
    } on FormatException {
      _retire();
      rethrow;
    } on StateError {
      _retire();
      rethrow;
    }
  }

  MonthlyTradeWorkspace99 _parse(Object? raw, {bool saving = false}) {
    try {
      return MonthlyTradeWorkspace99.fromJson(
        raw,
        companyId: companyId,
        tradeCompanyId: tradeCompanyId,
        actorId: _actor!,
        sessionId: _sid,
        saving: saving,
      );
    } on FormatException {
      _retire();
      rethrow;
    }
  }

  @override
  Future<void> load({bool more = false}) async {
    if (_saving) throw StateError('Save is in progress');
    final before = _workspace;
    try {
      if (more && (before == null || !before.hasMore)) return;
      final raw = await _rpc('monthly_trade_document_workspace99', {
        'p_before_month': more ? before!.nextBeforeMonth : null,
      });
      final next = _parse(raw);
      if (more) {
        if (next.revision != before!.revision ||
            monthlyCanonical99(next.plan?.values.json) !=
                monthlyCanonical99(before.plan?.values.json)) {
          throw StateError('Plan changed; reload');
        }
        if (next.saved.any(
              (r) => r.month.compareTo(before.nextBeforeMonth!) >= 0,
            ) ||
            next.saved.any((r) => _saved.any((v) => v.id == r.id))) {
          throw const FormatException('Invalid month cursor');
        }
        _saved = [..._saved, ...next.saved];
      } else {
        _saved = next.saved;
        _uncertain = false;
      }
      _workspace = next;
      notifyListeners();
    } on PostgrestException catch (e) {
      if (e.code == '42501') _retire();
      rethrow;
    }
  }

  static String operationId() {
    final r = Random.secure();
    final b = List<int>.generate(16, (_) => r.nextInt(256));
    b[6] = (b[6] & 15) | 64;
    b[8] = (b[8] & 63) | 128;
    final h = b.map((v) => v.toRadixString(16).padLeft(2, '0')).join();
    return '${h.substring(0, 8)}-${h.substring(8, 12)}-${h.substring(12, 16)}-${h.substring(16, 20)}-${h.substring(20)}';
  }

  @override
  Future<int> save(MonthlyTradeValues99 values) async {
    requireCurrent();
    if (!canEdit) throw StateError('Reload document permissions');
    final expected = _workspace!.revision, op = operationId();
    _saving = true;
    _uncertain = true;
    notifyListeners();
    try {
      final raw = await _rpc('monthly_trade_document_save99', {
        'p_expected_revision': expected,
        'p_operation_id': op,
        'p_values': values.json,
      }, editing: true);
      final receipt = _parse(raw, saving: true);
      if (raw['operation_id'] != op ||
          receipt.revision != expected + 1 ||
          monthlyCanonical99(receipt.plan?.values.json) !=
              monthlyCanonical99(values.json)) {
        throw const FormatException('Invalid save receipt');
      }
      // Independently read saved facts; never repeat a possibly committed command.
      final read = _parse(
        await _rpc('monthly_trade_document_workspace99', {
          'p_before_month': null,
        }),
      );
      if (read.revision != receipt.revision ||
          monthlyCanonical99(read.plan?.values.json) !=
              monthlyCanonical99(values.json) ||
          monthlyCanonical99(read.saved.map((r) => r.json).toList()) !=
              monthlyCanonical99(receipt.saved.map((r) => r.json).toList())) {
        throw StateError('Save facts changed; reload');
      }
      _workspace = read;
      _saved = read.saved;
      _uncertain = false;
      return raw['generated_count'] as int;
    } on PostgrestException catch (e) {
      if (e.code == '42501') _retire();
      rethrow;
    } finally {
      _saving = false;
      if (!_closed) notifyListeners();
    }
  }

  @override
  Future<MonthlyTradeCopy99> copy(MonthlyTradeSaved99 row) async {
    requireCurrent();
    if (!_saved.any((v) => v.id == row.id && v.hash == row.hash)) {
      throw StateError('Reload saved originals');
    }
    final raw = await _rpc('monthly_trade_document_copy99', {
      'p_snapshot_id': row.id,
      'p_expected_hash': row.hash,
    });
    return MonthlyTradeCopy99.fromJson(
      raw,
      companyId: companyId,
      tradeCompanyId: tradeCompanyId,
      actorId: _actor!,
      sessionId: _sid,
      expected: row,
    );
  }

  @override
  Future<void> verifyCopy(MonthlyTradeCopy99 initial) async {
    final next = await copy(initial.snapshot);
    if (next.hash != initial.hash ||
        monthlyCanonical99(next.payload) !=
            monthlyCanonical99(initial.payload)) {
      _retire();
      throw StateError('Original changed');
    }
  }

  @override
  void dispose() {
    _closed = true;
    _session.removeListener(_changed);
    _session.dispose();
    super.dispose();
  }
}
