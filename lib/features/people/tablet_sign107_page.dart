import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:printing/printing.dart';

import '../document_warehouse/document_layout87.dart';
import '../document_warehouse/document_pdf87.dart';
import 'form_signature_pad105.dart';
import 'worker_document_repository.dart';
import 'tablet_receipt107_page.dart';
import 'role_sign110_page.dart';

typedef TabletRenderSubmit107 =
    Future<Map<String, dynamic>> Function(Map<String, dynamic> body);
typedef TabletDocumentPreview107 =
    Future<bool> Function(BuildContext context, TabletDocument107 document);

/// Validated immutable material received through the captured authenticated RPC.
class TabletDocument107 {
  TabletDocument107._(
    this.versionId,
    this.requirementId,
    this.name,
    this.person,
    this.source,
    this.elements,
    this.values,
  );
  final String versionId, requirementId, name, person;
  final Uint8List source;
  final List<DocumentElement87> elements;
  final Map<String, String> values;

  static TabletDocument107 parse(Map row, Map bundle, Map expected, int index) {
    final manifest = row['manifest'];
    if (manifest is! Map ||
        row['version_id'] != expected['version_id'] ||
        row['requirement_id'] != expected['requirement_id'] ||
        row['manifest_sha256'] != expected['manifest_sha256'] ||
        manifest['company_id'] != bundle['company_id'] ||
        manifest['worker_id'] != bundle['worker_id'] ||
        manifest['requirement_id'] != row['requirement_id'] ||
        manifest['stage'] != 'provisionally_signed' ||
        row['layout'] is! List ||
        row['values'] is! Map) {
      throw const FormatException('本人と書類の版が一致しません。');
    }
    final encoded = row['original_pdf_base64'];
    if (encoded is! String || encoded.length > 30000000) {
      throw const FormatException('書類のサイズを確認してください。');
    }
    final source = base64Decode(encoded.replaceAll(RegExp(r'[\r\n\t ]'), ''));
    if (source.length < 20 ||
        sha256.convert(source).toString() != manifest['source_sha256']) {
      throw const FormatException('書類の原本が一致しません。');
    }
    final policy = manifest['field_policy_snapshot'];
    if (policy is! Map ||
        policy['reviewed'] != true ||
        policy['fields'] is! List ||
        !mapEquals(row['values'] as Map, manifest['values'] as Map?)) {
      throw const FormatException('確認済みの入力設定を取得できません。');
    }
    final elements = [
      for (final e in row['layout'] as List)
        DocumentElement87.parse({
          ...Map<String, dynamic>.from(e as Map),
          'page': (e['page'] as int) - 1,
          'rotation': ((e['rotation'] as num?) ?? 0) * math.pi / 180,
        }),
    ];
    if (elements.any((e) => e.kind != 'text') ||
        elements.map((e) => e.id).toSet().length != elements.length) {
      throw const FormatException('会社で署名用原本の準備を確認してください。');
    }
    final fields = (policy['fields'] as List)
        .map((f) => (f as Map)['key'])
        .toList();
    final values = Map<String, String>.from(row['values'] as Map);
    if (fields.toSet().length != fields.length ||
        values.length != fields.length ||
        values.keys.any((key) => !fields.contains(key)) ||
        fields.any((key) => !elements.any((e) => e.id == key))) {
      throw const FormatException('入力値と書類の欄が一致しません。');
    }
    final person = (manifest['identity_snapshot'] as Map?)?['worker.name'];
    if (person is! String || person.trim().isEmpty) {
      throw const FormatException('本人の氏名を確認できません。');
    }
    return TabletDocument107._(
      row['version_id'] as String,
      row['requirement_id'] as String,
      row['name'] as String? ?? '確認書類 ${index + 1}',
      person,
      source,
      [
        for (final e in elements)
          values.containsKey(e.id) ? e.copy(text: values[e.id]) : e,
      ],
      Map.unmodifiable(values),
    );
  }
}

