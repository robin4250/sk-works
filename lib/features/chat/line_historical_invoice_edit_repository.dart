import 'dart:async';
import 'dart:convert';

import 'package:supabase_flutter/supabase_flutter.dart';
import '../../data/supabase_backend.dart';
import '../../domain/company_seal_snapshot.dart';
import '../auth/secondary_reset_session_guard.dart';
import 'line_historical_invoice_edit.dart';
import 'line_import_repository.dart';

typedef HistoricalInvoiceEditRpc =
    Future<Object?> Function(String name, Map<String, dynamic> params);

/// A separate manual-review snapshot; never saves LINE candidates or live invoices.
class LineHistoricalInvoiceEditRepository {
  LineHistoricalInvoiceEditRepository(SupabaseClient client)
    : _rpc = ((name, params) async => client.rpc(name, params: params)),
      _identity = (() =>
          SecondaryResetSessionGuard.identityOf(client.auth.currentSession)),
      _owner = SecondaryResetSessionGuard.identityOf(
        client.auth.currentSession,
      );

  /// Unit transport only. Does not fabricate or sign an authentication token.
  LineHistoricalInvoiceEditRepository.forTesting({
    required HistoricalInvoiceEditRpc rpc,
    required String? Function() identity,
  }) : _rpc = rpc,
       _identity = identity,
       _owner = identity();

  final HistoricalInvoiceEditRpc _rpc;
  final String? Function() _identity;
  final String? _owner;
  final _companies = <String, String>{};
  static final _uuid = RegExp(
    r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
  );
  static final _fingerprint = RegExp(r'^[0-9a-f]{64}$');
  static const _keys = {
    'contract_version',
    'actor_id',
    'session_id',
    'company_id',
    'group_id',
    'month',
    'can_edit',
    'source_draft_id',
    'source_revision',
    'source_fingerprint',
    'rows',
    'version',
    'snapshot_id',
    'document',
    'computed',
    'company_seal_snapshot',
    'company_seal_enabled',
  };

  static LineHistoricalInvoiceEditRepository? maybeCreate() =>
      SupabaseBackend.isInitialized &&
          SupabaseBackend.client.auth.currentUser != null
      ? LineHistoricalInvoiceEditRepository(SupabaseBackend.client)
      : null;

  String _current() {
    final current = _identity();
    if (_owner == null || current != _owner) {
      throw StateError('ログイン状態が変わりました。請求書を開き直してください。');
    }
    return current!;
  }

  String monthKey(DateTime month) {
    if (month.day != 1 || !historicalInvoiceEditableMonth(month)) {
      throw const FormatException('対象期間は2025年1月〜2026年9月です。');
    }
    return '${month.year}-${month.month.toString().padLeft(2, '0')}-01';
  }

  static void _exact(Map value, Set<String> keys) {
    if (value.length != keys.length || !keys.every(value.containsKey)) {
      throw const FormatException('請求書の保存形式を確認できません。');
    }
  }

  static LineHistoricalInvoiceEdit _document(Map<String, dynamic> raw) {
    _exact(raw, {
      'version',
      'month',
      'customer_name',
      'invoice_number',
      'sites',
    });
    if (raw['sites'] is! List) throw const FormatException('現場の明細を確認してください。');
    for (final site in raw['sites'] as List) {
      if (site is! Map) throw const FormatException('現場の明細を確認してください。');
      _exact(site, {'id', 'name', 'lines'});
      if (site['lines'] is! List) throw const FormatException('明細を確認してください。');
      for (final line in site['lines'] as List) {
        if (line is! Map) throw const FormatException('明細を確認してください。');
        _exact(line, {'id', 'label', 'quantity', 'unit_price_yen', 'category'});
        if (line['category'] is! String) {
          throw const FormatException('明細を確認してください。');
        }
      }
    }
    return LineHistoricalInvoiceEdit.fromJson(raw);
  }

  static void _computed(LineHistoricalInvoiceEdit edit, Object? raw) {
    if (raw is! Map) throw const FormatException('保存した金額を確認できません。');
    _exact(raw, {'sites', 'base', 'welfare', 'subtotal', 'tax', 'total'});
    final invoice = edit.invoice();
    final sites = invoice.siteCalculations;
    final rows = raw['sites'];
    if (rows is! List || rows.length != sites.length) {
      throw const FormatException('保存した金額を確認できません。');
    }
    var base = 0, welfare = 0;
    for (var i = 0; i < sites.length; i++) {
      final site = sites[i], row = rows[i];
      if (row is! Map) throw const FormatException('保存した金額を確認できません。');
      _exact(row, {'id', 'base', 'welfare', 'subtotal', 'tax', 'total'});
      final tax = (site.subtotalYen * .10).round();
      if (row['id'] != site.siteId ||
          row['base'] != site.baseAmountYen ||
          row['welfare'] != site.welfareAmountYen ||
          row['subtotal'] != site.subtotalYen ||
          row['tax'] != tax ||
          row['total'] != site.subtotalYen + tax) {
        throw const FormatException('保存した金額が表示内容と一致しません。再読み込みしてください。');
      }
      base += site.baseAmountYen;
      welfare += site.welfareAmountYen;
    }
    if (raw['base'] != base ||
        raw['welfare'] != welfare ||
        raw['subtotal'] != invoice.subtotalYen ||
        raw['tax'] != invoice.taxYen ||
        raw['total'] != invoice.grandTotalYen) {
      throw const FormatException('保存した合計が表示内容と一致しません。再読み込みしてください。');
    }
  }

