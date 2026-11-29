import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:file_picker/file_picker.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:printing/printing.dart';

import '../document_warehouse/document_layout87.dart';
import '../document_warehouse/document_pdf87.dart';
import 'form_signature_pad105.dart';
import 'tablet_sign107_page.dart';
import 'worker_document_repository.dart';

typedef RoleSubmit110 =
    Future<Map<String, dynamic>> Function(Map<String, dynamic> body);

class RoleIdentityFile110 {
  RoleIdentityFile110(this.name, this.bytes) {
    if (bytes.length < 50 || bytes.length > 8388608) {
      throw const FormatException('身分証ファイルは8MB以下で選択してください。');
    }
    if (bytes.length >= 8 &&
        listEquals(bytes.sublist(0, 8), [137, 80, 78, 71, 13, 10, 26, 10])) {
      mime = 'image/png';
    } else if (listEquals(bytes.sublist(0, 3), [255, 216, 255])) {
      mime = 'image/jpeg';
    } else if (utf8.decode(bytes.sublist(0, 5), allowMalformed: true) ==
        '%PDF-') {
      mime = 'application/pdf';
    } else {
      throw const FormatException('身分証はPNG、JPEG、PDFで選択してください。');
    }
  }
  final String name;
  final Uint8List bytes;
  late final String mime;
}

class RoleSession110 {
  RoleSession110._(
    this.invitationId,
    this.manifestHash,
    this.workerId,
    this.role,
    this.identityRequired,
    this.document,
  );
  final String invitationId, manifestHash, workerId, role;
  final bool identityRequired;
  final TabletDocument107 document;
  static const labels = {
    'guarantor': '保証人',
    'guardian': '親権者等',
    'company': '会社の発行者',
  };
  factory RoleSession110.parse(Map row, String companyId) {
    final manifest = row['manifest'], source = row['source_document'];
    final role = row['signer_role'];
    if (row['contract_version'] != 1 ||
        row['company_id'] != companyId ||
        row['invitation_id'] is! String ||
        row['stage'] != 'awaiting_independent_signer' ||
        !RegExp(
          r'^[a-f0-9]{64}$',
        ).hasMatch(row['manifest_sha256']?.toString() ?? '') ||
        !labels.containsKey(role) ||
        row['identity_required'] is! bool ||
        (role == 'guarantor' && row['identity_required'] != true) ||
        manifest is! Map ||
        source is! Map ||
        manifest['company_id'] != companyId ||
        manifest['worker_id'] != row['worker_id'] ||
        manifest['signer_role'] != role ||
        manifest['version_id'] != row['version_id'] ||
        manifest['version_manifest_sha256'] != source['manifest_sha256'] ||
        source['manifest'] is! Map) {
      throw const FormatException('署名者と対象書類の情報を確認できません。');
    }
    final docManifest = source['manifest'] as Map;
    final doc = TabletDocument107.parse(
      {
        ...source,
        'version_id': row['version_id'],
        'requirement_id': docManifest['requirement_id'],
        'name': row['name'] ?? '対象書類',
      },
      manifest,
      {
        'version_id': row['version_id'],
        'requirement_id': docManifest['requirement_id'],
        'manifest_sha256': source['manifest_sha256'],
      },
      0,
    );
    return RoleSession110._(
      row['invitation_id'] as String,
      row['manifest_sha256'] as String,
      row['worker_id'] as String,
      role as String,
      row['identity_required'] as bool,
      doc,
    );
  }
  String? validateIdentity(
    Map<String, String> identity,
    RoleIdentityFile110? file,
  ) {
    if (identity['name']?.trim().isNotEmpty != true) {
      return '署名者ご本人の氏名を入力してください。';
    }
    if (role != 'company' && identity['address']?.trim().isNotEmpty != true) {
      return '署名者ご本人の住所を入力してください。';
    }
    if (identity.values.any((v) => v.length > 1000)) {
      return '本人情報は各項目1000文字以下で入力してください。';
    }
    if (identityRequired &&
        (file == null ||
            identity['identity_document_type']?.trim().isNotEmpty != true)) {
      return '署名者ご本人の身分証と、身分証の種類を登録してください。';
    }
    return null;
  }
}

