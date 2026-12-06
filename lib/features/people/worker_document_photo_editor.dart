import '../../widgets/task_page.dart';
import '../../data/document_thumbnail109.dart';
import '../../international/language_controller.dart';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:image_picker/image_picker.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:printing/printing.dart';

import 'worker_document_photos.dart';
import '../shared/resource_registration_card.dart';

/// The editor only builds a draft. Cancelling never uploads or changes a row.
Future<List<WorkerDocumentPhoto>?> editWorkerDocumentPhotos(
  BuildContext context, {
  required List<String> paths,
  Future<String> Function(String)? signedUrl,
  Future<Uint8List> Function(String)? download,
  Future<Uint8List> Function(String)? thumbnail,
  bool canEdit = true,
  bool useRootNavigator = true,
  bool allowNewPhotos = true,
  bool appendOnly = false,
  String? uploadNotice,
  List<WorkerDocumentPhoto>? initialPhotos,
}) => showTaskPage<List<WorkerDocumentPhoto>>(
  context: context,
  useRootNavigator: useRootNavigator,
  builder: (_) => _PhotoEditor(
    paths: paths,
    signedUrl: signedUrl,
    download: download,
    thumbnail: thumbnail,
    canEdit: canEdit,
    allowNewPhotos: allowNewPhotos,
    appendOnly: appendOnly,
    uploadNotice: uploadNotice,
    initialPhotos: initialPhotos,
  ),
);

class _PhotoEditor extends StatefulWidget {
  const _PhotoEditor({
    required this.paths,
    required this.signedUrl,
    required this.download,
    required this.thumbnail,
    required this.canEdit,
    required this.allowNewPhotos,
    required this.appendOnly,
    required this.uploadNotice,
    required this.initialPhotos,
  });
  final List<String> paths;
  final List<WorkerDocumentPhoto>? initialPhotos;
  final bool canEdit;
  final bool allowNewPhotos;
  final bool appendOnly;
  final String? uploadNotice;
  final Future<String> Function(String)? signedUrl;
  final Future<Uint8List> Function(String)? download;
  final Future<Uint8List> Function(String)? thumbnail;
  @override
  State<_PhotoEditor> createState() => _PhotoEditorState();
}

class _PhotoEditorState extends State<_PhotoEditor> {
  late final _photos = List<WorkerDocumentPhoto>.of(
    widget.initialPhotos ?? widget.paths.map(WorkerDocumentPhoto.saved),
  );
  final _picker = ImagePicker();
  final _urls = <String, Future<String>>{};
  final _thumbnails = <String, Future<Uint8List>>{};
  bool _busy = false;
  String? _error;

