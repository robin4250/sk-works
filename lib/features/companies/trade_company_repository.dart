import 'package:supabase_flutter/supabase_flutter.dart';

import '../../data/supabase_backend.dart';
import '../../international/language_controller.dart';

enum TradeCompanyPageMode { customer, subcontractor }

class TradeCompanyRecord {
  const TradeCompanyRecord({
    required this.id,
    required this.name,
    required this.tradeRole,
    required this.linkStatus,
    this.linkedCompanyId = '',
    required this.postalCode,
    required this.address,
    required this.phone,
    required this.email,
    required this.corporateNumber,
    required this.notes,
    this.representativeName = '',
    this.representativePhone = '',
    required this.contractMethod,
    required this.dailyRateYen,
    required this.monthlyRateYen,
    required this.squareMeterUnitPriceYen,
    required this.squareMeterQuantity,
    required this.contractAmountYen,
  });

  final String id;
  final String name;
  final String tradeRole;
  final String linkStatus;
  final String linkedCompanyId;
  final String postalCode;
  final String address;
  final String phone;
  final String email;
  final String corporateNumber;
  final String notes;
  final String representativeName;
  final String representativePhone;
  final String contractMethod;
  final int dailyRateYen;
  final int monthlyRateYen;
  final int squareMeterUnitPriceYen;
  final double squareMeterQuantity;
  final int contractAmountYen;

  bool get isCustomer => tradeRole == 'customer' || tradeRole == 'both';
  bool get isSubcontractor =>
      tradeRole == 'subcontractor' || tradeRole == 'both';

  factory TradeCompanyRecord.fromJson(Map<String, dynamic> row) {
    return TradeCompanyRecord(
      id: row['id']?.toString() ?? '',
      name: row['name']?.toString() ?? '',
      tradeRole: row['trade_role']?.toString() ?? 'customer',
      linkStatus: row['link_status']?.toString() ?? 'local',
      linkedCompanyId: row['linked_company_id']?.toString() ?? '',
      postalCode: row['postal_code']?.toString() ?? '',
      address: row['address']?.toString() ?? '',
      phone: row['phone']?.toString() ?? '',
      email: row['email']?.toString() ?? '',
      corporateNumber: row['corporate_number']?.toString() ?? '',
      notes: row['notes']?.toString() ?? '',
      representativeName: row['representative_name']?.toString() ?? '',
      representativePhone: row['representative_phone']?.toString() ?? '',
      contractMethod: row['contract_method']?.toString() ?? 'none',
      dailyRateYen: (row['daily_rate_yen'] as num?)?.toInt() ?? 0,
      monthlyRateYen: (row['monthly_rate_yen'] as num?)?.toInt() ?? 0,
      squareMeterUnitPriceYen:
          (row['square_meter_unit_price_yen'] as num?)?.toInt() ?? 0,
      squareMeterQuantity:
          (row['square_meter_quantity'] as num?)?.toDouble() ?? 0,
      contractAmountYen: (row['contract_amount_yen'] as num?)?.toInt() ?? 0,
    );
  }
}

class TradeCompanyLinkCandidate {
  const TradeCompanyLinkCandidate({
    required this.companyId,
    required this.companyName,
    required this.phone,
    required this.address,
    required this.corporateNumber,
    required this.matchScore,
  });

  final String companyId;
  final String companyName;
  final String phone;
  final String address;
  final String corporateNumber;
  final int matchScore;

  factory TradeCompanyLinkCandidate.fromJson(Map<String, dynamic> row) {
    return TradeCompanyLinkCandidate(
      companyId: row['company_id']?.toString() ?? '',
      companyName: row['company_name']?.toString() ?? '',
      phone: row['phone']?.toString() ?? '',
      address: row['address']?.toString() ?? '',
      corporateNumber: row['corporate_number']?.toString() ?? '',
      matchScore:
          (row['match_score'] as num?)?.toInt() ??
          int.tryParse(row['match_score']?.toString() ?? '') ??
          0,
    );
  }
}

class TradeCompanyRepository {
  TradeCompanyRepository._(this._client, this.companyId);
  TradeCompanyRepository.forTesting(this._client, {this.companyId});

  final SupabaseClient _client;
  final String? companyId;
  final Map<String, String> _versions = {};
  String? _workspaceSession;
  bool _cardCanEdit = false;
  bool _cardCanAdminister = false;
  bool get cardCanEdit => _cardCanEdit;
  bool get cardCanAdminister => _cardCanAdminister;

  StateError _cardError(String ja, String en) =>
      StateError(SkoLanguageController.isEnglish ? en : ja);