Uint8List verifiedRoleReceipt110(
  Map row,
  RoleSession110 session,
  String companyId,
) {
  final manifest = row['manifest'];
  if (row['contract_version'] != 1 ||
      row['company_id'] != companyId ||
      row['worker_id'] != session.workerId ||
      row['invitation_id'] != session.invitationId ||
      row['signer_role'] != session.role ||
      row['stage'] != 'independent_signer_recorded' ||
      row['receipt_id'] is! String ||
      (row['receipt_id'] as String).isEmpty ||
      !RegExp(
        r'^[a-f0-9]{64}$',
      ).hasMatch(row['manifest_sha256']?.toString() ?? '') ||
      manifest is! Map ||
      manifest['company_id'] != companyId ||
      manifest['worker_id'] != session.workerId ||
      manifest['signer_role'] != session.role ||
      manifest['version_id'] != session.document.versionId ||
      manifest['pdf_sha256'] != row['pdf_sha256'] ||
      row['pdf_base64'] is! String ||
      (row['pdf_base64'] as String).length > 30000000) {
    throw const FormatException('保存された署名の対象を確認できません。');
  }
  final bytes = base64Decode(
    (row['pdf_base64'] as String).replaceAll(RegExp(r'[\r\n\t ]'), ''),
  );
  if (bytes.length < 20 ||
      bytes.length > 20971520 ||
      ascii.decode(bytes.sublist(0, 5), allowInvalid: true) != '%PDF-' ||
      sha256.convert(bytes).toString() != row['pdf_sha256']) {
    throw const FormatException('保存された署名PDFが一致しません。');
  }
  return bytes;
}

class RoleSign110Page extends StatefulWidget {
  const RoleSign110Page({
    super.key,
    required this.repository,
    required this.companyId,
    required this.submit,
    this.handoffId,
    this.previewForTesting,
    this.captureForTesting,
    this.pickIdentityForTesting,
  });
  final WorkerDocumentRepository repository;
  final String companyId;
  final String? handoffId;
  final RoleSubmit110 submit;
  @visibleForTesting
  final TabletDocumentPreview107? previewForTesting;
  @visibleForTesting
  final Future<FormInk105?> Function(BuildContext, String)? captureForTesting;
  @visibleForTesting
  final Future<RoleIdentityFile110?> Function()? pickIdentityForTesting;
  @override
  State<RoleSign110Page> createState() => _RoleSign110PageState();
}