class TabletBundle107 {
  TabletBundle107._(
    this.handoffId,
    this.manifestHash,
    this.workerId,
    this.documents,
    this.stage,
    this.receiptId,
    this.resumeAvailable,
  );
  final String handoffId, manifestHash, workerId, stage;
  final String? receiptId;
  final bool resumeAvailable;
  final List<TabletDocument107> documents;
  String get person => documents.first.person;
  factory TabletBundle107.parse(Map row, String companyId) {
    final manifest = row['manifest'];
    final stage = row['stage'], receipt = row['receipt_id'];
    if (row['contract_version'] != 1 ||
        row['company_id'] != companyId ||
        !{
          'awaiting_company_ipad',
          'awaiting_trusted_render',
          'employee_signed_waiting_other_signers',
          'finally_registered',
          'needs_reconfirmation',
        }.contains(stage) ||
        (receipt != null && (receipt is! String || receipt.isEmpty)) ||
        (row['resume_available'] != null && row['resume_available'] is! bool) ||
        (row['resume_available'] == true &&
            (row['capture_id'] is! String ||
                (row['capture_id'] as String).isEmpty)) ||
        ({
              'employee_signed_waiting_other_signers',
              'finally_registered',
            }.contains(stage) &&
            receipt == null) ||
        (stage == 'finally_registered' && row['finally_registered'] == false) ||
        row['handoff_id'] is! String ||
        !RegExp(
          r'^[a-f0-9]{64}$',
        ).hasMatch(row['manifest_sha256']?.toString() ?? '') ||
        manifest is! Map ||
        manifest['company_id'] != companyId ||
        manifest['worker_id'] != row['worker_id'] ||
        manifest['versions'] is! List ||
        row['documents'] is! List) {
      throw const FormatException('引き継ぎ内容を確認できません。');
    }
    final versions = manifest['versions'] as List,
        docs = row['documents'] as List;
    if (versions.isEmpty ||
        versions.length > 20 ||
        versions.length != docs.length) {
      throw const FormatException('引き継ぐ書類の件数が一致しません。');
    }
    var encodedBytes = 0;
    for (final doc in docs) {
      if (doc is! Map || doc['original_pdf_base64'] is! String) {
        throw const FormatException('書類の原本を確認できません。');
      }
      encodedBytes += (doc['original_pdf_base64'] as String).length;
    }
    if (encodedBytes > 58000000) {
      throw const FormatException('書類が多すぎます。本人の画面で件数を分けて引き継いでください。');
    }
    final parsed = [
      for (var i = 0; i < docs.length; i++)
        TabletDocument107.parse(
          docs[i] as Map,
          manifest,
          versions[i] as Map,
          i,
        ),
    ];
    if (parsed.map((d) => d.versionId).toSet().length != parsed.length ||
        parsed.any((d) => d.person != parsed.first.person)) {
      throw const FormatException('別の本人の書類が含まれています。');
    }
    return TabletBundle107._(
      row['handoff_id'] as String,
      row['manifest_sha256'] as String,
      row['worker_id'] as String,
      List.unmodifiable(parsed),
      stage as String,
      receipt as String?,
      row['resume_available'] == true,
    );
  }
}

class TabletSign107Page extends StatefulWidget {
  const TabletSign107Page({
    super.key,
    required this.repository,
    required this.companyId,
    required this.submit,
    this.initialHandoffId,
    this.previewForTesting,
    this.captureForTesting,
  });
  final WorkerDocumentRepository repository;
  final String companyId;
  final String? initialHandoffId;
  final TabletRenderSubmit107 submit;
  @visibleForTesting
  final TabletDocumentPreview107? previewForTesting;
  @visibleForTesting
  final Future<FormInk105?> Function(BuildContext, String)? captureForTesting;
  @override
  State<TabletSign107Page> createState() => _TabletSign107PageState();
}

class _TabletSign107PageState extends State<TabletSign107Page> {
  final _code = TextEditingController();
  TabletBundle107? _bundle;
  final _reviewed = <String>{};
  bool _witness = false, _busy = true, _resumeAvailable = false;
  String? _error, _stage, _receiptId;
  Map<String, dynamic>? _pending;
  bool Function()? _lease;
  StreamSubscription<Object?>? _auth;
  int _generation = 0;
  bool get _current => mounted && (_lease?.call() ?? false);
  bool get _final => _stage == 'finally_registered' && _receiptId != null;
  @override
  void initState() {
    super.initState();
    _initialize();
  }

  @override
  void dispose() {
    _generation++;
    _auth?.cancel();
    _code.dispose();
    super.dispose();
  }

  void _check() {
    if (!_current) throw StateError('ログイン情報が変更されました。');
  }