  Future<dynamic> _cardRpc(String name, Map<String, dynamic> params) async {
    try {
      return await _client
          .rpc(name, params: params)
          .setHeader(
            'Authorization',
            'Bearer ${_client.auth.currentSession!.accessToken}',
          );
    } on PostgrestException catch (error) {
      if (error.code == '42501') {
        throw _cardError(
          'このカードを操作する権限を確認できません。一覧を開き直してください。',
          'Your card access could not be verified. Reopen the directory.',
        );
      }
      if (error.code == '40001' || error.code == 'PT409') {
        throw _cardError(
          '他の操作で会社情報が変更されました。一覧を再読み込みしてください。',
          'The company was changed by another operation. Reload the directory.',
        );
      }
      if (error.code == 'P0001' && params['p_operation'] == 'delete') {
        throw _cardError(
          'この会社は連携中または使用中のため削除できません。',
          'This company cannot be deleted while it is linked or in use.',
        );
      }
      if (['22023', '22P02', 'P0001', '23514'].contains(error.code)) {
        throw _cardError(
          '入力内容を確認してください。保存は完了していません。',
          'Check the entered values. The change has not been saved.',
        );
      }
      throw _cardError(
        '結果を確認できません。一覧を再読み込みして確認してください。',
        'The result could not be confirmed. Reload the directory to check it.',
      );
    } catch (_) {
      throw _cardError(
        '結果を確認できません。一覧を再読み込みして確認してください。',
        'The result could not be confirmed. Reload the directory to check it.',
      );
    }
  }

  static TradeCompanyRepository? maybeCreate({String? companyId}) {
    if (!SupabaseBackend.isInitialized) return null;
    final client = SupabaseBackend.client;
    if (client.auth.currentUser == null) return null;
    return TradeCompanyRepository._(client, companyId);
  }

  String _session() {
    final value = _client.auth.currentSession;
    if (value == null || value.isExpired) {
      throw _cardError('SKOへのログインが必要です。', 'Sign in to SKO to continue.');
    }
    return '${value.user.id}:${value.accessToken}';
  }

  Future<List<TradeCompanyRecord>> _loadCard() async {
    _workspaceSession = null;
    _versions.clear();
    _cardCanEdit = _cardCanAdminister = false;
    final session = _session();
    final raw = await _cardRpc('trade_company_directory61', {
      'p_company_id': companyId,
    });
    if (_session() != session) {
      throw _cardError(
        'ログイン状態が変わりました。画面を開き直してください。',
        'Your sign-in session changed. Reopen this page.',
      );
    }
    final value = raw is List && raw.length == 1 ? raw.single : null;
    if (value is! Map ||
        value['company_id'] != companyId ||
        value['actor_id'] != _client.auth.currentUser!.id ||
        ![
          'owner',
          'admin',
          'manager',
          'viewer',
        ].contains(value['member_role']) ||
        !['read', 'edit'].contains(value['access']) ||
        value['items'] is! List) {
      throw _cardError(
        '連携会社の権限を確認できません。',
        'The directory access could not be verified.',
      );
    }
    final rows = <TradeCompanyRecord>[];
    final versions = <String, String>{};
    for (final row in value['items'] as List) {
      if (row is! Map ||
          row['id'] is! String ||
          row['version'] is! String ||
          !RegExp(r'^[a-f0-9]{64}$').hasMatch(row['version'] as String) ||
          versions.containsKey(row['id'])) {
        throw _cardError(
          '連携会社情報を確認できません。',
          'The company records could not be verified.',
        );
      }
      versions[row['id'] as String] = row['version'] as String;
      rows.add(TradeCompanyRecord.fromJson(Map<String, dynamic>.from(row)));
    }
    _versions.addAll(versions);
    _workspaceSession = session;
    _cardCanEdit = value['access'] == 'edit';
    _cardCanAdminister = ['owner', 'admin'].contains(value['member_role']);
    return rows;
  }

