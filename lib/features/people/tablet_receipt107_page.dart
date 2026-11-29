import '../../branding/company_logo_text113.dart';
import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';
import 'package:printing/printing.dart';
import 'tablet_handoff107_page.dart';

Uint8List verifiedTabletReceipt107(
  Map<String, dynamic> row, {
  required String companyId,
  required String workerId,
}) {
  if (row['contract_version'] != 1 ||
      row['company_id'] != companyId ||
      row['worker_id'] != workerId ||
      row['receipt_id'] is! String ||
      row['pdf_base64'] is! String ||
      row['manifest'] is! Map ||
      !RegExp(
        r'^[a-f0-9]{64}$',
      ).hasMatch(row['pdf_sha256']?.toString() ?? '') ||
      !RegExp(
        r'^[a-f0-9]{64}$',
      ).hasMatch(row['manifest_sha256']?.toString() ?? '') ||
      !{
        'finally_registered',
        'employee_signed_waiting_other_signers',
        'needs_reconfirmation',
      }.contains(row['stage'])) {
    throw const FormatException('保存された本サインの記録を確認できません。');
  }
  final bytes = base64Decode(
    (row['pdf_base64'] as String).replaceAll(RegExp(r'\s'), '').trim(),
  );
  if (bytes.length < 20 ||
      bytes.length > 20971520 ||
      ascii.decode(bytes.sublist(0, 5), allowInvalid: true) != '%PDF-' ||
      sha256.convert(bytes).toString() != row['pdf_sha256']) {
    throw const FormatException('保存されたPDFの内容が一致しません。');
  }
  return bytes;
}

class TabletReceipt107Page extends StatefulWidget {
  const TabletReceipt107Page({
    super.key,
    required this.companyId,
    required this.workerId,
    required this.load,
    required this.captureScope,
    required this.authChanges,
  });
  final String companyId, workerId;
  final Future<Map<String, dynamic>> Function() load;
  final Future<bool Function()> Function() captureScope;
  final Stream<Object?> authChanges;
  @override
  State<TabletReceipt107Page> createState() => _TabletReceipt107PageState();
}

class _TabletReceipt107PageState extends State<TabletReceipt107Page> {
  StreamSubscription<Object?>? _auth;
  bool Function()? _lease;
  Uint8List? _pdf;
  String? _stage, _error;
  bool _loading = true;
  int _generation = 0;
  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _generation++;
    _auth?.cancel();
    _pdf = null;
    super.dispose();
  }

  Future<void> _load() async {
    final generation = ++_generation;
    setState(() {
      _loading = true;
      _error = null;
      _pdf = null;
    });
    try {
      _lease = await widget.captureScope();
      await _auth?.cancel();
      _auth = widget.authChanges.listen((_) {
        if (_lease?.call() != true && mounted) {
          _generation++;
          setState(() {
            _pdf = null;
            _loading = false;
            _error = 'ログイン状態が変更されました。画面を閉じてください。';
          });
        }
      });
      final result = await widget.load();
      if (!mounted || generation != _generation) return;
      if (_lease?.call() != true) throw StateError('Session changed');
      final pdf = verifiedTabletReceipt107(
        result,
        companyId: widget.companyId,
        workerId: widget.workerId,
      );
      setState(() {
        _pdf = pdf;
        _stage = result['stage'] as String;
        _loading = false;
      });
    } catch (_) {
      if (mounted && generation == _generation) {
        setState(() {
          _loading = false;
          _pdf = null;
          _error = '保存済みPDFを確認できません。接続と本人・会社の状態を確認して再読み込みしてください。';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const CompanyLogoText113('保存済みの本サイン書類'),
      actions: [
        IconButton(
          onPressed: _loading ? null : _load,
          icon: const Icon(Icons.refresh),
          tooltip: '再読み込み',
        ),
      ],
    ),
    body: SafeArea(
      child: _loading
          ? const Center(child: CircularProgressIndicator())
          : _pdf == null
          ? Center(child: CompanyLogoText113(_error ?? 'PDFを確認できません。'))
          : Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: CompanyLogoText113(tabletOwnStage107(_stage)),
                ),
                Expanded(
                  child: PdfPreview(
                    build: (_) => _pdf!,
                    canChangePageFormat: false,
                    canChangeOrientation: false,
                    allowPrinting: true,
                    allowSharing: true,
                  ),
                ),
              ],
            ),
    ),
  );
}