class _RoleSign110PageState extends State<RoleSign110Page> {
  final _code = TextEditingController();
  final _identity = {
    for (final key in [
      'name',
      'address',
      'phone',
      'relationship',
      'identity_document_type',
    ])
      key: TextEditingController(),
  };
  RoleSession110? _session;
  RoleIdentityFile110? _id;
  List<Map<String, dynamic>> _roles = [];
  Map<String, dynamic>? _pending, _prepareBody;
  String? _error, _stage, _receipt, _workspacePerson;
  bool _documentCompleted = false;
  bool _reviewed = false,
      _signerConfirmed = false,
      _witness = false,
      _issuer = false,
      _busy = true;
  bool Function()? _lease;
  StreamSubscription<Object?>? _auth;
  int _generation = 0;
  bool get _current => mounted && (_lease?.call() ?? false);
  void _check() {
    if (!_current) throw StateError('ログイン情報が変更されました。');
  }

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
    for (final c in _identity.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _initialize() async {
    try {
      _lease = await widget.repository.captureAttachmentReadScope();
      _check();
      _auth = widget.repository.attachmentAuthChanges.listen((_) {
        if (!_current && mounted) {
          final route = ModalRoute.of(context);
          if (route != null) {
            Navigator.of(context).popUntil((r) => identical(r, route));
          }
          _reset(clearWorkspace: true);
          setState(() => _error = 'ログイン状態が変更されました。会社のアカウントで開き直してください。');
        }
      });
      if (widget.handoffId != null) await _loadRoles();
      if (mounted) setState(() => _busy = false);
    } catch (_) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = '署名手続きを開けません。ログインと会社の権限を確認してください。';
        });
      }
    }
  }

  Future<void> _loadRoles() async {
    final result = await widget.repository.warehouseRequest104(
      'role_workspace',
      {'handoff_id': widget.handoffId},
    );
    _check();
    if (result['contract_version'] != 1 ||
        result['company_id'] != widget.companyId ||
        result['roles'] is! List) {
      throw const FormatException();
    }
    final rows = (result['roles'] as List)
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();
    if (rows.any(
      (r) =>
          !RoleSession110.labels.containsKey(r['signer_role']) ||
          r['version_id'] is! String,
    )) {
      throw const FormatException();
    }
    if (mounted) {
      setState(() {
        _roles = rows;
        _workspacePerson = result['worker_name'] as String?;
      });
    }
  }

  void _reset({bool clearWorkspace = false}) {
    _generation++;
    _session = null;
    _id = null;
    _pending = null;
    _prepareBody = null;
    if (clearWorkspace) {
      _roles = [];
      _workspacePerson = null;
    }
    _stage = null;
    _receipt = null;
    _documentCompleted = false;
    _reviewed = false;
    _signerConfirmed = false;
    _witness = false;
    _issuer = false;
    _error = null;
    _busy = false;
    _code.clear();
    for (final c in _identity.values) {
      c.clear();
    }
  }

  Future<void> _open({Map<String, dynamic>? role}) async {
    final code = _code.text.trim();
    if (role == null && !RegExp(r'^[A-Za-z0-9_-]{43}$').hasMatch(code)) {
      setState(() => _error = '署名者用の引き継ぎコードを貼り付けてください。');
      return;
    }
    final generation = ++_generation;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      _check();
      if (role != null &&
          (_prepareBody?['version_id'] != role['version_id'] ||
              _prepareBody?['signer_role'] != role['signer_role'])) {
        final random = math.Random.secure();
        _prepareBody = {
          'handoff_id': widget.handoffId,
          'version_id': role['version_id'],
          'signer_role': role['signer_role'],
          'code': base64Url
              .encode(List<int>.generate(32, (_) => random.nextInt(256)))
              .replaceAll('=', ''),
        };
      }
      final result = role == null
          ? await widget.repository.warehouseRequest104('role_claim', {
              'code': code,
            })
          : await widget.repository.warehouseRequest104(
              'role_prepare',
              Map<String, dynamic>.from(_prepareBody!),
            );
      _check();
      final session = RoleSession110.parse(result, widget.companyId);
      if (generation != _generation) return;
      setState(() {
        _session = session;
        _stage = result['stage'] as String;
        _code.clear();
        _reviewed = false;
        _signerConfirmed = false;
        _witness = false;
        _issuer = false;
        _id = null;
        _pending = null;
        _receipt = null;
        for (final c in _identity.values) {
          c.clear();
        }
      });
    } catch (_) {
      if (mounted && generation == _generation) {
        setState(
          () => _error = '署名用書類を開けません。会社、期限、書類の変更、必要な署名者、操作権限を確認してください。',
        );
      }
    } finally {
      if (mounted && generation == _generation) setState(() => _busy = false);
    }
  }

  Future<void> _review() async {
    final session = _session;
    if (session == null) return;
    final generation = _generation;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      _check();
      bool accepted;
      if (widget.previewForTesting case final preview?) {
        accepted = await preview(context, session.document);
      } else {
        final pages = <DocumentPage87>[];
        await for (final page in DocumentPdf87.pages(session.document.source)) {
          _check();
          pages.add(page);
        }
        final pdf = await DocumentPdf87.flatten(
          pages,
          session.document.elements,
          {},
        );
        _check();
        if (!mounted) return;
        accepted =
            await Navigator.of(context).push<bool>(
              MaterialPageRoute(
                builder: (context) => Scaffold(
                  appBar: AppBar(
                    title: Text(
                      '${RoleSession110.labels[session.role]}が対象書類を確認',
                    ),
                  ),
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
                        child: const Text('署名者本人が内容を確認しました'),
                      ),
                    ),
                  ),
                ),
              ),
            ) ??
            false;
      }
      _check();
      if (generation == _generation && accepted) {
        setState(() => _reviewed = true);
      }
    } catch (_) {
      if (mounted && generation == _generation) {
        setState(() => _error = '原本を表示できませんでした。書類と入力内容を確認してください。');
      }
    } finally {
      if (mounted && generation == _generation) setState(() => _busy = false);
    }
  }

  Future<void> _pickIdentity() async {
    final generation = _generation;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      _check();
      RoleIdentityFile110? file;
      if (widget.pickIdentityForTesting case final pick?) {
        file = await pick();
      } else {
        final result = await FilePicker.pickFile(
          type: FileType.custom,
          allowedExtensions: ['png', 'jpg', 'jpeg', 'pdf'],
        );
        if (result != null) {
          file = RoleIdentityFile110(result.name, await result.readAsBytes());
        }
      }
      _check();
      if (generation == _generation && file != null) {
        setState(() {
          _id = file;
          _signerConfirmed = false;
          _witness = false;
          _issuer = false;
        });
      }
    } catch (_) {
      if (mounted && generation == _generation) {
        setState(() => _error = '身分証を選択できません。PNG、JPEG、PDFの8MB以下のファイルを選んでください。');
      }
    } finally {
      if (mounted && generation == _generation) setState(() => _busy = false);
    }
  }

  Map<String, String> _identityValues() => {
    for (final e in _identity.entries)
      if (e.value.text.trim().isNotEmpty) e.key: e.value.text.trim(),
  };
  Future<void> _sign() async {
    final session = _session;
    if (session == null ||
        !_reviewed ||
        !_signerConfirmed ||
        !_witness ||
        (session.role == 'company' && !_issuer)) {
      return;
    }
    final identity = _identityValues();
    final error = session.validateIdentity(identity, _id);
    if (error != null) {
      setState(() => _error = error);
      return;
    }
    final generation = _generation;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      _check();
      final fresh = RoleSession110.parse(
        await widget.repository.warehouseRequest104('role_read', {
          'invitation_id': session.invitationId,
        }),
        widget.companyId,
      );
      _check();
      if (fresh.manifestHash != session.manifestHash ||
          fresh.role != session.role ||
          generation != _generation) {
        throw const FormatException('書類が変更されました。');
      }
      if (!mounted) return;
      final ink = widget.captureForTesting != null
          ? await widget.captureForTesting!(context, identity['name']!)
          : await Navigator.of(context).push<FormInk105>(
              MaterialPageRoute(
                builder: (_) => FormSignaturePad105(
                  name:
                      '${RoleSession110.labels[session.role]} ${identity['name']}',
                  penOnly: true,
                ),
              ),
            );
      _check();
      if (ink == null || generation != _generation) return;
      final random = math.Random.secure();
      _pending = {
        'invitation_id': session.invitationId,
        'operation_id': widget.repository.warehouseOperation104(),
        'expected_manifest_sha256': session.manifestHash,
        'render_token': base64Url
            .encode(List<int>.generate(32, (_) => random.nextInt(256)))
            .replaceAll('=', ''),
        'explicit_signer_confirmation': true,
        'host_witness_confirmation': true,
        if (session.role == 'company') 'company_issuer_self_confirmation': true,
        'declared_identity': identity,
        'strokes': ink.json,
        'png_base64': base64Encode(ink.png),
        if (_id != null) 'identity_base64': base64Encode(_id!.bytes),
        if (_id != null) 'identity_mime': _id!.mime,
      };
      setState(() => _stage = 'awaiting_trusted_render');
      await _submit();
    } catch (_) {
      if (mounted && generation == _generation) {
        setState(() => _error = '署名の保存結果を確認できません。署名を取り直さず、保存結果を確認してください。');
      }
    } finally {
      if (mounted && generation == _generation) setState(() => _busy = false);
    }
  }

  void _accept(Map result, {bool submitted = false}) {
    final session = _session, stage = result['stage'];

    if (session == null ||
        result['contract_version'] != 1 ||
        result['company_id'] != widget.companyId ||
        result['worker_id'] != session.workerId ||
        result['invitation_id'] != session.invitationId ||
        (result['signer_role'] != null &&
            result['signer_role'] != session.role) ||
        !{
          'awaiting_independent_signer',
          'awaiting_trusted_render',
          'independent_signer_recorded',
          'finally_registered',
          'needs_reconfirmation',
        }.contains(stage) ||
        ({
              'independent_signer_recorded',
              'finally_registered',
            }.contains(stage) &&
            (result['receipt_id'] is! String ||
                (result['receipt_id'] as String).isEmpty)) ||
        (stage == 'finally_registered' &&
            (result['document_completed'] != true ||
                result['aggregate_receipt_id'] is! String ||
                (result['aggregate_receipt_id'] as String).isEmpty))) {
      throw const FormatException('署名の保存結果を確認できません。');
    }
    setState(() {
      _stage = stage as String;
      _documentCompleted = stage == 'finally_registered';
      _receipt = result['receipt_id'] as String?;
      _error = null;
      if (_receipt != null) {
        if (_documentCompleted || submitted || _pending?['resume'] != true) {
          _pending = null;
        }
        _id = null;
      }
    });
  }

  Future<void> _submit() async {
    final body = _pending;
    if (body == null) return;
    _check();
    final result = await widget.submit(Map.from(body));
    _check();
    _accept(result, submitted: true);
  }

  Future<void> _retry({bool statusOnly = false}) async {
    final session = _session;
    if (session == null) return;
    final generation = _generation;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      _check();
      _accept(
        await widget.repository.warehouseRequest104('role_result', {
          'invitation_id': session.invitationId,
        }),
      );
      _check();
      if (!statusOnly && !_documentCompleted) {
        if (_receipt != null && _pending == null) {
          final random = math.Random.secure();
          _pending = {
            'resume': true,
            'invitation_id': session.invitationId,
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
        setState(() => _error = '保存結果を確認できません。身分証と署名は変更せず、もう一度確認してください。');
      }
    } finally {
      if (mounted && generation == _generation) setState(() => _busy = false);
    }
  }

  Future<void> _viewReceipt() async {
    final session = _session;
    if (session == null || _receipt == null || !_current) return;
    final generation = _generation;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final raw = await widget.repository.warehouseRequest104(
        'role_read_receipt',
        {'invitation_id': session.invitationId},
      );
      _check();
      final pdf = verifiedRoleReceipt110(raw, session, widget.companyId);
      if (!mounted || generation != _generation) return;
      await Navigator.of(context).push<void>(
        MaterialPageRoute(
          builder: (_) => Scaffold(
            appBar: AppBar(
              title: Text('${RoleSession110.labels[session.role]}の保存済み署名PDF'),
            ),
            body: PdfPreview(
              build: (_) => pdf,
              canChangePageFormat: false,
              canChangeOrientation: false,
              allowPrinting: false,
              allowSharing: false,
            ),
          ),
        ),
      );
    } catch (_) {
      if (mounted && generation == _generation) {
        setState(() => _error = '保存された署名PDFを確認できません。署名の取り直しはせず、もう一度確認してください。');
      }
    } finally {
      if (mounted && generation == _generation) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = _session,
        locked = _busy || _pending != null || _receipt != null;
    return Scaffold(
      appBar: AppBar(title: const Text('保証人等の独立した本サイン')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            if (session == null) ...[
              if (widget.handoffId == null) ...[
                const Text(
                  '従業員が発行した署名者用コードを入力します。従業員の署名を、保証人等の署名として使うことはありません。',
                ),
                TextField(
                  controller: _code,
                  enabled: !_busy && _current,
                  maxLength: 43,
                  autocorrect: false,
                  enableSuggestions: false,
                  decoration: const InputDecoration(labelText: '署名者用の引き継ぎコード'),
                ),
                FilledButton(
                  onPressed: _busy || !_current ? null : () => _open(),
                  child: const Text('署名用書類を開く'),
                ),
              ] else ...[
                if (_workspacePerson != null) Text('対象社員：$_workspacePerson'),
                const Text('この従業員が確認した書類で、ほかに必要な署名を選択します。署名者本人が同席してから開いてください。'),
                if (!_busy && _roles.isEmpty) const Text('追加で必要な署名はありません。'),
                for (final row in _roles)
                  Card(
                    child: ListTile(
                      title: Text(
                        '${row['name'] ?? '対象書類'} ${RoleSession110.labels[row['signer_role']]}',
                      ),
                      subtitle: Text(
                        row['stage'] == 'independent_signer_recorded'
                            ? '署名保存済み'
                            : '署名待ち',
                      ),
                      trailing: OutlinedButton(
                        onPressed:
                            _busy ||
                                !_current ||
                                row['stage'] == 'independent_signer_recorded'
                            ? null
                            : () => _open(role: row),
                        child: const Text('本人が署名する'),
                      ),
                    ),
                  ),
              ],
            ] else ...[
              Text(
                '${RoleSession110.labels[session.role]}の署名',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              Text('対象社員：${session.document.person}'),
              Text(
                session.role == 'company'
                    ? '現在ログインしている会社の発行者ご本人が入力し、自分のアカウントで署名してください。'
                    : '以下は署名者ご本人が入力・確認してください。端末を操作する管理者とは別の署名者として記録します。',
              ),
              OutlinedButton(
                onPressed: locked ? null : _review,
                child: Text(_reviewed ? '書類の内容を確認済み' : '署名者本人が書類を確認'),
              ),
              for (final key in _identity.keys.where(
                (key) => session.role != 'company' || key == 'name',
              ))
                TextField(
                  key: ValueKey('role-identity110-$key'),
                  controller: _identity[key],
                  enabled: !locked,
                  maxLength: 1000,
                  decoration: InputDecoration(
                    labelText: switch (key) {
                      'name' => '署名者本人の氏名',
                      'address' => '署名者本人の住所',
                      'phone' => '署名者本人の電話番号',
                      'relationship' => '対象社員との関係',
                      _ => '身分証の種類',
                    },
                  ),
                  onChanged: (_) => setState(() {
                    _signerConfirmed = false;
                    _witness = false;
                    _issuer = false;
                  }),
                ),
              if (session.role != 'company') ...[
                Text(
                  session.identityRequired ? '署名者本人の身分証が必要です。' : '身分証の添付は任意です。',
                ),
                OutlinedButton(
                  onPressed: locked ? null : _pickIdentity,
                  child: const Text('本人の身分証を選択'),
                ),
                if (_id != null) Text('選択済み：${_id!.name}'),
              ],
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                key: const ValueKey('role-signer-confirm110'),
                value: _signerConfirmed,
                onChanged: locked
                    ? null
                    : (v) => setState(() => _signerConfirmed = v == true),
                title: Text(
                  '私は${RoleSession110.labels[session.role]}本人として、書類と自分の情報を確認し、自分の意思で署名します。',
                ),
              ),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                key: const ValueKey('role-host-witness110'),
                value: _witness,
                onChanged: locked
                    ? null
                    : (v) => setState(() => _witness = v == true),
                title: const Text(
                  '操作担当者として、実際の署名者が同席していることと、本人が署名することを確認しました。',
                ),
              ),
              if (session.role == 'company')
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  key: const ValueKey('role-company-self110'),
                  value: _issuer,
                  onChanged: locked
                      ? null
                      : (v) => setState(() => _issuer = v == true),
                  title: const Text('会社の発行者本人として、自分の管理者アカウントで署名します。'),
                ),
              if (_receipt == null && _pending == null)
                FilledButton(
                  onPressed:
                      locked ||
                          !_current ||
                          !_reviewed ||
                          !_signerConfirmed ||
                          !_witness ||
                          (session.role == 'company' && !_issuer)
                      ? null
                      : _sign,
                  child: const Text('署名者本人がPencilで本サインする'),
                ),
              if (_stage == 'awaiting_trusted_render')
                const Text('署名の保存処理中です。保存の完了はまだ確認できていません。'),
              if (_receipt != null && !_documentCompleted)
                OutlinedButton(
                  onPressed: _busy || !_current ? null : () => _retry(),
                  child: const Text('本登録の保存処理を再開'),
                ),
              if (_receipt != null)
                OutlinedButton(
                  onPressed: _busy || !_current ? null : _viewReceipt,
                  child: const Text('保存された署名PDFを確認'),
                ),
              if (_documentCompleted)
                const Text('必要な署名と添付が揃い、対象書類の本登録が完了しました。'),
              if (_stage == 'independent_signer_recorded')
                const Text(
                  'この署名者の本サインを保存しました。書類全体の本登録状況は、すべての必要な署名・添付が揃った後に更新されます。',
                ),
              if (_pending != null) ...[
                FilledButton(
                  onPressed: _busy || !_current
                      ? null
                      : () => _retry(statusOnly: true),
                  child: const Text('署名の保存結果を確認'),
                ),
                OutlinedButton(
                  onPressed: _busy || !_current ? null : () => _retry(),
                  child: const Text('同じ署名と身分証で保存を再試行'),
                ),
              ],
              OutlinedButton(
                onPressed: _busy
                    ? null
                    : () async {
                        setState(_reset);
                        if (widget.handoffId != null && _current) {
                          try {
                            await _loadRoles();
                          } catch (_) {
                            if (mounted) {
                              setState(() => _error = '必要な署名の一覧を取得できません。');
                            }
                          }
                        }
                      },
                child: const Text('署名者の情報を消去して戻る'),
              ),
            ],
            if (_busy) const Center(child: CircularProgressIndicator()),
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