  Future<Map<String, dynamic>> _writeCard(
    String operation,
    String? id,
    Map<String, dynamic> values,
  ) async {
    final session = _session();
    if (_workspaceSession != session ||
        !_cardCanEdit ||
        (id != null && !_versions.containsKey(id))) {
      throw _cardError(
        '連携会社一覧を再読み込みしてください。',
        'Reload the company directory to continue.',
      );
    }
    final version = id == null ? null : _versions[id];
    // Unknown outcomes require a fresh server read; never create twice on retry.
    _workspaceSession = null;
    final raw = await _cardRpc('write_trade_company_directory61', {
      'p_company_id': companyId,
      'p_trade_company_id': id,
      'p_operation': operation,
      'p_expected_version': version,
      'p_values': values,
    });
    if (_session() != session) {
      throw _cardError(
        'ログイン状態が変わりました。画面を開き直してください。',
        'Your sign-in session changed. Reopen this page.',
      );
    }
    final value = raw is List && raw.length == 1 ? raw.single : null;
    if (value is! Map ||
        value['company_id'] != companyId ||
        value['actor_id'] != _client.auth.currentUser!.id ||
        value['id'] is! String ||
        (id != null && value['id'] != id) ||
        value['deleted'] != (operation == 'delete')) {
      throw _cardError(
        '保存結果を確認できません。一覧を再読み込みしてください。',
        'The save result could not be verified. Reload the directory.',
      );
    }
    if (operation == 'delete') {
      if (value['record'] != null) {
        throw _cardError(
          '削除結果を確認できません。',
          'The deletion result could not be verified.',
        );
      }
      _versions.remove(id);
    } else {
      final row = value['record'];
      if (row is! Map ||
          row['id'] != value['id'] ||
          row['version'] is! String ||
          !RegExp(r'^[a-f0-9]{64}$').hasMatch(row['version'] as String)) {
        throw _cardError(
          '保存結果を確認できません。一覧を再読み込みしてください。',
          'The save result could not be verified. Reload the directory.',
        );
      }
      _versions[value['id'] as String] = row['version'] as String;
    }
    _workspaceSession = session;
    return Map<String, dynamic>.from(value);
  }

  Future<List<TradeCompanyRecord>> loadAll() async {
    if (companyId != null) return _loadCard();
    await _client.rpc('sync_trade_company_directory');
    final raw = await _client.rpc('trade_company_contact_workspace');
    if (raw is! List) return const [];
    return [
      for (final item in raw)
        if (item is Map)
          TradeCompanyRecord.fromJson(Map<String, dynamic>.from(item)),
    ];
  }

  Future<Map<String, dynamic>> linkWorkspace() async {
    final raw = await _client.rpc('trade_company_link_workspace');
    return Map<String, dynamic>.from(raw as Map);
  }

  Future<String> siteDefaultRole({
    required String tradeCompanyId,
    required String sessionToken,
    String? role,
  }) async {
    void verifySession() {
      final session = _client.auth.currentSession;
      if (session == null ||
          session.isExpired ||
          session.accessToken != sessionToken) {
        throw StateError('ログイン状態が変わりました。');
      }
    }

    verifySession();
    final value = await _client
        .rpc(
          'trade_company_site_default',
          params: {
            'p_trade_company': tradeCompanyId,
            if (role != null) 'p_role': role,
          },
        )
        .setHeader('Authorization', 'Bearer $sessionToken');
    verifySession();
    return value as String;
  }

  Future<void> setLinkEnabled(bool enabled) async {
    await _client.rpc(
      'set_trade_company_link_enabled',
      params: {'p_enabled': enabled},
    );
  }

  Future<List<Map<String, dynamic>>> searchLinkCompanies(String query) async {
    final raw = await _client.rpc(
      'search_trade_company_links',
      params: {'p_query': query.trim()},
    );
    return [
      for (final row in raw as List) Map<String, dynamic>.from(row as Map),
    ];
  }

  Future<void> requestLink({
    required String companyId,
    required TradeCompanyPageMode mode,
    required DateTime startMonth,
  }) async {
    await _client.rpc(
      'request_trade_company_link',
      params: {
        'p_target_company_id': companyId,
        'p_local_role': mode == TradeCompanyPageMode.customer
            ? 'customer'
            : 'subcontractor',
        'p_start_month':
            '${startMonth.year}-${startMonth.month.toString().padLeft(2, '0')}-01',
      },
    );
  }

  Future<void> respondLink(String id, String action) async {
    await _client.rpc(
      'respond_trade_company_link',
      params: {'p_request_id': id, 'p_action': action},
    );
  }

  Future<String> saveCompany({
    String? id,
    required String name,
    required String tradeRole,
    String? postalCode,
    String? address,
    String? phone,
    String? email,
    String? corporateNumber,
    String? notes,
    String? representativeName,
    String? representativePhone,
  }) async {
    if (companyId != null) {
      final result = await _writeCard(id == null ? 'create' : 'contact', id, {
        'name': name,
        'trade_role': tradeRole,
        'postal_code': postalCode,
        'address': address,
        'phone': phone,
        'email': email,
        'corporate_number': corporateNumber,
        'notes': notes,
        'representative_name': representativeName,
        'representative_phone': representativePhone,
      });
      return result['id'] as String;
    }
    final value = await _client.rpc(
      'save_trade_company_contact',
      params: {
        'p_data': {
          'id': id,
          'name': name,
          'trade_role': tradeRole,
          'postal_code': postalCode,
          'address': address,
          'phone': phone,
          'email': email,
          'corporate_number': corporateNumber,
          'notes': notes,
          'representative_name': representativeName,
          'representative_phone': representativePhone,
        },
      },
    );
    return value?.toString() ?? '';
  }

