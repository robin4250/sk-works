import '../../widgets/task_page.dart';
import '../../international/language_controller.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:printing/printing.dart';
import 'package:url_launcher/url_launcher.dart';

import 'company_income_tax_repository.dart';

typedef IncomeTaxPdfPicker = Future<IncomeTaxPdfFile?> Function();
typedef OfficialReferenceLauncher =
    Future<bool> Function(Uri uri, {required LaunchMode mode});

String _civilDate(DateTime day) =>
    '${day.year.toString().padLeft(4, '0')}-${day.month.toString().padLeft(2, '0')}-${day.day.toString().padLeft(2, '0')}';

class CompanyIncomeTaxPage extends StatefulWidget {
  const CompanyIncomeTaxPage({
    super.key,
    required this.companyId,
    this.repository,
    this.pickPdf,
    this.referenceLauncher,
  });
  final String companyId;
  final CompanyIncomeTaxRepository? repository;
  final IncomeTaxPdfPicker? pickPdf;
  final OfficialReferenceLauncher? referenceLauncher;
  @override
  State<CompanyIncomeTaxPage> createState() => _CompanyIncomeTaxPageState();
}

class _CompanyIncomeTaxPageState extends State<CompanyIncomeTaxPage> {
  late CompanyIncomeTaxRepository _repository;
  late final TextEditingController _date;
  String _kind = 'monthly';
  CompanyIncomeTaxTablesData? _data;
  IncomeTaxUploadRequest? _unknown;
  IncomeTaxUploadRequest? _retryUpload;
  bool _busy = false;
  bool _loading = false;
  bool _openingOfficialReference = false;
  int _generation = 0;
  String? _error;
  @override
  void initState() {
    super.initState();
    _repository = widget.repository ?? SupabaseCompanyIncomeTaxRepository();
    _date = TextEditingController(
      text: _civilDate(DateTime.now().toUtc().add(const Duration(hours: 9))),
    );
    _load();
  }

