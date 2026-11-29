import 'dart:async';
import 'dart:convert';

import '../../international/language_controller.dart';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../auth/secondary_reset_session_guard.dart';
import '../../domain/company_seal_snapshot.dart';
import '../invoices/invoice_settings_repository.dart';
import 'trade_document_form_session.dart';
import 'trade_document_attachment.dart';
import '../expenses/expense_document_repository.dart';
import '../expenses/expense_detail_pdf.dart';

String financialCardMessage(String japanese, String english) =>
    SkoLanguageController.isEnglish ? english : japanese;

// Validate the live read receipt, including identity after every async boundary.
bool verifiedPaymentSource75(
  Object? value, {
  required String companyId,
  required String? actorId,
  required String certificateId,
  required int revision,
}) =>
    companyId.isNotEmpty &&
    actorId != null &&
    actorId.isNotEmpty &&
    certificateId.isNotEmpty &&
    revision > 0 &&
    value is Map &&
    value['contract_version'] is int &&
    value['contract_version'] == 1 &&
    value['company_id'] == companyId &&
    value['actor_id'] == actorId &&
    value['certificate_id'] == certificateId &&
    value['revision'] is int &&
    value['revision'] == revision &&
    value['applies'] is bool &&
    value['ready'] == true &&
    value['reasons'] is List &&
    (value['reasons'] as List).isEmpty;

/// One financial card belongs to one captured actor/session/company.
class InvoicePaymentCardSession extends ChangeNotifier {
  InvoicePaymentCardSession(this.client, this.companyId)
    : _session = TradeDocumentFormSession(
        client,
        target: companyId,
        currentTarget: () => companyId,
      ),
      _actor = client.auth.currentUser?.id,
      _identity = SecondaryResetSessionGuard.identityOf(
        client.auth.currentSession,
      ) {
    _session.addListener(_changed);
    _poll = Timer.periodic(const Duration(seconds: 5), (_) => _pollScope());
  }
  final SupabaseClient client;
  final String companyId;
  final TradeDocumentFormSession _session;
  final String? _actor, _identity;
  String? _access, _role;
  bool _closed = false, _invalid = false, _polling = false;
  bool writeUncertain = false;
  Map<String, dynamic>? _adminSnapshot;
  Timer? _poll;
  bool get isRetired =>
      _closed ||
      _invalid ||
      client.auth.currentUser?.id != _actor ||
      SecondaryResetSessionGuard.identityOf(client.auth.currentSession) !=
          _identity ||
      (_access != null && !_session.isCurrent);
  bool get canEdit => !_invalid && !writeUncertain && _access == 'edit';
  bool get canAdminister =>
      !_invalid && const {'owner', 'admin'}.contains(_role);
  String get role => _role ?? '';
  void _changed() {
    if (!_closed) notifyListeners();
  }

  void requireCurrent() {
    if (_closed ||
        _invalid ||
        companyId.isEmpty ||
        _actor == null ||
        _identity == null ||
        client.auth.currentUser?.id != _actor ||
        SecondaryResetSessionGuard.identityOf(client.auth.currentSession) !=
            _identity) {
      throw StateError(
        financialCardMessage(
          '請求・支払の状態が変わりました。開き直してください。',
          'Billing access or session has changed. Close this page and reopen it.',
        ),
      );
    }
    _session.requireScope();
  }