  Future<bool> deleteCompany(String id) async {
    if (companyId != null) {
      return (await _writeCard('delete', id, {}))['deleted'] == true;
    }
    try {
      final raw = await _client.rpc(
        'delete_trade_company_checked',
        params: {'p_trade_company_id': id},
      );
      if (raw is Map) {
        return raw['deleted'] == true;
      }
      return false;
    } on PostgrestException catch (error) {
      throw StateError(error.message);
    }
  }

  Future<void> saveContract({
    required String tradeCompanyId,
    required String contractMethod,
    required int dailyRateYen,
    required int monthlyRateYen,
    required int squareMeterUnitPriceYen,
    required double squareMeterQuantity,
    required int contractAmountYen,
  }) async {
    if (companyId != null) {
      await _writeCard('contract', tradeCompanyId, {
        'contract_method': contractMethod,
        'daily_rate_yen': dailyRateYen,
        'monthly_rate_yen': monthlyRateYen,
        'square_meter_unit_price_yen': squareMeterUnitPriceYen,
        'square_meter_quantity': squareMeterQuantity,
        'contract_amount_yen': contractAmountYen,
      });
      return;
    }
    await _client.rpc(
      'save_trade_company_contract',
      params: {
        'p_trade_company_id': tradeCompanyId,
        'p_contract_method': contractMethod,
        'p_daily_rate_yen': dailyRateYen,
        'p_monthly_rate_yen': monthlyRateYen,
        'p_square_meter_unit_price_yen': squareMeterUnitPriceYen,
        'p_square_meter_quantity': squareMeterQuantity,
        'p_contract_amount_yen': contractAmountYen,
      },
    );
  }

  Future<List<TradeCompanyLinkCandidate>> linkCandidates(String id) async {
    final raw = await _client.rpc(
      'trade_company_link_candidates',
      params: {'p_trade_company_id': id},
    );
    if (raw is! List) return const [];
    return [
      for (final item in raw)
        if (item is Map)
          TradeCompanyLinkCandidate.fromJson(Map<String, dynamic>.from(item)),
    ];
  }

  Future<void> confirmLink({
    required String tradeCompanyId,
    required String linkedCompanyId,
  }) async {
    await _client.rpc(
      'confirm_trade_company_link',
      params: {
        'p_trade_company_id': tradeCompanyId,
        'p_linked_company_id': linkedCompanyId,
      },
    );
  }

  Future<void> selectCalculationSource({
    required String siteId,
    required String outputType,
    required String tradeCompanyId,
    required String source,
  }) async {
    await _client.rpc(
      'select_site_calculation_source',
      params: {
        'p_site_id': siteId,
        'p_output_type': outputType,
        'p_trade_company_id': tradeCompanyId,
        'p_source': source,
      },
    );
  }
}

class TradeCompanyCalculationConflict {
  const TradeCompanyCalculationConflict({
    required this.siteId,
    required this.siteName,
    required this.outputType,
    required this.siteSettingConfigured,
    required this.tradeCompanySettingConfigured,
    required this.conflict,
    required this.selectedSource,
  });

  final String siteId;
  final String siteName;
  final String outputType;
  final bool siteSettingConfigured;
  final bool tradeCompanySettingConfigured;
  final bool conflict;
  final String? selectedSource;

  String get outputLabel => switch (outputType) {
    'invoice' => '請求書',
    'payment_certificate' => '支払証明書',
    'payroll' => '給料明細',
    _ => outputType,
  };

  factory TradeCompanyCalculationConflict.fromJson(Map<String, dynamic> row) {
    return TradeCompanyCalculationConflict(
      siteId: row['site_id']?.toString() ?? '',
      siteName: row['site_name']?.toString() ?? '',
      outputType: row['output_type']?.toString() ?? '',
      siteSettingConfigured: row['site_setting_configured'] == true,
      tradeCompanySettingConfigured:
          row['trade_company_setting_configured'] == true,
      conflict: row['conflict'] == true,
      selectedSource: row['selected_source']?.toString(),
    );
  }
}

extension TradeCompanyConflictRepository on TradeCompanyRepository {
  Future<List<TradeCompanyCalculationConflict>> calculationConflicts(
    String tradeCompanyId,
  ) async {
    final raw = await _client.rpc(
      'trade_company_calculation_conflicts',
      params: {'p_trade_company_id': tradeCompanyId},
    );
    if (raw is! List) return const [];
    return [
      for (final item in raw)
        if (item is Map)
          TradeCompanyCalculationConflict.fromJson(
            Map<String, dynamic>.from(item),
          ),
    ];
  }
}
