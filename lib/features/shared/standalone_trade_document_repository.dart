import 'dart:async';
import 'trade_document_form_session.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../data/supabase_backend.dart';
import '../../domain/company_seal_snapshot.dart';
import '../../domain/partner_company_bank_account.dart';
import '../auth/secondary_reset_session_guard.dart';
import 'standalone_trade_document_managed_context.dart';
import 'trade_documents_hub_contract.dart';

/// Read-only registration context. No financial rows, contract saves or uploads.
class StandaloneTradeDocumentRepository {
  StandaloneTradeDocumentRepository(
    this._client, {
    TradeDocumentFormSession? session,
    String? managedCompanyId,
    this.useCardContext = false,
  }) : _session = session,
       _managedCompanyId = managedCompanyId,
       _managedIdentity = SecondaryResetSessionGuard.identityOf(
         _client.auth.currentSession,
       ),
       _actor = _client.auth.currentUser?.id,
       _token = _client.auth.currentSession?.accessToken {
    if (session != null && !session.belongsTo(_client)) {
      throw ArgumentError('Foreign contract session');
    }
    if (managedCompanyId != null && session == null) {
      throw ArgumentError(
        'Managed registration requires a bound contract session',
      );
    }
    _auth = _client.auth.onAuthStateChange.listen(
      (_) {
        if (!_same) invalidate();
      },
      onError: (_) => invalidate(),
      onDone: invalidate,
    );
  }
  static StandaloneTradeDocumentRepository? maybeCreate() =>
      SupabaseBackend.isInitialized &&
          SupabaseBackend.client.auth.currentSession != null
      ? StandaloneTradeDocumentRepository(SupabaseBackend.client)
      : null;
  final SupabaseClient _client;
  final bool useCardContext;
  final TradeDocumentFormSession? _session;
  final String? _managedCompanyId, _managedIdentity;
  bool isBoundTo(TradeDocumentFormSession session) =>
      identical(_session, session);
  bool isManagedFor(String companyId) => _managedCompanyId == companyId;
  final String? _actor, _token;
  StreamSubscription<dynamic>? _auth;
  bool _revoked = false;
  Future<void>? _disposing;
  bool get _same =>
      !_revoked &&
      _actor != null &&
      _token != null &&
      _client.auth.currentUser?.id == _actor &&
      _client.auth.currentSession?.accessToken == _token &&
      _client.auth.currentSession?.isExpired == false;
  void invalidate() {
    _revoked = true;
  }

  void verify() {
    _session?.requireScope();
    if (!_same) {
      invalidate();
      throw StateError(
        _managedCompanyId == null
            ? 'ログイン状態が変わりました。会社詳細から開き直してください。'
            : 'ログイン状態が変わりました。注文・請書を開き直してください。',
      );
    }
  }

  Future<Object?> _rpc(String action, Map<String, dynamic> params) async {
    verify();
    final raw = _session != null
        ? await _session.rpc(action, params)
        : await _client
              .rpc(action, params: params)
              .setHeader('Authorization', 'Bearer $_token');
    verify();
    return raw;
  }

  Future<Map<String, dynamic>> load({
    required String tradeCompanyId,
    required bool acceptance,
  }) => _load(tradeCompanyId: tradeCompanyId, acceptance: acceptance);

  Future<Map<String, dynamic>> loadDocumentOnly({
    required bool acceptance,
    required Map<String, String> party,
  }) => _load(
    tradeCompanyId: '',
    acceptance: acceptance,
    documentOnlyParty: Map.unmodifiable(party),
  );

