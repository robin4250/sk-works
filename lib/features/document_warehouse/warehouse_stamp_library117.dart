import 'package:file_picker/file_picker.dart';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../../domain/company_uploaded_seal_png.dart';
import '../settings/company_seal_image_editor_page.dart';
import '../settings/company_seal_image_import.dart';
import 'document_scope_page87.dart';
import 'document_warehouse_help87.dart';
import 'document_warehouse_repository87.dart';

class WarehouseStampSelection117 {
  WarehouseStampSelection117(this.id, Uint8List png)
    : png = Uint8List.fromList(png).asUnmodifiableView();
  final String id;
  final Uint8List png;
}

/// Uses the existing warehouse asset authorization and commit receipt. Original
/// photo bytes stay on the device; only the explicitly confirmed PNG is uploaded.
class WarehouseStampLibrary117 extends StatefulWidget {
  const WarehouseStampLibrary117({
    super.key,
    required this.repository,
    this.choose = false,
  });
  final DocumentWarehouseRepository87 repository;
  final bool choose;
  @override
  State<WarehouseStampLibrary117> createState() => _StampLibraryState117();
}

class _StampLibraryState117 extends State<WarehouseStampLibrary117> {
  bool _busy = true, _revoked = false, _uncertain = false;
  String? _error;
  WarehouseSnapshot87? _value;
  String t(String ja, String en) => warehouseText87(ja, en);
  @override
  void initState() {
    super.initState();
    widget.repository.addListener(_changed);
    _load();
  }