  Map<String, dynamic> _response(
    Object? raw,
    String group,
    String month, {
    String? commandId,
    Map? expectedDocument,
  }) {
    final identity = _current();
    if (raw is! Map) throw const FormatException('請求書の保存結果を確認できません。');
    final value = Map<String, dynamic>.from(raw);
    _exact(value, {..._keys, if (commandId != null) 'command_id'});
    final company = value['company_id'], version = value['version'];
    if (value['contract_version'] != 1 ||
        '${value['actor_id']}/${value['session_id']}' != identity ||
        company is! String ||
        !_uuid.hasMatch(company) ||
        value['group_id'] != group ||
        value['month'] != month ||
        value['can_edit'] != true ||
        value['source_fingerprint'] is! String ||
        !_fingerprint.hasMatch(value['source_fingerprint']) ||
        value['source_revision'] is! int ||
        value['source_revision'] < 0 ||
        value['rows'] is! List ||
        (value['rows'] as List).length > 10000 ||
        version is! int ||
        version < 0 ||
        value['company_seal_enabled'] is! bool ||
        value['company_seal_snapshot'] is! Map ||
        (value['rows'] as List).any((row) => row is! Map) ||
        (commandId != null && value['command_id'] != commandId) ||
        (_companies[group] != null && _companies[group] != company)) {
      throw const FormatException('請求書の対象会社・月・ログインを確認できません。');
    }
    if (value['source_draft_id'] != null &&
        (value['source_draft_id'] is! String ||
            !_uuid.hasMatch(value['source_draft_id']))) {
      throw const FormatException('LINEの読取元を確認できません。');
    }
    final seal = CompanySealSnapshot.fromJson(value['company_seal_snapshot']);
    if (seal.companyId != null && seal.companyId != company) {
      throw const FormatException('会社の角印を確認できません。');
    }
    if (version == 0) {
      if (value['snapshot_id'] != null ||
          value['document'] != null ||
          value['computed'] != null ||
          commandId != null) {
        throw const FormatException('請求書の保存版を確認できません。');
      }
    } else {
      if (value['snapshot_id'] is! String ||
          !_uuid.hasMatch(value['snapshot_id']) ||
          value['document'] is! Map ||
          value['source_draft_id'] == null) {
        throw const FormatException('請求書の保存版を確認できません。');
      }
      final document = Map<String, dynamic>.from(value['document']);
      final edit = _document(document);
      if (monthKey(edit.month) != month ||
          (expectedDocument != null &&
              jsonEncode(document) != jsonEncode(expectedDocument))) {
        // JSON object key order is not significant; compare normalized domain JSON.
        if (monthKey(edit.month) != month ||
            expectedDocument == null ||
            jsonEncode(edit.toJson()) !=
                jsonEncode(
                  _document(
                    Map<String, dynamic>.from(expectedDocument),
                  ).toJson(),
                )) {
          throw const FormatException('保存された請求書が入力内容と一致しません。');
        }
      }
      _computed(edit, value['computed']);
    }
    _companies[group] = company;
    return value;
  }

  Future<Map<String, dynamic>> load(String group, DateTime month) async {
    _current();
    if (!_uuid.hasMatch(group)) {
      throw const FormatException('LINEグループを確認してください。');
    }
    final key = monthKey(month);
    final result = await _rpc('line_historical_invoice_edit_workspace67', {
      'p_group_id': group,
      'p_month': key,
    }).timeout(const Duration(seconds: 30));
    return _response(result, group, key);
  }

  Map<String, dynamic> command(
    String group,
    DateTime month,
    Map<String, dynamic> workspace,
    Map<String, dynamic> document,
  ) {
    final key = monthKey(month);
    final current = _response(
      workspace,
      group,
      key,
      commandId: workspace['command_id'] is String
          ? workspace['command_id'] as String
          : null,
    );
    final edit = _document(document);
    if (monthKey(edit.month) != key || current['source_draft_id'] == null) {
      throw const FormatException('保存済みのLINE読取元を確認してください。');
    }
    return Map<String, dynamic>.unmodifiable({
      'p_command_id': LineImportRepository.commandId(),
      'p_group_id': group,
      'p_month': key,
      'p_expected_version': current['version'],
      'p_source_fingerprint': current['source_fingerprint'],
      'p_document': jsonDecode(jsonEncode(edit.toJson())),
    });
  }

  Future<Map<String, dynamic>> save(Map<String, dynamic> command) async {
    _current();
    _exact(command, {
      'p_command_id',
      'p_group_id',
      'p_month',
      'p_expected_version',
      'p_source_fingerprint',
      'p_document',
    });
    final group = command['p_group_id'],
        month = command['p_month'],
        id = command['p_command_id'];
    if (group is! String ||
        !_uuid.hasMatch(group) ||
        id is! String ||
        !_uuid.hasMatch(id) ||
        month is! String ||
        command['p_document'] is! Map ||
        command['p_expected_version'] is! int ||
        command['p_expected_version'] < 0 ||
        command['p_source_fingerprint'] is! String ||
        !_fingerprint.hasMatch(command['p_source_fingerprint'])) {
      throw const FormatException('保存内容を確認してください。');
    }
    final edit = _document(Map<String, dynamic>.from(command['p_document']));
    if (monthKey(edit.month) != month) {
      throw const FormatException('保存対象月を確認してください。');
    }
    // A timeout/unknown outcome is never automatically resent or replaced by a new command.
    final result = await _rpc(
      'save_line_historical_invoice_edit67',
      command,
    ).timeout(const Duration(seconds: 30));
    return _response(
      result,
      group,
      month,
      commandId: id,
      expectedDocument: command['p_document'],
    );
  }
}