  Future<Map<String, dynamic>> _load({
    required String tradeCompanyId,
    required bool acceptance,
    Map<String, String>? documentOnlyParty,
  }) async {
    await _session?.ready();
    verify();
    if (_managedCompanyId != null && documentOnlyParty == null) {
      try {
        final identity = _managedIdentity;
        if (identity == null ||
            identity !=
                SecondaryResetSessionGuard.identityOf(
                  _client.auth.currentSession,
                )) {
          throw StateError('本人確認済みのセッションを確認できません。');
        }
        final raw = await _rpc(
          useCardContext
              ? 'trade_document_registration_context76'
              : 'standalone_trade_document_registration_context76',
          {
            if (useCardContext) 'p_company_id': _managedCompanyId,
            'p_trade_company_id': tradeCompanyId,
            'p_acceptance': acceptance,
          },
        );
        final context = managedTradeDocumentContext(
          raw,
          actorId: _actor!,
          sessionIdentity: identity,
          companyId: _managedCompanyId,
          tradeCompanyId: tradeCompanyId,
          acceptance: acceptance,
        );
        verify();
        return context;
      } catch (_) {
        invalidate();
        rethrow;
      }
    }
    final membershipsRaw = _session != null
        ? await _session.readOwnMemberships()
        : await _client
              .from('company_members')
              .select('company_id,role')
              .eq('user_id', _actor!)
              .setHeader('Authorization', 'Bearer $_token');
    verify();
    if (membershipsRaw is! List) throw StateError('会社登録を確認できません。');
    final memberships = membershipsRaw;
    if (memberships.length != 1 ||
        !const {'owner', 'admin'}.contains(memberships.single['role'])) {
      throw StateError('会社を一意に確認できる管理者として開いてください。');
    }
    final companyId = memberships.single['company_id'].toString();
    Map<String, dynamic> partner;
    if (documentOnlyParty != null) {
      if (_managedCompanyId != companyId ||
          _session == null ||
          tradeCompanyId.isNotEmpty) {
        throw StateError('書類作成の会社を確認できません。');
      }
      final access = await _rpc(
        useCardContext
            ? 'trade_document_generate_access61'
            : 'standalone_trade_document_access',
        {if (useCardContext) 'p_company_id': companyId},
      );
      final identity = _managedIdentity;
      if (identity == null) throw StateError('本人確認が必要です。');
      TradeDocumentsHubAccess.fromJson(
        access,
        actorId: _actor!,
        companyId: companyId,
        sessionId: identity.substring(_actor.length + 1),
        role: memberships.single['role'] as String,
      );
      for (final entry in [
        ('name', 200),
        ('address', 240),
        ('representative_name', 80),
      ]) {
        final text = documentOnlyParty[entry.$1];
        if (text == null ||
            text.trim().isEmpty ||
            text.runes.length > entry.$2 ||
            RegExp(r'[\x00-\x1f\x7f]').hasMatch(text)) {
          throw StateError('相手先情報を確認してください。');
        }
      }
      partner = {for (final key in ['name', 'address', 'representative_name']) key: documentOnlyParty[key]};
    } else {
      final raw = await _rpc('trade_company_contact_workspace', {});
      if (raw is! List) throw StateError('登録会社を確認できません。');
      final matches = raw
          .whereType<Map>()
          .where((v) => v['id'] == tradeCompanyId)
          .toList();
      if (matches.length != 1 ||
          !(acceptance
                  ? const {'customer', 'both'}
                  : const {'subcontractor', 'both'})
              .contains(matches.single['trade_role'])) {
        throw StateError('選択した登録会社を確認できません。');
      }
      partner = Map<String, dynamic>.from(matches.single);
    }
    final profileRaw = await _rpc('read_partner_company_profile', {
      'p_company_id': companyId,
    });
    if (profileRaw is! Map ||
        profileRaw['company_id'] != companyId ||
        profileRaw['profile'] is! Map) {
      throw StateError('自社の会社情報を確認できません。会社データを登録してください。');
    }
    final profile = Map<String, dynamic>.from(profileRaw['profile'] as Map);
    final companyRaw = _session != null
        ? await _session.readOwnSealCompany(companyId)
        : await _client
              .from('companies')
              .select(
                'id,name,phone,fax,company_seal_enabled,company_seal_style',
              )
              .eq('id', companyId)
              .single()
              .setHeader('Authorization', 'Bearer $_token');
    verify();
    if (companyRaw is! Map) throw StateError('会社登録を確認できません。');
    final company = companyRaw;
    if (company['id'] != companyId || company['name'] != profile['name']) {
      throw StateError('会社情報が更新されました。開き直してください。');
    }
    String ownContact(String key) {
      // A missing old helper key may use the same authorized company row.
      // Explicit saved blank/null remains blank; never overwrite it on load.
      final value = profile.containsKey(key) ? profile[key] : company[key];
      if (value == null) return '';
      if (value is! String ||
          value.runes.length > 40 ||
          RegExp(r'[\x00-\x1f\x7f]').hasMatch(value)) {
        throw StateError('登録会社の連絡先を確認してください。');
      }
      return value;
    }

    final ownPhone = ownContact('phone'), ownFax = ownContact('fax');
    Map<String, dynamic> seal = {
      'version': 1,
      'style': company['company_seal_style'] ?? 'legacy',
      'name': company['name'],
      'company_id': companyId,
    };
    try {
      final png = await _rpc('company_uploaded_seal_settings', {
        'p_company_id': companyId,
      });
      if (png is! Map ||
          png['company_id'] != companyId ||
          png['company_name'] != company['name'] ||
          png['enabled'] is! bool) {
        throw StateError('登録角印を確認できません。');
      }
      if (png['enabled'] == true) {
        seal = {
          'version': 2,
          'style': 'uploaded_png',
          'name': company['name'],
          'company_id': companyId,
          'png_version_id': png['version_id'],
          'png_base64': png['png_base64'],
          'png_sha256': png['png_sha256'],
        };
      }
    } on PostgrestException catch (e) {
      if (e.code != 'PGRST202' && e.code != '42883') rethrow;
      verify();
    }
    CompanySealSnapshot.fromJson(
      seal,
    ); // Exact registered asset/company validation.
    final kind = acceptance ? 'invoice' : 'payment_certificate';
    final template = await _rpc('trade_document_template', {
      'p_kind': kind,
      'p_company': companyId,
    });
    if (template is! Map || template['payload'] is! Map) {
      throw StateError('工事初期文を確認できません。');
    }
    // Only the canonical directory link authorizes an optional supplier-bank
    // lookup. Names, customer links and caller form fields never select a bank.
    final partnerId = acceptance ? null : partner['partner_company_id'];
    Map<String, dynamic>? bank;
    if (partnerId != null) {
      if (partnerId is! String ||
          !RegExp(
            r'^[0-9a-f]{8}-[0-9a-f]{4}-[1-8][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
          ).hasMatch(partnerId)) {
        throw StateError('受注者の協力会社登録を確認できません。');
      }
      Object? result;
      var backendAbsent = false;
      try {
        result = await _rpc('partner_company_bank_read', {
          'p_company': companyId,
          'p_partner': partnerId,
        });
      } on PostgrestException catch (error) {
        if (!const ['PGRST202', '42883'].contains(error.code)) rethrow;
        verify(); // An absent unreleased backend retains the legacy bank-free order.
        backendAbsent = true;
      }
      if (!backendAbsent) {
        if (result is! Map ||
            result.length != 5 ||
            result['company_id'] != companyId ||
            result['partner_company_id'] != partnerId ||
            result['available'] is! bool ||
            result['version'] is! int ||
            result['version'] < 0) {
          throw StateError('受注者の振込先の所属を確認できません。');
        }
        final snapshot = result['bank'] == null
            ? null
            : PartnerCompanyBankAccount.fromJson(
                result['bank'],
                companyId: companyId,
                partnerCompanyId: partnerId,
              );
        if ((snapshot?.bankVersion ?? 0) != result['version'] ||
            (result['available'] == false &&
                (snapshot != null || result['version'] != 0))) {
          throw StateError('受注者の振込先の保存版を確認できません。');
        }
        bank = snapshot?.toJson();
      }
    }
    verify();
    return {
      'company_id': companyId,
      'trade_company_id': tradeCompanyId,
      'acceptance': acceptance,
      if (partnerId != null) 'partner_company_id': partnerId,
      if (bank != null) 'counterparty_bank': bank,
      'issuer': {
        'name': profile['name'],
        'address': profile['address'] ?? '',
        'corporate_number': profile['corporate_number'] ?? '',
        'representative_name': profile['representative_name'] ?? '',
        'phone': ownPhone,
        'fax': ownFax,
        'document_contacts':
            profile['document_contacts'] ?? company['document_contacts'] ?? [],
      },
      'counterparty': {
        'name': partner['name'],
        'address': partner['address'] ?? '',
        'corporate_number': partner['corporate_number'] ?? '',
        'representative_name': partner['representative_name'] ?? '',
        'phone': partner['phone'] ?? '',
        'fax': partner['fax'] ?? '',
      },
      'template': Map<String, dynamic>.from(template['payload'] as Map),
      'company_seal_snapshot': seal,
      'company_seal_enabled': company['company_seal_enabled'] == true,
    };
  }

  Future<void> dispose() {
    invalidate();
    return _disposing ??= _close();
  }

  Future<void> _close() async {
    await _auth?.cancel();
  }
}
