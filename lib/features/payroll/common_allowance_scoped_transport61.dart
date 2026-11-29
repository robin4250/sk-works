import 'package:supabase_flutter/supabase_flutter.dart';

/// Chosen before an operation. A rejected or uncertain write never uses an old RPC.
class CommonAllowanceScopedTransport61 {
  CommonAllowanceScopedTransport61(this.client, {required this.companyId});
  final SupabaseClient client;
  final String companyId;
  static const Map<String, dynamic> _writes = {
    "save_company_rate_defaults": {
      "operation": "rates",
      "keys": {"p_expected": "p_expected", "p_values": "p_values"},
    },
    "adopt_company_allowance_identity": {
      "operation": "adopt",
      "keys": {
        "p_observed_slots": "observed_slots",
        "p_confirmed": "confirmed",
      },
    },
    "save_company_allowance_identity_slot": {
      "operation": "slot",
      "keys": {
        "p_slot": "p_slot",
        "p_expected_version": "p_expected_version",
        "p_name": "p_name",
        "p_unit": "p_unit",
        "p_amount_yen": "p_amount_yen",
        "p_confirmed": "p_confirmed",
      },
    },
    "save_company_common_allowances": {
      "operation": "items",
      "keys": {
        "p_payroll_type": "typ",
        "p_expected_version": "expected",
        "p_expected_source": "expected_source",
        "p_request_id": "rid",
        "p_items": "input_items",
        "p_legacy_slots": "legacy_input",
        "p_confirm_adoption": "confirm_adoption",
      },
    },
    "save_company_common_tax_settings": {
      "operation": "tax",
      "keys": {
        "p_expected_version": "expected",
        "p_expected_source": "expected_source",
        "p_tax_rate": "tax",
        "p_welfare_rate": "welfare",
        "p_request_id": "rid",
      },
    },
    "publish_company_common_payroll": {
      "operation": "publish",
      "keys": {
        "p_payroll_type": "typ",
        "p_starts_on": "p_start",
        "p_common_version": "p_common_version",
        "p_common_source": "p_common_source",
        "p_timeline_version": "p_timeline_version",
        "p_request_id": "rid",
      },
    },
    "preview_company_common_payroll_v2": {
      "operation": "preview_v2",
      "keys": {
        "p_payroll_type": "typ",
        "p_starts_on": "p_start",
        "p_common_version": "p_common_version",
        "p_common_source": "p_common_source",
        "p_timeline_version": "p_timeline_version",
        "p_legacy_quantities": "p_quantities",
        "p_individual_reconciliation": "p_reconciliation",
      },
    },
    "publish_company_common_payroll_v2": {
      "operation": "publish_v2",
      "keys": {
        "p_payroll_type": "typ",
        "p_starts_on": "p_start",
        "p_common_version": "p_common_version",
        "p_common_source": "p_common_source",
        "p_timeline_version": "p_timeline_version",
        "p_legacy_quantities": "p_quantities",
        "p_individual_reconciliation": "p_reconciliation",
        "p_request_id": "rid",
        "p_preview_token": "p_preview_token",
        "p_approve_activation": "p_approve_activation",
        "p_activation_scope": "p_activation_scope",
      },
    },
    "read_company_common_allowance_request": {
      "operation": "item_receipt",
      "keys": {"p_request_id": "rid"},
    },
    "read_company_common_payroll_publish_receipt_v2": {
      "operation": "publish_receipt_v2",
      "keys": {
        "p_request_id": "rid",
        "p_expected_command": "p_expected_command",
      },
    },
  };
  static const _parts = {
    'read_company_common_allowances_admin': 'common',
    'read_company_allowance_identity_admin': 'identity',
    'read_company_rate_defaults': 'rates',
  };
  static const _reads = {
    'read_company_common_allowances_history',
    'read_company_common_payroll_publications',
    'company_common_payroll_publication_v2_contract_version',
  };

  Future<dynamic> call(String name, Map<String, dynamic> params) async {
    final session = client.auth.currentSession;
    if (session == null ||
        session.isExpired ||
        params.containsKey('p_company_id') &&
            params['p_company_id'] != companyId) {
      throw StateError('会社・権限を確認できません。');
    }
    final token = session.accessToken;
    void current() {
      if (client.auth.currentSession?.accessToken != token) {
        throw StateError('ログイン情報が変更されました');
      }
    }

    // This transport is for delegated management only. Owners keep their released APIs.
    final members = await client
        .from('company_members')
        .select('role')
        .eq('company_id', companyId)
        .eq('user_id', session.user.id)
        .isFilter('employment_ended_at', null)
        .setHeader('Authorization', 'Bearer $token');
    current();
    if (members.length != 1 ||
        !['manager', 'viewer'].contains(members.single['role'])) {
      throw StateError('会社・権限を確認できません。');
    }
    String rpc;
    Map<String, dynamic> args;
    final part = _parts[name];
    if (part != null) {
      rpc = 'common_allowance_scoped_read61';
      args = {'p_company_id': companyId};
    } else if (name == 'read_company_allowance_identity_history') {
      rpc = 'common_allowance_scoped_history61';
      args = {...params, 'p_company_id': companyId};
    } else if (_writes.containsKey(name)) {
      final spec = _writes[name] as Map;
      final keys = Map<String, String>.from(spec['keys'] as Map);
      if (params.keys.toSet().difference({
            'p_company_id',
            ...keys.keys,
          }).isNotEmpty ||
          keys.keys.any((key) => !params.containsKey(key))) {
        throw StateError('保存対象を確認できません。');
      }
      rpc = 'common_allowance_scoped_write61';
      args = {
        'p_company_id': companyId,
        'p_operation': spec['operation'],
        'p_payload': {for (final e in keys.entries) e.value: params[e.key]},
      };
    } else if (_reads.contains(name)) {
      rpc = name;
      args = Map<String, dynamic>.from(params);
    } else {
      throw StateError('この操作の権限を確認できません。');
    }
    final raw = await client
        .rpc(rpc, params: args)
        .setHeader('Authorization', 'Bearer $token');
    current();
    if (part == null) return raw;
    if (raw is! Map ||
        raw['contract_version'] != 1 ||
        raw['company_id'] != companyId ||
        raw['can_view_management'] is! bool ||
        raw[part] is! Map ||
        (part != 'common' && raw['can_view_management'] != true)) {
      throw StateError('会社・権限を確認できません。');
    }
    return raw[part];
  }
}