  @override
  void didUpdateWidget(covariant CompanyIncomeTaxPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.companyId != widget.companyId ||
        oldWidget.repository != widget.repository) {
      _repository = widget.repository ?? SupabaseCompanyIncomeTaxRepository();
      _data = null;
      _unknown = null;
      _retryUpload = null;
      _load();
    }
  }

  @override
  void dispose() {
    _date.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      parseIncomeTaxDate(_date.text.trim());
    } on FormatException catch (error) {
      setState(() => _error = error.message);
      return;
    }
    final generation = ++_generation;
    final queryDate = _date.text.trim();
    final queryKind = _kind;
    setState(() {
      _busy = true;
      _loading = true;
      _error = null;
    });
    try {
      final data = await _repository.read(
        companyId: widget.companyId,
        date: queryDate,
        kind: queryKind,
      );
      if (!mounted || generation != _generation) return;
      setState(() => _data = data);
      final unknown = _unknown;
      if (unknown != null) {
        final matched = data.tables
            .where(
              (table) =>
                  table.id == unknown.tableId &&
                  table.version == 1 &&
                  incomeTaxValuesEqual(table.value, unknown.value),
            )
            .toList();
        if (matched.length == 1) {
          setState(() => _unknown = null);
          ScaffoldMessenger.of(context)
            ..removeCurrentSnackBar()
            ..showSnackBar(
              SnackBar(
                content: Text(SkoLanguageController.tr("PDFの登録を確認しました")),
              ),
            );
        }
      }
    } catch (_) {
      if (!mounted || generation != _generation) return;
      setState(() {
        _data = null;
        _error = '税額表を取得できません。接続・権限・機能の導入状況を確認してください。';
      });
    } finally {
      if (mounted && generation == _generation) {
        setState(() {
          _busy = false;
          _loading = false;
        });
      }
    }
  }

  Future<IncomeTaxPdfFile?> _pickPdf() async {
    final picker = widget.pickPdf;
    if (picker != null) return picker();
    final file = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: const ['pdf'],
    );
    if (file == null) return null;
    final size = file.lengthSync() ?? await file.length();
    if (size == null || size < 5 || size > incomeTaxPdfMaxBytes) {
      throw const FormatException('10MB以下のPDFファイルを選択してください');
    }
    return IncomeTaxPdfFile(name: file.name, bytes: await file.readAsBytes());
  }

  Future<void> _register() async {
    if (_busy || _unknown != null || _data?.canEdit != true) {
      return;
    }
    final generation = _generation;
    setState(() => _busy = true);
    try {
      final request =
          _retryUpload ??
          await showTaskPage<IncomeTaxUploadRequest>(
            context: context,
            builder: (_) => _IncomeTaxRegistration(
              companyId: widget.companyId,
              pickPdf: _pickPdf,
            ),
          );
      if (!mounted || generation != _generation || request == null) return;
      final confirmed =
          await showDialog<bool>(
            context: context,
            builder: (context) => AlertDialog(
              title: Text(SkoLanguageController.tr("PDFを登録")),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _registrationDetails(request.value),
                    const SizedBox(height: 12),
                    Text(
                      SkoLanguageController.tr(
                        "年度・適用期間・情報元とPDFを確認して登録してください。登録後は未検証資料として保存され、給与には使用されません。",
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context, false),
                  child: Text(SkoLanguageController.tr("キャンセル")),
                ),
                FilledButton(
                  onPressed: () => Navigator.pop(context, true),
                  child: Text(SkoLanguageController.tr("確認して登録")),
                ),
              ],
            ),
          ) ??
          false;
      if (!mounted || generation != _generation || !confirmed) return;
      setState(() {
        _unknown = request;
        _loading = true;
      });
      await _repository.registerPdf(request);
      if (!mounted || generation != _generation) return;
      setState(() {
        _unknown = null;
        _retryUpload = null;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(SkoLanguageController.tr("PDFを未検証資料として登録しました"))),
      );
      await _load();
    } on IncomeTaxUploadIncomplete {
      if (mounted && generation == _generation) {
        setState(() {
          _retryUpload = _unknown;
          _unknown = null;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              SkoLanguageController.tr(
                "PDFのアップロードを確認できませんでした。再試行またはファイルを選び直してください。",
              ),
            ),
          ),
        );
      }
    } catch (_) {
      if (mounted && generation == _generation) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              _unknown == null
                  ? SkoLanguageController.tr("登録内容を確認できませんでした。")
                  : SkoLanguageController.tr("登録結果を確認できません。再読み込みして確認してください。"),
            ),
          ),
        );
      }
    } finally {
      if (mounted && generation == _generation) {
        setState(() {
          _busy = false;
          _loading = false;
        });
      }
    }
  }

  static Widget _registrationDetails(Map<String, dynamic> value) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    mainAxisSize: MainAxisSize.min,
    children: [
      Text(
        SkoLanguageController.trParams("{value0}年 {value1}", {
          "value0": value['calendar_year'],
          "value1": SkoLanguageController.tr(
            incomeTaxKinds[value['kind']] ?? '',
          ),
        }),
      ),
      Text(
        SkoLanguageController.trParams("適用開始 {value0}", {
          "value0": value['starts_on'],
        }),
      ),
      Text(
        SkoLanguageController.trParams("適用最終日 {value0}", {
          "value0": incomeTaxIncludedLastDay(value['ends_before'] as String),
        }),
      ),
      Text('PDF ${value['file_name']}'),
      Text(
        SkoLanguageController.trParams("情報元 {value0}", {
          "value0": value['publisher'],
        }),
      ),
      Text('${value['source_url']}'),
    ],
  );

  Future<void> _openOfficialReference(String url) async {
    if (_openingOfficialReference) return;
    setState(() => _openingOfficialReference = true);
    final uri = Uri.parse(url);
    try {
      // An external browser may be unavailable even for a valid HTTPS URL.
      // Keep this fallback limited to the public official references.
      for (final mode in [
        LaunchMode.externalApplication,
        LaunchMode.inAppBrowserView,
      ]) {
        if (!mounted) return;
        try {
          final opened =
              await (widget.referenceLauncher?.call(uri, mode: mode) ??
                  launchUrl(uri, mode: mode));
          if (opened) return;
        } catch (_) {
          // Try the next presentation mode before reporting failure.
        }
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            SkoLanguageController.tr("国税庁の資料を表示できませんでした。時間をおいて再度お試しください。"),
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _openingOfficialReference = false);
    }
  }

  Future<void> _openPdf(CompanyIncomeTaxTable table) async {
    if (_busy) return;
    final generation = _generation;
    setState(() => _busy = true);
    try {
      final bytes = await _repository.downloadPdf(
        table.value['storage_path'] as String,
      );
      if (!mounted || generation != _generation) return;
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => Scaffold(
            appBar: AppBar(title: Text(table.value['file_name'].toString())),
            body: PdfPreview(
              build: (_) async => bytes,
              allowPrinting: false,
              allowSharing: false,
              canChangeOrientation: false,
              canChangePageFormat: false,
            ),
          ),
        ),
      );
    } catch (_) {
      if (mounted && generation == _generation) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(SkoLanguageController.tr("PDFを開けませんでした"))),
        );
      }
    } finally {
      if (mounted && generation == _generation) setState(() => _busy = false);
    }
  }

  Widget _tableCard(CompanyIncomeTaxTable table) => Card(
    child: ExpansionTile(
      key: PageStorageKey('income-table-${table.id}'),
      title: Text(
        SkoLanguageController.trParams("{value0}年 {value1}", {
          "value0": table.value['calendar_year'],
          "value1": SkoLanguageController.tr(
            incomeTaxKinds[table.value['kind']] ?? '',
          ),
        }),
      ),
      subtitle: Text(
        table.rulesVerified
            ? SkoLanguageController.tr("資料・計算ルール確認済み")
            : table.officialVerified
            ? SkoLanguageController.tr("資料確認済み・計算ルール未確認")
            : SkoLanguageController.tr("未検証"),
      ),
      children: [
        Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _registrationDetails(table.value),
              if (table.registeredBy != null)
                Text(
                  SkoLanguageController.trParams("登録者 {value0}", {
                    "value0": table.registeredBy,
                  }),
                ),
              Text(
                SkoLanguageController.trParams("登録日時 {value0}", {
                  "value0": table.registeredAt,
                }),
              ),
              OutlinedButton.icon(
                onPressed: _busy ? null : () => _openPdf(table),
                icon: const Icon(Icons.picture_as_pdf),
                label: Text(SkoLanguageController.tr("PDFを開く")),
              ),
            ],
          ),
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      toolbarHeight: kToolbarHeight,
      title: Text(SkoLanguageController.tr("所得税の税額表")),
      actions: [
        IconButton(
          tooltip: SkoLanguageController.tr("税額表の使い方"),
          icon: const Icon(Icons.help_outline),
          onPressed: () => showTaskPage<void>(
            context: context,
            builder: (context) => TaskPage(
              title: Text(SkoLanguageController.tr("税額表の使い方")),
              content: _data?.canEdit == true
                  ? Text(
                      SkoLanguageController.tr(
                        "PDFの登録と正式資料・計算ルールの検証は別です。新年度を事前登録しても未検証資料は給与に使用されません。共通公開や検証の操作はここでは行えません。\n\n旧年度PDFは保持します。適用最終日までの資料として登録します。公式資料の自動取得は準備中です。月額表による自動計算は、個別給与設定の「給与の税計算」で設定します。",
                      ),
                    )
                  : Text(
                      SkoLanguageController.tr(
                        "年度・適用期間・情報元とPDFを閲覧できます。未検証資料は給与に使用されません。月額表の自動計算は個別給与設定で設定します。",
                      ),
                    ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text(SkoLanguageController.tr("戻る")),
                ),
              ],
            ),
          ),
        ),
      ],
    ),
    body: SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            SkoLanguageController.tr(
              "会社内のPDF資料を管理します。給与の自動計算は「個別給与設定」→「給与の税計算」で設定します。",
            ),
          ),
          Card(
            child: ExpansionTile(
              title: Text(SkoLanguageController.tr("国税庁の公式資料")),
              subtitle: Text(SkoLanguageController.tr("源泉徴収税額表・年度別の資料")),
              children: [
                ListTile(
                  title: Text(SkoLanguageController.tr("2027年（令和9年）分の月額表PDF")),
                  trailing: const Icon(Icons.open_in_new),
                  onTap: _openingOfficialReference
                      ? null
                      : () => _openOfficialReference(
                          'https://www.nta.go.jp/publication/pamph/gensen/zeigakuhyo2027/data/01-07.pdf',
                        ),
                ),
                ListTile(
                  title: Text(SkoLanguageController.tr("2026年（令和8年）分の税額表PDF")),
                  trailing: const Icon(Icons.open_in_new),
                  onTap: _openingOfficialReference
                      ? null
                      : () => _openOfficialReference(
                          'https://www.nta.go.jp/publication/pamph/gensen/zeigakuhyo2026/data/all.pdf',
                        ),
                ),
                ListTile(
                  title: Text(SkoLanguageController.tr("年度別の税額表・関連資料")),
                  trailing: const Icon(Icons.open_in_new),
                  onTap: _openingOfficialReference
                      ? null
                      : () => _openOfficialReference(
                          'https://www.nta.go.jp/publication/pamph/01.htm',
                        ),
                ),
                Padding(
                  padding: EdgeInsets.fromLTRB(16, 0, 16, 12),
                  child: Text(
                    SkoLanguageController.tr(
                      "対象の年分を確認してください。資料を開くだけでは会社への登録や給与への反映は行われません。",
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (_unknown != null)
            Card(
              child: Padding(
                padding: EdgeInsets.all(12),
                child: Text(
                  SkoLanguageController.tr(
                    "登録結果の確認が必要です。再読み込みで確認してください。重複登録を防ぐため追加登録は停止しています。",
                  ),
                ),
              ),
            ),
          if (_data?.canEdit == true && _retryUpload != null)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  children: [
                    Text(
                      SkoLanguageController.tr(
                        "アップロード結果を確認できません。再試行または別のPDFを選択できます。",
                      ),
                    ),
                    TextButton(
                      onPressed: _busy
                          ? null
                          : () {
                              setState(() => _retryUpload = null);
                              _register();
                            },
                      child: Text(SkoLanguageController.tr("ファイルを選び直す")),
                    ),
                  ],
                ),
              ),
            ),
          if (_loading) const LinearProgressIndicator(),
          if (_error != null) Text(SkoLanguageController.tr(_error!)),
          Row(
            children: [
              Expanded(
                child: TextField(
                  key: const ValueKey('income-query-date'),
                  controller: _date,
                  enabled: !_busy,
                  decoration: InputDecoration(
                    labelText: SkoLanguageController.tr("確認日（YYYY-MM-DD）"),
                  ),
                  onChanged: (_) => setState(() => _data = null),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: DropdownButtonFormField<String>(
                  initialValue: _kind,
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: SkoLanguageController.tr("種類"),
                  ),
                  items: [
                    for (final entry in incomeTaxKinds.entries)
                      DropdownMenuItem(
                        value: entry.key,
                        child: Text(SkoLanguageController.tr(entry.value)),
                      ),
                  ],
                  onChanged: _busy
                      ? null
                      : (value) => setState(() {
                          _kind = value ?? 'monthly';
                          _data = null;
                        }),
                ),
              ),
            ],
          ),
          OutlinedButton.icon(
            onPressed: _busy ? null : _load,
            icon: const Icon(Icons.refresh),
            label: Text(SkoLanguageController.tr("再読み込み")),
          ),
          if (_data != null) ...[
            if (!_data!.canEdit)
              Text(SkoLanguageController.tr("閲覧のみ：年度・適用期間・情報元とPDFを確認できます。")),
            Text(
              _data!.selected == null
                  ? SkoLanguageController.tr("確認日の適用候補はありません")
                  : SkoLanguageController.trParams(
                      "確認日の適用候補：{value0}年 {value1}",
                      {
                        "value0": _data!.selected!.value['calendar_year'],
                        "value1": SkoLanguageController.tr(
                          incomeTaxKinds[_data!.selected!.value['kind']] ?? '',
                        ),
                      },
                    ),
            ),
            if (_data!.canEdit)
              FilledButton.icon(
                onPressed: _busy || _unknown != null ? null : _register,
                icon: const Icon(Icons.add),
                label: Text(
                  _retryUpload == null
                      ? SkoLanguageController.tr("PDFを登録")
                      : SkoLanguageController.tr("アップロードを再試行"),
                ),
              ),
            if (_data!.tables.isEmpty)
              Text(SkoLanguageController.tr("登録済み資料はありません")),
            for (final table in _data!.tables) _tableCard(table),
            if (_data!.canEdit)
              Card(
                child: ExpansionTile(
                  title: Text(SkoLanguageController.tr("変更履歴")),
                  children: [
                    for (final row in _data!.history)
                      ListTile(
                        title: Text(
                          row['event_type'] == 'verification'
                              ? SkoLanguageController.tr("検証記録")
                              : SkoLanguageController.tr("登録記録"),
                        ),
                        subtitle: Text(
                          SkoLanguageController.trParams(
                            "変更者 {value0}\n変更日時 {value1}",
                            {
                              "value0": row['actor_id'],
                              "value1": row['changed_at'],
                            },
                          ),
                        ),
                      ),
                  ],
                ),
              ),
          ],
        ],
      ),
    ),
  );
}