  Future<void> _initialize() async {
    try {
      _lease = await widget.repository.captureAttachmentReadScope();
      _check();
      _auth = widget.repository.attachmentAuthChanges.listen((_) {
        if (!_current && mounted) {
          final ownRoute = ModalRoute.of(context);
          if (ownRoute != null) {
            Navigator.of(
              context,
            ).popUntil((route) => identical(route, ownRoute));
          }
          _clear();
          setState(() => _error = 'ログイン情報が変更されました。会社の管理者で画面を開き直してください。');
        }
      });
      if (widget.initialHandoffId != null) {
        await _openBundle('tablet_read', {
          'handoff_id': widget.initialHandoffId,
        });
      }
      if (mounted) setState(() => _busy = false);
    } catch (_) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = '会社のログイン状態を確認できません。画面を開き直してください。';
        });
      }
    }
  }

  void _clear() {
    _generation++;
    _code.clear();
    _bundle = null;
    _reviewed.clear();
    _witness = false;
    _pending = null;
    _stage = null;
    _receiptId = null;
    _resumeAvailable = false;
    _busy = false;
    _error = null;
  }

  Future<void> _claim() async {
    final code = _code.text.trim();
    if (!RegExp(r'^[A-Za-z0-9_-]{43}$').hasMatch(code)) {
      setState(() => _error = '本人の画面に表示された引き継ぎコードを貼り付けてください。');
      return;
    }
    await _openBundle('tablet_claim', {'code': code});
  }

  Future<void> _openBundle(String action, Map<String, dynamic> value) async {
    final generation = ++_generation;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      _check();
      final raw = await widget.repository.warehouseRequest104(action, value);
      _check();
      if (action == 'tablet_read' && raw['handoff_id'] != value['handoff_id']) {
        throw const FormatException('指定した署名記録と一致しません。');
      }
      final bundle = TabletBundle107.parse(raw, widget.companyId);
      if (generation != _generation) return;
      setState(() {
        _bundle = bundle;
        _code.clear();
        _reviewed.clear();
        _witness = false;
        _pending = null;
        _stage = bundle.stage;
        _receiptId = bundle.receiptId;
        _resumeAvailable = bundle.resumeAvailable;
      });
    } catch (_) {
      if (mounted && generation == _generation) {
        setState(
          () => _error = '引き継ぎを開けません。コードの有効期限、所属会社、書類の変更、操作権限を確認してください。',
        );
      }
    } finally {
      if (mounted && generation == _generation) setState(() => _busy = false);
    }
  }

  Future<bool> _showPreview(TabletDocument107 doc) async {
    if (widget.previewForTesting case final preview?) {
      return preview(context, doc);
    }
    final pages = <DocumentPage87>[];
    await for (final page in DocumentPdf87.pages(doc.source)) {
      _check();
      pages.add(page);
    }
    _check();
    final pdf = await DocumentPdf87.flatten(pages, doc.elements, {});
    _check();
    if (!mounted) return false;
    return await Navigator.of(context).push<bool>(
          MaterialPageRoute(
            builder: (context) => Scaffold(
              appBar: AppBar(title: Text(doc.name)),
              body: PdfPreview(
                build: (_) => pdf,
                canChangePageFormat: false,
                canChangeOrientation: false,
                allowPrinting: false,
                allowSharing: false,
              ),
              bottomNavigationBar: SafeArea(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: FilledButton(
                    onPressed: () => Navigator.pop(context, true),
                    child: const Text('本人が書類本文と入力内容を確認しました'),
                  ),
                ),
              ),
            ),
          ),
        ) ??
        false;
  }

  Future<void> _review(TabletDocument107 doc) async {
    final generation = _generation;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      _check();
      final accepted = await _showPreview(doc);
      _check();
      if (generation == _generation && accepted) {
        setState(() => _reviewed.add(doc.versionId));
      }
    } catch (_) {
      if (mounted && generation == _generation) {
        setState(() => _error = '書類を表示できませんでした。原本と入力内容を確認してください。');
      }
    } finally {
      if (mounted && generation == _generation) setState(() => _busy = false);
    }
  }

  Future<void> _sign() async {
    final bundle = _bundle;
    if (bundle == null ||
        _receiptId != null ||
        _resumeAvailable ||
        _pending != null ||
        _stage != 'awaiting_company_ipad' ||
        _reviewed.length != bundle.documents.length ||
        !_witness) {
      return;
    }
    final generation = _generation;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      _check();
      // Fresh authority read invalidates an earlier preview if any bundle changed.
      final fresh = TabletBundle107.parse(
        await widget.repository.warehouseRequest104('tablet_read', {
          'handoff_id': bundle.handoffId,
        }),
        widget.companyId,
      );
      _check();
      if (fresh.manifestHash != bundle.manifestHash ||
          generation != _generation) {
        throw StateError('書類が変更されました。');
      }
      if (!mounted) return;
      final ink = widget.captureForTesting != null
          ? await widget.captureForTesting!(context, bundle.person)
          : await Navigator.of(context).push<FormInk105>(
              MaterialPageRoute(
                builder: (_) =>
                    FormSignaturePad105(name: bundle.person, penOnly: true),
              ),
            );
      _check();
      if (ink == null || generation != _generation) return;
      final random = math.Random.secure();
      _pending = {
        'handoff_id': bundle.handoffId,
        'expected_manifest_sha256': bundle.manifestHash,
        'operation_id': widget.repository.warehouseOperation104(),
        'render_token': base64Url
            .encode(List<int>.generate(32, (_) => random.nextInt(256)))
            .replaceAll('=', ''),
        'explicit_confirmation': true,
        'host_witness_confirmation': true,
        'capture_method': 'company_witnessed_pen_input',
        'final_strokes': ink.json,
        'final_png_base64': base64Encode(ink.png),
      };
      setState(() => _stage = 'awaiting_trusted_render');
      await _submit();
    } catch (_) {
      if (mounted && generation == _generation) {
        setState(() => _error = '本サインの保存結果を確認できません。再署名前に保存結果を確認してください。');
      }
    } finally {
      if (mounted && generation == _generation) setState(() => _busy = false);
    }
  }

  void _acceptResult(Map<String, dynamic> row) {
    final stage = row['stage'], receipt = row['receipt_id'];
    if (row['contract_version'] != 1 ||
        row['company_id'] != widget.companyId ||
        row['handoff_id'] != _bundle?.handoffId ||
        row['worker_id'] != _bundle?.workerId ||
        stage is! String ||
        !{
          'awaiting_trusted_render',
          'finally_registered',
          'employee_signed_waiting_other_signers',
          'needs_reconfirmation',
        }.contains(stage) ||
        (receipt != null && (receipt is! String || receipt.isEmpty)) ||
        ({
              'finally_registered',
              'employee_signed_waiting_other_signers',
            }.contains(stage) &&
            receipt == null) ||
        (stage == 'finally_registered' && row['finally_registered'] == false)) {
      throw const FormatException('保存結果の本人と書類を確認できません。');
    }
    setState(() {
      _stage = stage;
      _receiptId = receipt as String?;
      _error = null;
      if (_final || stage == 'employee_signed_waiting_other_signers') {
        _pending = null;
      }
    });
  }

  Future<void> _submit() async {
    _check();
    final body = _pending;
    if (body == null) return;
    final result = await widget.submit(Map<String, dynamic>.from(body));
    _check();
    _acceptResult(result);
  }

  Future<void> _retry({bool statusOnly = false}) async {
    final bundle = _bundle;
    if (bundle == null) return;
    final generation = _generation;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      _check();
      final result = await widget.repository.warehouseRequest104(
        'tablet_result',
        {'handoff_id': bundle.handoffId},
      );
      _check();
      _acceptResult(result);
      if (!statusOnly && !_final && _stage == 'awaiting_trusted_render') {
        if (_pending == null && (_receiptId != null || _resumeAvailable)) {
          final random = math.Random.secure();
          _pending = {
            'resume': true,
            'handoff_id': bundle.handoffId,
            'operation_id': widget.repository.warehouseOperation104(),
            'render_token': base64Url
                .encode(List<int>.generate(32, (_) => random.nextInt(256)))
                .replaceAll('=', ''),
          };
        }
        if (_pending != null) await _submit();
      }
    } catch (_) {
      if (mounted && generation == _generation) {
        setState(() => _error = '保存結果を確認できません。署名を取り直さず、もう一度確認してください。');
      }
    } finally {
      if (mounted && generation == _generation) setState(() => _busy = false);
    }
  }

  Future<void> _openIndependentRoles110() async {
    final bundle = _bundle;
    if (bundle == null || !_current || _receiptId == null) return;
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => RoleSign110Page(
          repository: widget.repository,
          companyId: widget.companyId,
          handoffId: bundle.handoffId,
          submit: widget.repository.submitRole110,
        ),
      ),
    );
    if (_current) await _retry(statusOnly: true);
  }

  Future<void> _openReceipt() async {
    final bundle = _bundle;
    if (bundle == null || _receiptId == null || !_current) return;
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => TabletReceipt107Page(
          companyId: widget.companyId,
          workerId: bundle.workerId,
          load: () => widget.repository.warehouseRequest104(
            'tablet_read_receipt',
            {'handoff_id': bundle.handoffId},
          ),
          captureScope: widget.repository.captureAttachmentReadScope,
          authChanges: widget.repository.attachmentAuthChanges,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bundle = _bundle;
    return Scaffold(
      appBar: AppBar(title: const Text('会社のiPadで本サイン')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            if (bundle == null) ...[
              const Text(
                '従業員が仮登録後に発行した引き継ぎコードを入力します。本人がこのiPadで内容を確認し、Pencilで署名します。',
              ),
              TextField(
                controller: _code,
                enabled: !_busy && _current,
                autocorrect: false,
                enableSuggestions: false,
                decoration: const InputDecoration(
                  labelText: '引き継ぎコード',
                  helperText: 'コードをURLへ貼り付けないでください。',
                ),
                maxLength: 43,
              ),
              FilledButton(
                onPressed: _busy || !_current ? null : _claim,
                child: const Text('本人の書類を開く'),
              ),
            ] else ...[
              Text(
                bundle.person,
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              Text('対象書類 ${bundle.documents.length}件'),
              const Text('従業員本人にすべての書類を確認してもらってください。管理者は端末の操作担当として記録されます。'),
              for (final doc in bundle.documents)
                Card(
                  child: ListTile(
                    title: Text(doc.name),
                    subtitle: Text(
                      _reviewed.contains(doc.versionId)
                          ? '本人の内容確認済み'
                          : '内容確認待ち',
                    ),
                    trailing: OutlinedButton(
                      onPressed: _busy || _pending != null || _final
                          ? null
                          : () => _review(doc),
                      child: const Text('書類を確認'),
                    ),
                  ),
                ),
              if (_pending == null &&
                  !_final &&
                  _receiptId == null &&
                  !_resumeAvailable)
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  value: _witness,
                  onChanged: _busy
                      ? null
                      : (v) => setState(() => _witness = v == true),
                  title: const Text(
                    '本人が同席し、対象書類を確認したうえで自分の意思でPencil署名することを確認しました',
                  ),
                ),
              if (_stage != null)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  child: Text(switch (_stage) {
                    'finally_registered' => '本登録が完了しました。',
                    'employee_signed_waiting_other_signers' =>
                      '本人の本サインは保存済みです。保証人など、ほかの必要な署名・添付を待っています。',
                    'awaiting_trusted_render' =>
                      '本サインの保存処理中です。本登録の完了はまだ確認できていません。',
                    'needs_reconfirmation' =>
                      '書類が変更されました。本人の画面で確認・仮登録からやり直してください。',
                    _ => '仮登録した内容を確認して、本人が新しく本サインしてください。',
                  }, style: Theme.of(context).textTheme.titleMedium),
                ),
              if (_pending == null &&
                  _receiptId == null &&
                  !_resumeAvailable &&
                  _stage == 'awaiting_company_ipad')
                FilledButton(
                  onPressed:
                      _busy ||
                          !_current ||
                          !_witness ||
                          _reviewed.length != bundle.documents.length
                      ? null
                      : _sign,
                  child: const Text('本人がPencilで本サインする'),
                ),
              if (!_final &&
                  (_pending != null ||
                      _receiptId != null ||
                      _resumeAvailable)) ...[
                FilledButton(
                  onPressed: _busy || !_current
                      ? null
                      : () => _retry(statusOnly: true),
                  child: const Text('保存結果を確認'),
                ),
                if (_pending != null ||
                    ((_receiptId != null || _resumeAvailable) &&
                        _stage == 'awaiting_trusted_render'))
                  OutlinedButton(
                    onPressed: _busy || !_current ? null : () => _retry(),
                    child: Text(
                      _pending?['resume'] == true || _pending == null
                          ? '保存処理を再開'
                          : '同じ署名の保存を再試行',
                    ),
                  ),
              ],
              if (_receiptId != null &&
                  _stage == 'employee_signed_waiting_other_signers')
                OutlinedButton(
                  onPressed: _busy || !_current
                      ? null
                      : _openIndependentRoles110,
                  child: const Text('保証人等の署名を続ける'),
                ),
              if (_receiptId != null)
                OutlinedButton(
                  onPressed: _busy || !_current ? null : _openReceipt,
                  child: const Text('保存された本サインPDFを確認'),
                ),
              OutlinedButton(
                onPressed: _busy ? null : () => setState(_clear),
                child: const Text('情報を消去して次の人へ'),
              ),
            ],
            if (_busy)
              const Padding(
                padding: EdgeInsets.all(16),
                child: Center(child: CircularProgressIndicator()),
              ),
            if (_error != null)
              Text(
                _error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
          ],
        ),
      ),
    );
  }
}
