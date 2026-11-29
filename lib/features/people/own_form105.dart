import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import '../document_warehouse/document_layout87.dart';

/// The same normal authenticated boundary is used from initial guide and own
/// registration. No worker IDs supplied here are used to authorize an RPC.
abstract interface class OwnFormGateway105 {
  Future<Map<String, dynamic>> formRequest105(
    String action, [
    Map<String, dynamic> value = const {},
  ]);
  Future<Uint8List> formSource105(String assetId, String companyId);
  Future<bool Function()> captureFormScope105();
  Stream<Object?> get formAuthChanges105;
  String formOperation105();
}

class OwnFormField105 {
  OwnFormField105(Map row)
    : key = row['key'] as String,
      label = row['label'] as String,
      owner = row['owner'] as String,
      kind = row['kind'] as String,
      required = row['required'] as bool,
      source = row['autofill_source'] as String?,
      companyValue = row['company_value'] as String?,
      options = List<String>.from(row['options'] as List? ?? const []) {
    if (key.isEmpty ||
        label.trim().isEmpty ||
        !{'company', 'employee'}.contains(owner) ||
        !{'text', 'date', 'money', 'choice'}.contains(kind) ||
        (source?.startsWith('company.') == true && owner != 'company') ||
        (kind == 'choice' &&
            (options.isEmpty || options.toSet().length != options.length))) {
      throw const FormatException('入力欄の設定を確認できません。');
    }
  }
  final String key, label, owner, kind;
  final bool required;
  final String? source, companyValue;
  final List<String> options;
  bool get editable => owner == 'employee';
  String initial(Map values, Map autofill, {String layoutText = ''}) =>
      owner == 'company'
      ? companyValue ?? (autofill[source] as String? ?? '')
      : values[key] as String? ??
            autofill[source] as String? ??
            (source == null && kind == 'choice' && options.contains(layoutText)
                ? layoutText
                : '');
  String? validate(String value) {
    if (value.trim().isEmpty) return required ? '$labelを入力してください。' : null;
    if (value.length > 4000) return '$labelが長すぎます。';
    if (kind == 'choice' && !options.contains(value)) return '$labelを選択してください。';
    if (kind == 'money' &&
        !RegExp(r'^[0-9]{1,12}(?:\.[0-9]{1,2})?$').hasMatch(value)) {
      return '$labelは半角数字で入力してください。';
    }
    if (kind == 'date') {
      final d = DateTime.tryParse(value);
      if (d == null ||
          d.year < 1 ||
          !RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(value) ||
          '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}' !=
              value) {
        return '$labelは年月日を確認してください。';
      }
    }
    return null;
  }
}

class OwnForm105 {
  OwnForm105._(this.receipt, this.elements, this.fields, this.initialValues);
  factory OwnForm105.parse(
    Map<String, dynamic> row, {
    required String companyId,
    required String workerId,
    required String requirementId,
  }) {
    if (row['contract_version'] != 1 ||
        row['company_id'] != companyId ||
        row['worker_id'] != workerId ||
        row['requirement_id'] != requirementId ||
        row['revision'] is! int ||
        row['binding_revision'] is! int ||
        row['template_version'] is! int ||
        row['template_id'] is! String ||
        row['source_asset_id'] is! String ||
        !RegExp(
          r'^[a-f0-9]{64}$',
        ).hasMatch(row['source_sha256']?.toString() ?? '') ||
        row['layout'] is! List ||
        row['page_geometry'] is! List ||
        row['autofill'] is! Map ||
        row['values'] is! Map) {
      throw const FormatException('本人と書類の情報を確認できません。');
    }
    final policy = row['field_policy'];
    if (policy is! Map ||
        policy['reviewed'] != true ||
        policy['fields'] is! List) {
      throw const FormatException('会社の入力欄設定が未完了です。');
    }
    final elements = [
      for (final e in row['layout'] as List)
        DocumentElement87.parse({
          ...Map<String, dynamic>.from(e as Map),
          'page': (e['page'] as int) - 1,
          'rotation': ((e['rotation'] as num?) ?? 0) * math.pi / 180,
        }),
    ];
    final ids = elements.map((e) => e.id).toSet();
    if (ids.length != elements.length ||
        elements.any((e) => e.kind != 'text')) {
      throw const FormatException('この書式は会社で署名用PDFの準備が必要です。');
    }
    final fields = [
      for (final f in policy['fields'] as List) OwnFormField105(f as Map),
    ];
    if (fields.length > 256 ||
        fields.map((f) => f.key).toSet().length != fields.length ||
        fields.any((f) => !ids.contains(f.key))) {
      throw const FormatException('書式と入力欄が一致しません。');
    }
    final geometry = row['page_geometry'] as List;
    for (final e in elements) {
      if (e.page >= geometry.length || geometry[e.page] is! Map) {
        throw const FormatException('ページを確認できません。');
      }
      final g = geometry[e.page] as Map;
      if (g['width'] is! num ||
          g['height'] is! num ||
          e.x + e.width > (g['width'] as num) ||
          e.y + e.height > (g['height'] as num)) {
        throw const FormatException('入力欄が用紙の範囲外です。');
      }
    }
    final values = {
      for (final f in fields)
        f.key: f.initial(
          row['values'] as Map,
          row['autofill'] as Map,
          layoutText: elements.firstWhere((e) => e.id == f.key).text,
        ),
    };
    return OwnForm105._(
      Map.unmodifiable(jsonDecode(jsonEncode(row)) as Map<String, dynamic>),
      List.unmodifiable(elements),
      List.unmodifiable(fields),
      Map.unmodifiable(values),
    );
  }
  final Map<String, dynamic> receipt;
  final List<DocumentElement87> elements;
  final List<OwnFormField105> fields;
  final Map<String, String> initialValues;
  String get name => receipt['name'] as String? ?? '会社の指定書類';
  String get person =>
      (receipt['autofill'] as Map)['worker.name'] as String? ?? '';
  List<DocumentElement87> filled(Map<String, String> values) => [
    for (final e in elements)
      initialValues.containsKey(e.id)
          ? e.copy(text: values[e.id] ?? initialValues[e.id])
          : e,
  ];
  void verifyOriginal(Uint8List source) {
    if (sha256.convert(source).toString() != receipt['source_sha256']) {
      throw const FormatException('倉庫の原本と一致しません。再読み込みしてください。');
    }
  }