class _IncomeTaxRegistration extends StatefulWidget {
  const _IncomeTaxRegistration({
    required this.companyId,
    required this.pickPdf,
  });
  final String companyId;
  final IncomeTaxPdfPicker pickPdf;
  @override
  State<_IncomeTaxRegistration> createState() => _IncomeTaxRegistrationState();
}

class _IncomeTaxRegistrationState extends State<_IncomeTaxRegistration> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _year;
  late final TextEditingController _start;
  late final TextEditingController _end;
  final _url = TextEditingController();
  final _publisher = TextEditingController(text: '国税庁');
  String _kind = 'monthly';
  IncomeTaxPdfFile? _file;
  bool _picking = false;
  String? _error;
  int _defaultYear = DateTime.now().toUtc().add(const Duration(hours: 9)).year;
  @override
  void initState() {
    super.initState();
    _year = TextEditingController(text: '$_defaultYear');
    _start = TextEditingController(text: '$_defaultYear-01-01');
    _end = TextEditingController(text: '$_defaultYear-12-31');
  }

  @override
  void dispose() {
    for (final controller in [_year, _start, _end, _url, _publisher]) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _pick() async {
    if (_picking) return;
    setState(() {
      _picking = true;
      _error = null;
    });
    try {
      final file = await widget.pickPdf();
      if (mounted && file != null) setState(() => _file = file);
    } catch (_) {
      if (mounted) setState(() => _error = '10MB以下のPDFファイルを選択してください');
    } finally {
      if (mounted) setState(() => _picking = false);
    }
  }

  void _submit() {
    if (!_form.currentState!.validate()) return;
    final file = _file;
    if (file == null) {
      setState(() => _error = 'PDFを選択してください');
      return;
    }
    try {
      final request = IncomeTaxUploadRequest.create(
        companyId: widget.companyId,
        year: int.parse(_year.text.trim()),
        kind: _kind,
        startsOn: _start.text.trim(),
        endsOn: _end.text.trim(),
        sourceUrl: _url.text.trim(),
        publisher: _publisher.text.trim(),
        file: file,
      );
      Navigator.pop(context, request);
    } on FormatException catch (error) {
      setState(() => _error = error.message);
    }
  }

  Widget _field(TextEditingController controller, String label, String key) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: TextFormField(
          key: ValueKey(key),
          controller: controller,
          decoration: InputDecoration(
            labelText: SkoLanguageController.tr(label),
          ),
          validator: (text) => text == null || text.trim().isEmpty
              ? SkoLanguageController.tr("入力してください")
              : null,
        ),
      );

  @override
  Widget build(BuildContext context) {
    SkoLanguageController.watch(context);
    return TaskPage(
      title: Text(SkoLanguageController.tr("PDF資料を追加")),
      content: SizedBox(
        width: 480,
        child: SingleChildScrollView(
          child: Form(
            key: _form,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  key: const ValueKey('income-year'),
                  controller: _year,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: SkoLanguageController.tr("年度（暦年）"),
                  ),
                  validator: (text) {
                    final year = int.tryParse(text?.trim() ?? '');
                    return year == null || year < 1000 || year > 9998
                        ? SkoLanguageController.tr("年度を入力してください")
                        : null;
                  },
                  onChanged: (text) {
                    final year = int.tryParse(text);
                    if (year == null || year < 1000 || year > 9998) return;
                    if (_start.text == '$_defaultYear-01-01' &&
                        _end.text == '$_defaultYear-12-31') {
                      _start.text = '$year-01-01';
                      _end.text = '$year-12-31';
                    }
                    setState(() => _defaultYear = year);
                  },
                ),
                DropdownButtonFormField<String>(
                  initialValue: _kind,
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: SkoLanguageController.tr("種類"),
                  ),
                  items: [
                    for (final entry in incomeTaxKinds.entries)
                      DropdownMenuItem(
                        value: entry.key,
                        child: Text(SkoLanguageController.tr(entry.value)),
                      ),
                  ],
                  onChanged: (value) =>
                      setState(() => _kind = value ?? 'monthly'),
                ),
                OutlinedButton.icon(
                  onPressed: _picking ? null : _pick,
                  icon: const Icon(Icons.attach_file),
                  label: Text(
                    _file?.name ?? SkoLanguageController.tr("PDFを選択（10MB以下）"),
                  ),
                ),
                _field(_url, '公式情報元URL', 'income-source-url'),
                ExpansionTile(
                  title: Text(SkoLanguageController.tr("適用期間・情報元")),
                  subtitle: Text('${_start.text} → ${_end.text}'),
                  children: [
                    _field(_start, '適用開始（YYYY-MM-DD）', 'income-start'),
                    _field(_end, '適用最終日（YYYY-MM-DD）', 'income-end'),
                    _field(_publisher, '情報元の名称', 'income-publisher'),
                  ],
                ),
                if (_error != null) Text(SkoLanguageController.tr(_error!)),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _picking ? null : () => Navigator.pop(context),
          child: Text(SkoLanguageController.tr("戻る")),
        ),
        FilledButton(
          onPressed: _picking ? null : _submit,
          child: Text(SkoLanguageController.tr("内容を確認")),
        ),
      ],
    );
  }
}
