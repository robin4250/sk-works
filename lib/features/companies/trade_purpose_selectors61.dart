import 'package:supabase_flutter/supabase_flutter.dart';

/// Minimal projections for site/map/invoice duties, separate from directory editing.
class TradePurposeSelectors61 {
  TradePurposeSelectors61(this.client);
  final SupabaseClient client;
  static const _columns = {
    'trade_company_site_options61': {'id', 'name', 'trade_role', 'customer_id'},
    'trade_company_map_contacts61': {
      'id',
      'name',
      'trade_role',
      'customer_id',
      'partner_company_id',
      'address',
    },
    'trade_company_invoice_contacts61': {
      'id',
      'customer_id',
      'name',
      'postal_code',
      'address',
      'phone',
    },
  };
  static bool _uuid(Object? value) =>
      value is String &&
      RegExp(
        r'^[a-fA-F0-9]{8}-[a-fA-F0-9]{4}-[a-fA-F0-9]{4}-[a-fA-F0-9]{4}-[a-fA-F0-9]{12}$',
      ).hasMatch(value);

  Future<List<Map<String, dynamic>>> read(
    String rpc, {
    String? companyId,
    Map<String, dynamic> params = const {},
  }) async {
    final session = client.auth.currentSession;
    if (session == null || session.isExpired || !_columns.containsKey(rpc)) {
      throw StateError('会社・権限を確認できません。');
    }
    final token = session.accessToken;
    void current() {
      if (client.auth.currentSession?.accessToken != token) {
        throw StateError('ログイン情報が変更されました');
      }
    }

    var cid = companyId;
    if (cid == null) {
      final rows = await client
          .from('company_members')
          .select('company_id')
          .eq('user_id', session.user.id)
          .isFilter('employment_ended_at', null)
          .limit(2)
          .setHeader('Authorization', 'Bearer $token');
      current();
      if (rows.length != 1 || !_uuid(rows.single['company_id'])) {
        throw StateError('会社を1つ選択してください。');
      }
      cid = rows.single['company_id'] as String;
    }
    if (!_uuid(cid) || params.containsKey('p_company_id')) {
      throw StateError('会社・権限を確認できません。');
    }
    final raw = await client
        .rpc(rpc, params: {...params, 'p_company_id': cid})
        .setHeader('Authorization', 'Bearer $token');
    current();
    if (raw is! List) {
      throw const FormatException('Trade selector response is invalid.');
    }
    final seen = <String>{};
    final result = <Map<String, dynamic>>[];
    for (final row in raw) {
      if (row is! Map ||
          !_uuid(row['id']) ||
          row['name'] is! String ||
          row.keys.toSet().difference(_columns[rpc]!).isNotEmpty ||
          row.length != _columns[rpc]!.length ||
          !seen.add(row['id'] as String)) {
        throw const FormatException('Trade selector scope is invalid.');
      }
      result.add(Map<String, dynamic>.from(row));
    }
    return result;
  }

  Future<List<Map<String, dynamic>>> invoiceContacts(
    String companyId,
    Set<String> customerIds,
  ) async {
    if (customerIds.any((id) => !_uuid(id))) {
      throw const FormatException('Invoice customer selection is invalid.');
    }
    final ids = customerIds.toList(), result = <Map<String, dynamic>>[];
    for (var start = 0; start < ids.length; start += 500) {
      result.addAll(
        await read(
          'trade_company_invoice_contacts61',
          companyId: companyId,
          params: {
            'p_customer_ids': ids.sublist(
              start,
              start + 500 > ids.length ? ids.length : start + 500,
            ),
          },
        ),
      );
    }
    return result;
  }
}
