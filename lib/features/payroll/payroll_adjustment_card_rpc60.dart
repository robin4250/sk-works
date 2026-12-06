import 'dart:convert';
import 'dart:math';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'payroll_adjustment_entry_access60.dart';

/// Scoped second-password receipt + rendered CAS + idempotent unknown result.
class PayrollAdjustmentCardRpc60 {
  PayrollAdjustmentCardRpc60(this.client, this.entry);
  final SupabaseClient client;
  final PayrollAdjustmentEntryAccess entry;
  final Map<String, Object?> _snapshots = {};
  String? _identity;
  Map<String, dynamic>? _pending;
  String _session() {
    final s = client.auth.currentSession;
    if (s == null || s.isExpired || !entry.isOpen) {
      throw StateError('給与調整を開き直してください');
    }
    final identity = '${s.user.id}/${s.accessToken}/${entry.companyId}';
    if (_identity != null && _identity != identity) {
      _snapshots.clear();
      _pending = null;
    }
    _identity = identity;
    return s.accessToken;
  }

  Map<String, dynamic> _receipt(Object? raw, String token, String op) {
    if (_session() != token ||
        raw is! Map ||
        raw['contract_version'] != 2 ||
        raw['actor_id'] != client.auth.currentUser?.id ||
        raw['company_id'] != entry.companyId ||
        raw['operation'] != op) {
      throw StateError('給与調整の応答を確認できません');
    }
    return Map<String, dynamic>.from(raw);
  }

  Future<Object?> read(
    String op, [
    Map<String, dynamic> args = const {},
  ]) async {
    final token = _session();
    final raw = await client
        .rpc(
          'read_payroll_adjustment_card60',
          params: {
            'p_company_id': entry.companyId,
            'p_operation': op,
            'p_args': args,
            'p_access': entry.access,
          },
        )
        .setHeader('Authorization', 'Bearer $token');
    final reply = _receipt(raw, token, op);
    final data = reply['data'];
    if (op == 'types' || op == 'rows') {
      if (data is! List) throw StateError('給与調整の一覧を確認できません');
      for (final value in data) {
        if (value is! Map ||
            value['id'] is! String ||
            value['_snapshot'] is! Map ||
            (value['_snapshot'] as Map)['company_id'] != entry.companyId ||
            (value['_snapshot'] as Map)['id'] != value['id']) {
          throw StateError('給与調整の編集前情報を確認できません');
        }
        _snapshots['${op == 'types' ? 'type' : 'row'}:${value['id']}'] =
            jsonDecode(jsonEncode(value['_snapshot']));
      }
    }
    return data;
  }

  static String _newId() {
    final r = Random.secure();
    final b = List.generate(16, (_) => r.nextInt(256));
    b[6] = (b[6] & 15) | 64;
    b[8] = (b[8] & 63) | 128;
    final s = b.map((x) => x.toRadixString(16).padLeft(2, '0')).join();
    return '${s.substring(0, 8)}-${s.substring(8, 12)}-${s.substring(12, 16)}-${s.substring(16, 20)}-${s.substring(20)}';
  }

  Future<Object?> mutate(String op, Map<String, dynamic> args) async {
    final token = _session();
    final target = args['p_id'];
    final key = '${op == 'type' ? 'type' : 'row'}:$target';
    final needsSnapshot =
        target != null && ['type', 'update', 'cancel'].contains(op);
    if (needsSnapshot && !_snapshots.containsKey(key)) {
      throw StateError('一覧を再読み込みしてから編集してください');
    }
    final request = <String, dynamic>{
      'p_company_id': entry.companyId,
      'p_operation': op,
      'p_args': args,
      'p_expected_snapshot': needsSnapshot ? _snapshots[key] : null,
    };
    if (_pending != null) {
      final previous = Map<String, dynamic>.from(_pending!)
        ..remove('p_operation_id');
      if (jsonEncode(previous) != jsonEncode(request)) {
        throw StateError('前の保存結果が未確認です。同じ内容で結果を確認してください');
      }
    } else {
      _pending = {
        ...jsonDecode(jsonEncode(request)) as Map<String, dynamic>,
        'p_operation_id': _newId(),
      };
    }
    final params = {..._pending!, 'p_access': entry.access};
    Object? raw;
    try {
      raw = await client
          .rpc('mutate_payroll_adjustment_card60', params: params)
          .setHeader('Authorization', 'Bearer $token');
    } on PostgrestException catch (error) {
      if ([
        '42501',
        '22023',
        '40001',
        '23503',
        '23505',
        '23514',
        'P0001',
      ].contains(error.code)) {
        _pending = null;
      }
      rethrow;
    }
    final reply = _receipt(raw, token, op);
    final id = reply['record_id'];
    final snapshot = reply['snapshot'];
    if (reply['operation_id'] != params['p_operation_id'] ||
        snapshot is! Map ||
        snapshot['company_id'] != entry.companyId ||
        (op != 'label' && (id is! String || snapshot['id'] != id)) ||
        (target != null && id != target)) {
      throw StateError('給与調整の保存結果が未確認です。同じ内容で確認してください');
    }
    if (id != null) {
      _snapshots['${op == 'type' ? 'type' : 'row'}:$id'] = jsonDecode(
        jsonEncode(snapshot),
      );
    }
    _pending = null;
    return id;
  }
}