  void _retire() {
    _invalid = true;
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
        !keys.every(raw.containsKey) ||
        raw['contract_version'] != 2 ||
        raw['actor_id'] != _actor ||
        raw['session_id'] != _identity?.substring(_actor!.length + 1) ||
        raw['company_id'] != companyId ||
        raw['card'] != 'invoice_payments' ||
        !const {'owner', 'admin', 'manager', 'viewer'}.contains(raw['role']) ||
        !const {'read', 'edit'}.contains(raw['access']) ||
        raw['can_edit'] != (raw['access'] == 'edit') ||
        raw['can_administer'] !=
            const {'owner', 'admin'}.contains(raw['role']) ||
        (_access != null && raw['access'] != _access) ||
        (_role != null && raw['role'] != _role)) {
      throw StateError(
        financialCardMessage(
          '請求・支払の会社・権限を確認できません。',
          'Could not verify the billing company and access.',
        ),
      );
    }
    _access = raw['access'] as String;
    _role = raw['role'] as String;
    return Map<String, dynamic>.from(raw);
  }

  Future<Map<String, dynamic>> scopedRpc(
    String name, [
    Map<String, dynamic> params = const {},
  ]) async {
    try {
      final raw = await _session.rpcPaymentV2(name, {
        ...params,
        'p_company_id': companyId,
      });
      requireCurrent();
      return _scope(raw);
    } catch (_) {
      _retire();
      rethrow;
    }
  }

  Future<void> refresh() async {
    await scopedRpc('invoice_payment_access61', {'p_card': 'invoice_payments'});
  }

  Future<void> _pollScope() async {
    if (_closed || _invalid || _polling) return;
    _polling = true;
    try {
      await refresh();
    } catch (_) {
      _retire();
    } finally {
      _polling = false;
    }
  }

  Future<Object?> rpc(
    String action,
    Map<String, dynamic> params, {
    bool edit = false,
    bool paymentV2 = false,
  }) async {
    await refresh();
    requireCurrent();
    if (edit && !canEdit) {
      throw StateError(
        financialCardMessage(
          '編集権限を確認するため再読み込みしてください。',
          'Reload this page to verify edit access.',
        ),
      );
    }
    final value = await (paymentV2
        ? _session.rpcPaymentV2(action, params)
        : _session.rpc(action, params));
    requireCurrent();
    await refresh();
    return value;
  }

  Future<Map<String, dynamic>> workspace() async {
    final value = await scopedRpc('invoice_payment_workspace61');
    if (value['workspace_contract_version'] != 1 ||
        value['invoices'] is! List ||
        value['payments'] is! List ||
        (value['invoices'] as List).any(
          (r) =>
              r is! Map ||
              r['company_id'] != companyId ||
              r['id'] is! String ||
              r['normalized_sites'] is! List,
        ) ||
        (value['payments'] as List).any(
          (r) =>
              r is! Map ||
              r['company_id'] != companyId ||
              r['id'] is! String ||
              r['saved_lines'] is! List,
        )) {
      _retire();
      throw StateError(
        financialCardMessage(
          '請求・支払の読み取り形式を確認できません。更新して開き直してください。',
          'Could not verify the saved billing data. Update the app and reopen this page.',
        ),
      );
    }
    return value;
  }

  Future<void> verifyInvoice(String id, String revision) async {
    final value = await workspace();
    final rows = value['invoices'];
    if (rows is! List ||
        rows
                .whereType<Map>()
                .where((r) => r['id'] == id && r['updated_at'] == revision)
                .length !=
            1) {
      _retire();
      throw StateError(
        financialCardMessage(
          '請求書が変更されています。開き直してください。',
          'The invoice has changed. Reopen it.',
        ),
      );
    }
  }

  Future<void> verifyPayment(String id, int revision) async {
    final value = await workspace();
    final rows = value['payments'];
    if (rows is! List ||
        rows
                .whereType<Map>()
                .where((r) => r['id'] == id && r['revision'] == revision)
                .length !=
            1) {
      _retire();
      throw StateError(
        financialCardMessage(
          '支払証明書が変更されています。開き直してください。',
          'The payment certificate has changed. Reopen it.',
        ),
      );
    }
    // A saved draft may become stale when its signed upstream work changes.
    // Check the live server proof before PDF creation/printing/sharing.
    requireCurrent();
    final source = await client.rpc(
      'verify_prepared_certificate_source75',
      params: {
        'p_company_id': companyId,
        'p_certificate_id': id,
        'p_expected_revision': revision,
      },
    );
    requireCurrent();
    if (!verifiedPaymentSource75(
      source,
      companyId: companyId,
      actorId: _actor,
      certificateId: id,
      revision: revision,
    )) {
      throw StateError(
        financialCardMessage(
          '日報の確定・共有状態が変わっています。管理者が再計算してから出力してください。',
          'Signed work or sharing has changed. Ask an administrator to recalculate before exporting.',
        ),
      );
    }
    await refresh();
    requireCurrent();
  }

  Future<Map<String, dynamic>> adminWorkspace({
    bool reuseLoaded = false,
  }) async {
    if (reuseLoaded && _adminSnapshot != null) {
      requireCurrent();
      return _adminSnapshot!;
    }
    final value = await scopedRpc('invoice_payment_admin_workspace');
    _rememberAdmin(value);
    return value;
  }

  void _rememberAdmin(Map<String, dynamic> value) {
    if (!canAdminister ||
        value['admin_contract_version'] != 1 ||
        value['version'] is! String ||
        value['settings'] is! Map ||
        value['settings']['company_id'] != companyId ||
        value['approvers'] is! List) {
      _retire();
      throw StateError(
        financialCardMessage(
          '管理者用の請求設定を確認できません。',
          'Could not verify the administrator billing settings.',
        ),
      );
    }
    _adminSnapshot = value;
  }

  Future<void> writeAdmin(String operation, Map<String, dynamic> values) async {
    await refresh();
    final version = _adminSnapshot?['version'];
    if (!canAdminister || version is! String) {
      throw StateError(
        financialCardMessage(
          '管理者設定を再読み込みしてください。',
          'Reload the administrator settings.',
        ),
      );
    }
    try {
      final value = await scopedRpc('write_invoice_payment_admin', {
        'p_expected_version': version,
        'p_operation': operation,
        'p_values': values,
      });
      _rememberAdmin(value);
    } catch (_) {
      _adminSnapshot = null;
      rethrow;
    }
  }

  Future<void> verifyAgreement(
    String id,
    int revision,
    Map<String, dynamic>? expected,
  ) async {
    if (!id.startsWith('agreement:') || expected == null) {
      throw StateError(
        financialCardMessage(
          '保存済み合意帳票の版を確認できません。',
          'Could not verify the saved agreement version.',
        ),
      );
    }
    final value = await scopedRpc('invoice_payment_site_copy61', {
      'p_proposal_id': id.substring('agreement:'.length),
      'p_expected_revision': revision,
    });
    if (value['revision'] != revision ||
        jsonEncode(value['snapshot']) != jsonEncode(expected)) {
      throw StateError(
        financialCardMessage(
          '合意帳票または共有の状態が変わりました。開き直してください。',
          'The saved agreement or sharing has changed. Reopen it.',
        ),
      );
    }
  }

  Future<ExpenseDocumentDetails> expenseDetails(
    ExpenseDocument kind,
    String id,
    DateTime month, {
    int? revision,
    String? updatedAt,
  }) async {
    final raw = await rpc('read_expense_document', {
      'p_kind': kind.name,
      'p_document': id,
    }, paymentV2: true);
    if (raw is! Map || raw['company_id'] != companyId) {
      throw StateError(
        financialCardMessage(
          '経費明細の会社を確認できません。',
          'Could not verify the company on the expense details.',
        ),
      );
    }
    return ExpenseDocumentDetails.parse(
      Map<String, dynamic>.from(raw),
      kind,
      id,
      month,
      revision: revision,
      updatedAt: updatedAt,
    );
  }

  /// A denied child card omits the appendix. It never generates from defaults.
  Future<TradeDocumentAttachment?> savedAppendix(
    String kind,
    String id,
    String revision,
  ) async {
    final Object? raw;
    try {
      raw = await rpc('trade_document_attachment_workspace', {
        'p_kind': kind,
        'p_subject': id,
        'p_source_revision': revision,
      });
    } on PostgrestException catch (error) {
      if (error.code != '42501') rethrow;
      await refresh();
      return null;
    }
    if (raw is! Map || raw['company_id'] != companyId) {
      throw StateError(
        financialCardMessage(
          '別添書類の会社を確認できません。',
          'Could not verify the company on the appendix.',
        ),
      );
    }
    if (raw['source_changed'] == true || raw['attachment'] == null) return null;
    final attachment = raw['attachment'];
    if (attachment is! Map) {
      throw StateError(
        financialCardMessage(
          '保存済み別添書類を確認できません。',
          'Could not verify the saved appendix.',
        ),
      );
    }
    final result = TradeDocumentAttachment.fromJson(
      Map<String, dynamic>.from(attachment),
    );
    if (result.payload['kind'] !=
        (kind == 'invoice' ? 'acceptance' : 'order')) {
      throw StateError(
        financialCardMessage(
          '保存済み別添書類の種類が一致しません。',
          'The saved appendix has the wrong document type.',
        ),
      );
    }
    if (kind == 'payment_certificate' &&
        result.payload['counterparty_bank'] != null) {
      final data = await workspace();
      final parents = (data['payments'] as List).whereType<Map>().where(
        (r) => r['id'] == id && r['revision'].toString() == revision,
      );
      if (parents.length != 1) {
        throw StateError(
          financialCardMessage(
            '別添元の支払証明書が変更されています。',
            'The payment certificate linked to the appendix has changed.',
          ),
        );
      }
      final bank = result.payload['counterparty_bank'];
      if (bank is! Map ||
          bank['company_id'] != companyId ||
          bank['partner_company_id'] != parents.single['partner_company_id']) {
        throw StateError(
          financialCardMessage(
            '保存済み振込先の受注者が一致しません。',
            'The saved bank account does not match the subcontractor.',
          ),
        );
      }
    }
    return result;
  }

  Future<void> verifyAppendix(
    String kind,
    String id,
    String revision,
    TradeDocumentAttachment? expected,
  ) async {
    if (expected == null) {
      await refresh();
      return;
    }
    final actual = await savedAppendix(kind, id, revision);
    if (actual == null ||
        actual.version != expected.version ||
        jsonEncode(actual.payload) != jsonEncode(expected.payload)) {
      throw StateError(
        financialCardMessage(
          '別添書類または権限が変更されています。開き直してください。',
          'The appendix or access has changed. Reopen the document.',
        ),
      );
    }
  }

  Future<InvoiceSettingsData> invoiceSettings() async {
    final raw = await rpc('invoice_payment_document_settings61', {
      'p_company_id': companyId,
    });
    if (raw is! Map || raw['company_id'] != companyId) {
      throw StateError(
        financialCardMessage(
          '帳票設定の会社が一致しません。',
          'The company on the document settings does not match.',
        ),
      );
    }
    return InvoiceSettingsRepository.fromDocumentSettings(
      Map<String, dynamic>.from(raw),
    );
  }

  Future<Map<String, dynamic>> printCompany() async {
    final raw = await rpc('invoice_payment_document_settings61', {
      'p_company_id': companyId,
    });
    if (raw is! Map ||
        raw['company_id'] != companyId ||
        raw['company_name'] is! String) {
      throw StateError(
        financialCardMessage(
          '帳票の会社を確認できません。',
          'Could not verify the issuer company.',
        ),
      );
    }
    return {
      'id': companyId,
      'name': raw['company_name'],
      'postal_code': raw['company_postal_code'],
      'address': raw['company_address'],
      'phone': raw['company_phone'],
      'fax': raw['company_fax'],
      'document_contacts': raw['company_document_contacts'],
      'company_seal_enabled': raw['company_seal_enabled'],
      'company_seal_style': raw['company_seal_style'],
    };
  }

  Future<Map<String, dynamic>> withCurrentSeal(
    Map<String, dynamic> company,
  ) async {
    final raw = await rpc('invoice_payment_seal_settings61', {
      'p_company_id': companyId,
    });
    if (raw is! Map ||
        raw['company_id'] != companyId ||
        raw['company_name'] != company['name']) {
      throw StateError(
        financialCardMessage(
          '現在の角印を確認できません。',
          'Could not verify the currently selected company seal.',
        ),
      );
    }
    final value = raw['snapshot'];
    if (value != null) {
      final seal = CompanySealSnapshot.fromJson(value);
      if (seal.companyId != companyId ||
          seal.name != company['name'] ||
          seal.uploadedPng == null) {
        throw StateError(
          financialCardMessage(
            '角印の対象会社が一致しません。',
            'The company seal belongs to a different company.',
          ),
        );
      }
    }
    return {...company, 'company_seal_uploaded_snapshot': value};
  }

  String fingerprint(Object? value) => jsonEncode(value);
  @override
  void dispose() {
    if (_closed) return;
    _closed = true;
    _poll?.cancel();
    _session.removeListener(_changed);
    _session.dispose();
    super.dispose();
  }
}