  void _changed() {
    try {
      widget.repository.requireCurrent();
      if (widget.repository.snapshot != null &&
          widget.repository.snapshot?.permits('stamp_use') != true) {
        throw StateError('Stamp access changed');
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _revoked = true;
          _value = null;
        });
      }
    }
  }

  void _require(String action) {
    widget.repository.requireCurrent();
    if (_revoked || widget.repository.snapshot?.permits(action) != true) {
      throw StateError('印鑑の利用権限を確認できません。');
    }
  }

  Future<void> _load() async {
    try {
      final value = await widget.repository.load();
      _require('stamp_use');
      if (mounted && !_revoked) {
        setState(() {
          _value = value;
          _error = null;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _value = null;
          _error = t(
            '印鑑一覧を確認できません。戻って開き直してください。',
            'Unable to verify stamps. Go back and reopen.',
          );
        });
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _import(SealImportKind kind) async {
    if (_busy || _revoked || _uncertain) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    var uploadStarted = false;
    try {
      _require('stamp_register');
      final input = await pickCompanySealInput(kind);
      if (input == null || !mounted) return;
      _require('stamp_register');
      final candidate = await Navigator.of(context).push<CompanyUploadedSealPng>(
        MaterialPageRoute(
          builder: (_) => DocumentScopePage87(
            repository: widget.repository,
            child: CompanySealImageEditorPage(
              input: input,
              title: t('背景を切り抜いてPNG保存', 'Remove background and save PNG'),
              confirmLabel: t('このPNGを倉庫に保存', 'Save this PNG to warehouse'),
              previewHint: t(
                '透明部分は市松模様です。文字・線・余白を確認してください。書類に添付した後で大きさを調整できます。',
                'The checkerboard shows transparency. Check the lettering, lines and margins. Resize after attaching to a document.',
              ),
              initialWhiteFloor: 210,
              normalizePaper: true,
              initialPreserveRed: false,
              canEdit: () async {
                try {
                  _require('stamp_register');
                  return true;
                } catch (_) {
                  return false;
                }
              },
            ),
          ),
        ),
      );
      if (candidate == null || !mounted) return;
      _require('stamp_register');
      uploadStarted = true;
      await widget.repository.uploadStamp(candidate.bytes);
      _require('stamp_register');
      await _load();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              t('PNG印鑑を倉庫に保存しました。', 'PNG stamp saved to warehouse.'),
            ),
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _uncertain = uploadStarted;
          _error = uploadStarted
              ? t(
                  '保存結果を確認できません。戻って一覧を開き直し、登録済みか確認してください。',
                  'The save result is uncertain. Reopen the library and check before uploading again.',
                )
              : t(
                  '画像を確認できません。写真やファイルを選び直してください。',
                  'Unable to read the image. Select the photo or file again.',
                );
        });
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _importTransparentPngs() async {
    if (_busy || _revoked || _uncertain) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    var started = false;
    try {
      _require('stamp_register');
      final files = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['png'],
      );
      if (files.isEmpty || !mounted) return;
      if (files.length > 12) throw StateError('Choose up to 12 PNGs.');
      final candidates = <(String, Uint8List)>[];
      for (final file in files) {
        _require('stamp_register');
        final bytes = await file.readAsBytes();
        const signature = [137, 80, 78, 71, 13, 10, 26, 10];
        if (bytes.length < 33 ||
            bytes.length > 8 * 1024 * 1024 ||
            !List.generate(
              8,
              (i) => bytes[i] == signature[i],
            ).every((v) => v)) {
          throw const FormatException('Invalid PNG');
        }
        final header = ByteData.sublistView(bytes);
        if (header.getUint32(16) > 2048 || header.getUint32(20) > 2048) {
          throw const FormatException('PNG dimensions exceed 2048');
        }
        final frame = await CompanySealImageImport.decode(
          SealImportInput(name: file.name, bytes: bytes),
        );
        var clear = false, ink = false;
        final pixels = frame.image.pixels;
        for (var i = 3; i < pixels.length; i += 4) {
          final alpha = pixels[i];
          clear |= alpha == 0;
          ink |= alpha > 0;
          if (clear && ink) break;
        }
        if (!clear || !ink) {
          throw StateError('A transparent PNG with ink is required.');
        }
        candidates.add((file.name, bytes));
      }
      _require('stamp_register');
      if (!mounted) return;
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (c) => DocumentScopePage87(
          repository: widget.repository,
          child: AlertDialog(
            title: Text(t('透明PNGを倉庫に登録', 'Register transparent PNGs')),
            content: SizedBox(
              width: 420,
              height: 360,
              child: ListView(
                children: [
                  for (final item in candidates)
                    ListTile(
                      leading: SizedBox(
                        width: 48,
                        height: 48,
                        child: _StampPreview117(item.$2),
                      ),
                      title: Text(item.$1),
                    ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(c, false),
                child: Text(t('戻る', 'Back')),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(c, true),
                child: Text(t('登録する', 'Register')),
              ),
            ],
          ),
        ),
      );
      if (confirmed != true || !mounted) return;
      for (final item in candidates) {
        _require('stamp_register');
        started = true;
        await widget.repository.uploadStamp(item.$2);
        _require('stamp_register');
      }
      await _load();
    } catch (_) {
      if (mounted) {
        setState(() {
          _uncertain = started;
          _error = started
              ? t(
                  '保存結果を確認できません。戻って登録済みの印鑑を確認してください。',
                  'Save result uncertain. Reopen the library and check saved stamps.',
                )
              : t(
                  '透過PNG（1点8MB以下・最大2048px・12点）を選択してください。背景付きの画像は切り抜き画面を使ってください。',
                  'Select transparent PNGs, up to 12 files, 2048 pixels and 8 MB each. Use background removal for opaque photos.',
                );
        });
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _select(String id) async {
    if (_busy || _revoked) return;
    setState(() => _busy = true);
    try {
      _require('stamp_use');
      final bytes = await widget.repository.asset(id);
      _require('stamp_use');
      if (!mounted) return;
      if (widget.choose) {
        Navigator.of(context).pop(WarehouseStampSelection117(id, bytes));
      } else {
        await showDialog<void>(
          context: context,
          builder: (c) => DocumentScopePage87(
            repository: widget.repository,
            child: AlertDialog(
              title: Text(t('印鑑プレビュー', 'Stamp preview')),
              content: SizedBox(
                width: 300,
                height: 300,
                child: _StampPreview117(bytes),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(c),
                  child: Text(t('閉じる', 'Close')),
                ),
              ],
            ),
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => _error = t(
            'この印鑑を取得できません。開き直してください。',
            'Unable to retrieve this stamp. Reopen the library.',
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  void dispose() {
    widget.repository.removeListener(_changed);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(
        t(
          widget.choose ? '添付する印鑑を選択' : '倉庫の印鑑',
          widget.choose ? 'Choose a stamp' : 'Warehouse stamps',
        ),
      ),
    ),
    body: _revoked
        ? Center(
            child: Text(
              t(
                '権限が変わりました。戻って開き直してください。',
                'Access changed. Go back and reopen.',
              ),
            ),
          )
        : Column(
            children: [
              if (_busy) const LinearProgressIndicator(),
              if (_value?.permits('stamp_register') == true)
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      OutlinedButton.icon(
                        onPressed: _busy || _uncertain
                            ? null
                            : _importTransparentPngs,
                        icon: const Icon(Icons.collections_outlined),
                        label: Text(
                          t('透明PNGをまとめて登録', 'Register transparent PNGs'),
                        ),
                      ),

                      for (final entry in [
                        (
                          SealImportKind.file,
                          'JPEG・PNGファイル',
                          'JPEG / PNG file',
                          Icons.upload_file,
                        ),
                        (
                          SealImportKind.gallery,
                          '写真を選ぶ',
                          'Choose photo',
                          Icons.photo_library_outlined,
                        ),
                        (
                          SealImportKind.camera,
                          '撮影する',
                          'Take photo',
                          Icons.camera_alt_outlined,
                        ),
                      ])
                        OutlinedButton.icon(
                          onPressed: _busy || _uncertain
                              ? null
                              : () => _import(entry.$1),
                          icon: Icon(entry.$4),
                          label: Text(t(entry.$2, entry.$3)),
                        ),
                    ],
                  ),
                ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Text(
                  t(
                    '写真の印影を囲み、背景を切り抜いてPNGで保存できます。元画像は変更しません。',
                    'Crop the stamp from a photo and save a transparent PNG. The original image stays unchanged.',
                  ),
                ),
              ),
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: Text(
                    _error!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ),
              Expanded(
                child: ListView(
                  children: [
                    for (final entry
                        in _value?.stamps.entries ??
                            <MapEntry<String, String>>[])
                      ListTile(
                        leading: const Icon(Icons.approval_outlined),
                        title: Text(entry.value),
                        trailing: Icon(
                          widget.choose
                              ? Icons.add_circle_outline
                              : Icons.visibility_outlined,
                        ),
                        onTap: _busy ? null : () => _select(entry.key),
                      ),
                    if (_value != null && _value!.stamps.isEmpty)
                      Padding(
                        padding: const EdgeInsets.all(24),
                        child: Text(
                          t('登録済みの印鑑はありません。', 'No stamps registered.'),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
  );
}

class _StampPreview117 extends StatelessWidget {
  const _StampPreview117(this.bytes);
  final Uint8List bytes;
  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(color: Color(0xffdddddd)),
    child: Image.memory(bytes, fit: BoxFit.contain, cacheWidth: 400),
  );
}