  Map<String, String> validated(Map<String, String> values) {
    if (values.length != fields.length ||
        values.keys.any((k) => !initialValues.containsKey(k))) {
      throw const FormatException('入力欄が一致しません。');
    }
    for (final f in fields) {
      final value = values[f.key]!;
      if (!f.editable && value != initialValues[f.key]) {
        throw const FormatException('会社が設定した内容は変更できません。');
      }
      final error = f.validate(value);
      if (error != null) throw FormatException(error);
    }
    return Map.unmodifiable(values);
  }
}

String ownFormStageLabel105(String? stage) => switch (stage) {
  'not_started' => '確認・入力待ち',
  'needs_age_confirmation' => 'プロフィールの生年月日を確認',
  'awaiting_trusted_render' => '本サイン済み・保存結果の確認待ち',
  'provisionally_signed' => '仮登録済み・会社で本サイン待ち',
  'awaiting_company_ipad' => '会社のiPadへ引き継ぎ済み・本サイン待ち',
  'employee_signed_waiting_other_signers' => '本人の本サイン済み・保証人等の手続き待ち',
  'finally_registered' => '本登録済み',
  'needs_reconfirmation' => '書類が変更されました・再確認が必要',
  _ => '登録状況を確認',
};

/// Match the exact current immutable provisional version, never just its name.
List<Map<String, dynamic>> mergeTabletWorkspace107(
  List<Map<String, dynamic>> forms,
  List raw,
) {
  const stages = {
    'awaiting_company_ipad',
    'awaiting_trusted_render',
    'employee_signed_waiting_other_signers',
    'finally_registered',
    'needs_reconfirmation',
    'revoked',
  };
  final byVersion = <String, Map<String, dynamic>>{};
  for (final item in raw) {
    if (item is! Map ||
        item['requirement_id'] is! String ||
        item['version_id'] is! String ||
        item['handoff_id'] is! String ||
        !stages.contains(item['stage'])) {
      throw const FormatException('本サインの状況を確認できません。');
    }
    final key = '${item['requirement_id']}/${item['version_id']}';
    if (byVersion.containsKey(key)) {
      throw const FormatException('本サインの状況が重複しています。');
    }
    byVersion[key] = Map<String, dynamic>.from(item);
  }
  return [
    for (final form in forms)
      if (form['stage'] == 'needs_age_confirmation')
        {...form}
      else if (byVersion['${form['requirement_id']}/${form['version_id']}']
          case final tablet?)
        {
          ...form,
          'handoff_id': tablet['handoff_id'],
          'receipt_id': tablet['receipt_id'],
          'stage': tablet['stage'] == 'revoked'
              ? 'provisionally_signed'
              : tablet['stage'],
        }
      else
        {...form},
  ];
}