  Future<void> _pickPdf() async {
    if (!widget.canEdit || !widget.allowNewPhotos) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final file = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: const ['pdf'],
      );
      if (file == null) return;
      final bytes = await file.readAsBytes();
      if (bytes.length < 5 || String.fromCharCodes(bytes.take(5)) != '%PDF-') {
        throw const FormatException('PDFファイルを選択してください。');
      }
      if (_photos.length >= 20) throw StateError('書類は20件以内で選択してください。');
      if (mounted) {
        setState(
          () => _photos.add(WorkerDocumentPhoto.pending(bytes, file.name)),
        );
      }
    } catch (_) {
      if (mounted) setState(() => _error = 'PDFを選択できませんでした。ファイルを確認してください。');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _pick({bool camera = false, int? replace}) async {
    if (!widget.canEdit || !widget.allowNewPhotos) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final List<XFile> files;
      if (camera || replace != null) {
        final file = await _picker.pickImage(
          source: camera ? ImageSource.camera : ImageSource.gallery,
          imageQuality: 88,
          maxWidth: 2400,
        );
        files = file == null ? [] : [file];
      } else {
        files = await _picker.pickMultiImage(imageQuality: 88, maxWidth: 2400);
      }
      final added = <WorkerDocumentPhoto>[];
      for (final file in files) {
        added.add(
          WorkerDocumentPhoto.pending(await file.readAsBytes(), file.name),
        );
      }
      if (!mounted) return;
      if (_photos.length +
              added.length -
              (replace != null && added.isNotEmpty ? 1 : 0) >
          20) {
        throw StateError('写真は20枚以内で選択してください。');
      }
      setState(() {
        if (replace != null && added.isNotEmpty) {
          _photos[replace] = added.single;
        } else {
          _photos.addAll(added);
        }
      });
    } catch (error) {
      if (mounted) setState(() => _error = '写真を選択できませんでした: $error');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _image(WorkerDocumentPhoto photo, {double height = 120}) {
    if ((photo.path ?? photo.filename ?? '').toLowerCase().endsWith('.pdf')) {
      return Text(SkoLanguageController.tr("PDF書類"));
    }
    if (photo.bytes != null) {
      return Image.memory(
        photo.bytes!,
        height: height,
        fit: BoxFit.contain,
        errorBuilder: (_, __, ___) =>
            Text(SkoLanguageController.tr("写真を表示できません。")),
      );
    }
    final path = photo.path!;
    if (path.toLowerCase().endsWith('.pdf')) {
      return Text(SkoLanguageController.tr("PDF（写真プレビュー対象外）"));
    }
    if (widget.thumbnail != null && widget.download != null) {
      return IgnorePointer(
        child: ResourceAttachmentThumbnail(
          attachment: ResourceAttachment(
            label: '',
            path: path,
            loadThumbnail: () => widget.thumbnail!(path),
            loadBytes: () => widget.download!(path),
          ),
          width: double.infinity,
          height: height,
          fit: BoxFit.contain,
          showLabel: false,
        ),
      );
    }
    final download = widget.thumbnail ?? widget.download;
    if (download != null) {
      return FutureBuilder<Uint8List>(
        future: _thumbnails.putIfAbsent(
          path,
          () => ThumbnailReadQueue109.run(() => download(path)),
        ),
        builder: (_, snapshot) {
          if (snapshot.hasError) {
            return Text(SkoLanguageController.tr("写真を読み込めません。"));
          }
          final bytes = snapshot.data;
          if (bytes == null) return const LinearProgressIndicator();
          return Image.memory(
            bytes,
            height: height,
            fit: BoxFit.contain,
            errorBuilder: (_, __, ___) =>
                Text(SkoLanguageController.tr("写真を表示できません。")),
          );
        },
      );
    }
    return FutureBuilder<String>(
      future: _urls.putIfAbsent(path, () => widget.signedUrl!(path)),
      builder: (_, snapshot) {
        if (snapshot.hasError) {
          return Text(SkoLanguageController.tr("写真を読み込めません。"));
        }
        if (!snapshot.hasData) return const LinearProgressIndicator();
        return Image.network(
          snapshot.data!,
          height: height,
          fit: BoxFit.contain,
          errorBuilder: (_, __, ___) =>
              Text(SkoLanguageController.tr("写真を表示できません。")),
        );
      },
    );
  }

  Future<void> _preview(WorkerDocumentPhoto photo) async {
    final path = photo.path;
    final isPdf = (path ?? photo.filename ?? '').toLowerCase().endsWith('.pdf');
    Uint8List? previewBytes = photo.bytes;
    final download = widget.download;
    if (path != null && download != null) {
      try {
        previewBytes = await download(path);
      } catch (_) {
        if (mounted) setState(() => _error = '添付ファイルを開けませんでした。');
        return;
      }
      if (!mounted) return;
    }
    if (isPdf && previewBytes != null) {
      final bytes = previewBytes;
      await Navigator.of(context).push<void>(
        MaterialPageRoute(
          builder: (_) => Scaffold(
            appBar: AppBar(title: Text(SkoLanguageController.tr("添付PDF"))),
            body: PdfPreview(
              build: (_) async => bytes,
              canChangePageFormat: false,
              canChangeOrientation: false,
              allowPrinting: false,
              allowSharing: false,
            ),
          ),
        ),
      );
      return;
    }
    if (isPdf && path != null) {
      try {
        final url = await widget.signedUrl!(path);
        if (!mounted) return;
        if (!await launchUrl(
          Uri.parse(url),
          mode: LaunchMode.externalApplication,
        )) {
          throw StateError('PDFを開けませんでした。');
        }
      } catch (_) {
        if (mounted) setState(() => _error = 'PDFを開けませんでした。再度お試しください。');
      }
      return;
    }
    var closing = false;
    showTaskPage<void>(
      context: context,
      // Follow the editor's navigator, including a private qualification scope.
      useRootNavigator: false,
      builder: (previewContext) {
        final route = ModalRoute.of(previewContext);
        return Scaffold(
          resizeToAvoidBottomInset: false,
          appBar: AppBar(
            title: Text(SkoLanguageController.tr("写真のプレビュー")),
            leading: IconButton(
              tooltip: SkoLanguageController.tr("戻る"),
              icon: const BackButtonIcon(),
              onPressed: () {
                if (closing || route?.isCurrent != true) {
                  return;
                }
                closing = true;
                Navigator.of(previewContext).pop();
              },
            ),
          ),
          body: SafeArea(
            top: false,
            child: Center(
              child: InteractiveViewer(
                child: previewBytes == null || photo.bytes != null
                    ? _image(photo, height: 500)
                    : Image.memory(
                        previewBytes,
                        height: 500,
                        fit: BoxFit.contain,
                        errorBuilder: (_, __, ___) =>
                            Text(SkoLanguageController.tr("写真を表示できません。")),
                      ),
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    SkoLanguageController.watch(context);
    return TaskPage(
      // A returning image preview may leave very little room above a keyboard.
      // Keep title/content scrollable and leave the existing actions reachable.
      scrollable: true,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
      actionsPadding: const EdgeInsets.symmetric(horizontal: 8),
      title: Text(
        SkoLanguageController.trParams("登録写真 {value0}枚", {
          "value0": _photos.length,
        }),
      ),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(SkoLanguageController.tr("1枚目：表面 / 2枚目：裏面 / 3枚目以降：追加写真")),
              if (!widget.canEdit)
                Text(SkoLanguageController.tr("複数写真の保存準備中です。保存済みの写真は確認できます。")),
              Text(
                widget.uploadNotice ??
                    SkoLanguageController.tr(
                      "会社が表示した必要書類の写真・PDFを登録できます。保存済みの写真と履歴は保持します。",
                    ),
              ),
              const SizedBox(height: 8),
              for (var i = 0; i < _photos.length; i++)
                Card(
                  child: Column(
                    children: [
                      InkWell(
                        onTap: () => _preview(_photos[i]),
                        child: _image(_photos[i]),
                      ),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              SkoLanguageController.trParams(
                                "{value0}枚目{value1}",
                                {
                                  "value0": i + 1,
                                  "value1": _photos[i].path == null
                                      ? SkoLanguageController.tr("（未保存）")
                                      : '',
                                },
                              ),
                            ),
                          ),
                          IconButton(
                            tooltip: SkoLanguageController.tr("前へ"),
                            onPressed: _busy || !widget.canEdit || widget.appendOnly || i == 0
                                ? null
                                : () => setState(() {
                                    final photo = _photos.removeAt(i);
                                    _photos.insert(i - 1, photo);
                                  }),
                            icon: const Icon(Icons.arrow_upward),
                          ),
                          IconButton(
                            tooltip: SkoLanguageController.tr("差し替え"),
                            onPressed:
                                _busy ||
                                    !widget.canEdit ||
                                    widget.appendOnly ||
                                    !widget.allowNewPhotos
                                ? null
                                : () => _pick(replace: i),
                            icon: const Icon(Icons.edit_outlined),
                          ),
                          IconButton(
                            tooltip: SkoLanguageController.tr("写真を一覧から削除"),
                            onPressed: _busy || !widget.canEdit || (widget.appendOnly && _photos[i].path != null)
                                ? null
                                : () => setState(() => _photos.removeAt(i)),
                            icon: const Icon(Icons.delete_outline),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              Wrap(
                spacing: 8,
                children: [
                  OutlinedButton.icon(
                    onPressed:
                        _busy || !widget.canEdit || !widget.allowNewPhotos
                        ? null
                        : () => _pick(camera: true),
                    icon: const Icon(Icons.camera_alt_outlined),
                    label: Text(SkoLanguageController.tr("1枚撮影")),
                  ),
                  OutlinedButton.icon(
                    onPressed:
                        _busy || !widget.canEdit || !widget.allowNewPhotos
                        ? null
                        : () => _pick(),
                    icon: const Icon(Icons.photo_library_outlined),
                    label: Text(SkoLanguageController.tr("複数選択")),
                  ),
                  OutlinedButton.icon(
                    onPressed:
                        _busy || !widget.canEdit || !widget.allowNewPhotos
                        ? null
                        : _pickPdf,
                    icon: const Icon(Icons.picture_as_pdf_outlined),
                    label: Text(SkoLanguageController.tr("PDFを選択")),
                  ),
                ],
              ),
              if (_busy) const LinearProgressIndicator(),
              if (_error != null)
                Text(
                  SkoLanguageController.trError(_error!),
                  style: const TextStyle(color: Colors.red),
                ),
              Text(SkoLanguageController.tr("保存した写真は履歴に保持されます。変更は確定後に反映します。")),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _busy ? null : () => Navigator.pop(context),
          child: Text(SkoLanguageController.tr("戻る")),
        ),
        if (widget.canEdit)
          FilledButton(
            onPressed: _busy || !widget.canEdit
                ? null
                : () => Navigator.pop(
                    context,
                    List<WorkerDocumentPhoto>.of(_photos),
                  ),
            child: Text(SkoLanguageController.tr("写真を確定")),
          ),
      ],
    );
  }
}
