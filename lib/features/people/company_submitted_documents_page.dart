import '../../branding/company_logo_settings113.dart';
import '../../branding/company_logo_text113.dart';
import '../../widgets/task_page.dart';
import '../../domain/company_document_contact.dart';
// ignore_for_file: prefer_interpolation_to_compose_strings, dead_code

import 'dart:math';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:printing/printing.dart';

import 'document_photo_draft.dart';
import 'company_document_photo_row.dart';

import '../common/data_date_labels.dart';
import '../../international/language_controller.dart';
import '../payroll/payroll_confirmation_settings_page.dart';
import '../settings/company_seal_settings_page.dart';
import 'company_document_exchange_repository.dart';
import 'company_submitted_document_repository.dart';
import 'company_representative_card.dart';
import 'company_transfer_send_page.dart';

class CompanySubmittedDocumentsPage extends StatefulWidget {
  const CompanySubmittedDocumentsPage({
    super.key,
    this.companyId,
    this.rlsContract61 = false,
    this.repository,
  });
  final String? companyId;
  final bool rlsContract61;
  final CompanySubmittedDocumentRepository? repository;

  static CompanySubmittedDocumentsPage? forMember({
    required String? companyId,
    required String role,
  }) {
    if (companyId == null || companyId.isEmpty) return null;
    if (role == 'owner' || role == 'admin') {
      return const CompanySubmittedDocumentsPage();
    }
    if (role == 'manager' || role == 'viewer') {
      return CompanySubmittedDocumentsPage(
        companyId: companyId,
        rlsContract61: true,
      );
    }
    return null;
  }

  @override
  State<CompanySubmittedDocumentsPage> createState() =>
      _CompanySubmittedDocumentsPageState();
}

class _CompanySubmittedDocumentsPageState
    extends State<CompanySubmittedDocumentsPage> {
  late final _repository =
      widget.repository ??
      CompanySubmittedDocumentRepository.maybeCreate(
        companyId: widget.companyId,
        rlsContract61: widget.rlsContract61,
      );
  final _exchange = CompanyDocumentExchangeRepository.maybeCreate();
  final _imagePicker = ImagePicker();
  final _selected = <String>{};
  final _receiveCode = TextEditingController();
  final _note = TextEditingController();
  final _companyName = TextEditingController();
  final _companyAddress = TextEditingController();
  final _corporateNumber = TextEditingController();
  final _companyPhone = TextEditingController();
  final _companyFax = TextEditingController();
  final _contactLabels = List.generate(2, (_) => TextEditingController());
  final _contactValues = List.generate(2, (_) => TextEditingController());
  final _companyEmail = TextEditingController();
  final _bankName = TextEditingController();
  final _bankBranch = TextEditingController();
  final _bankAccountNumber = TextEditingController();
  final _bankAccountHolder = TextEditingController();

  List<Map<String, dynamic>> _documents = const [];
  bool _loading = true;
  bool _busy = false;
  bool _canEditDocuments = false;
  bool _canEditCompany = false;
  bool _bankVisible = false;
  bool _canSend = false;
  String? _targetCompany;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    for (final controller in [
      _receiveCode,
      _note,
      _companyName,
      _companyAddress,
      _corporateNumber,
      _companyPhone,
      _companyFax,
      ..._contactLabels,
      ..._contactValues,
      _companyEmail,
      _bankName,
      _bankBranch,
      _bankAccountNumber,
      _bankAccountHolder,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _openCommonSend() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => const CompanyTransferSendPage(
          title: '会社提出書類を送信',
          sourceKind: 'company',
          subjectLabel: '会社提出書類',
          workerIds: <String>{},
          description: '会社単位の提出書類を、接続済み親会社へ全部または選択して送信します。',
        ),
      ),
    );
  }

  Future<void> _load() async {
    final repository = _repository;
    if (repository == null) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = '会社データを取得できません。ログイン状態を確認してください。';
        });
      }
      return;
    }
    try {
      final workspace = widget.companyId == null
          ? null
          : await repository.loadWorkspace();
      final results = workspace == null
          ? await Future.wait<Object>([
              repository.listDocuments(),
              repository.loadCompanyData(),
            ])
          : <Object>[workspace['documents'], workspace['company']];
      final rows = List<Map<String, dynamic>>.from(results[0] as List);
      final company = Map<String, dynamic>.from(results[1] as Map);
      if (!mounted) return;
      _companyName.text = company['name']?.toString() ?? '';
      _companyAddress.text = company['address']?.toString() ?? '';
      _corporateNumber.text = company['corporate_number']?.toString() ?? '';
      _companyPhone.text = company['phone']?.toString() ?? '';
      _companyFax.text = company['fax']?.toString() ?? '';
      _companyEmail.text = company['email']?.toString() ?? '';
      final contacts = CompanyDocumentContact.parse(
        company['document_contacts'],
      );
      for (var i = 0; i < 2; i++) {
        _contactLabels[i].text = i < contacts.length ? contacts[i].label : '';
        _contactValues[i].text = i < contacts.length ? contacts[i].value : '';
      }
      _bankName.text = company['bank_name']?.toString() ?? '';
      _bankBranch.text = company['bank_branch']?.toString() ?? '';
      _bankAccountNumber.text =
          company['bank_account_number']?.toString() ?? '';
      _bankAccountHolder.text =
          company['bank_account_holder']?.toString() ?? '';
      setState(() {
        _canEditDocuments =
            workspace == null || workspace['can_edit_documents'] == true;
        _canEditCompany =
            workspace == null || workspace['can_edit_company'] == true;
        _bankVisible = workspace == null || workspace['bank_visible'] == true;
        _canSend = workspace == null || workspace['can_send'] == true;
        _documents = rows;
        _selected.removeWhere(
          (id) => !rows.any((row) => row['id']?.toString() == id),
        );
        _loading = false;
        _error = null;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = error.toString();
        _documents = const [];
        _selected.clear();
        _canEditDocuments = _canEditCompany = _bankVisible = _canSend = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    SkoLanguageController.watch(context);
    return Scaffold(
      appBar: AppBar(
        title: CompanyLogoText113(SkoLanguageController.tr("会社データ")),
        actions: [
          if (_canSend)
            IconButton(
              tooltip: SkoLanguageController.tr("会社提出書類を送信"),
              onPressed: _busy ? null : _openCommonSend,
              icon: const Icon(Icons.send_outlined),
            ),
          if (_canEditDocuments)
            IconButton(
              tooltip: SkoLanguageController.tr("書類種類を追加"),
              onPressed: _busy ? null : _create,
              icon: const Icon(Icons.add_circle_outline),
            ),
          IconButton(
            tooltip: SkoLanguageController.tr("再読み込み"),
            onPressed: _busy ? null : _reload,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: SafeArea(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : _error != null
            ? Center(
                child: CompanyLogoText113(
                  SkoLanguageController.trError(_error!),
                  textAlign: TextAlign.center,
                ),
              )
            : ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  _companyDataCard(),
                  if (!_canEditCompany)
                    Padding(
                      padding: const EdgeInsets.all(12),
                      child: CompanyLogoText113(
                        SkoLanguageController.isEnglish
                            ? 'Card editing applies to company documents. Company settings and external delivery require an administrator.'
                            : 'このカードの編集権限は会社書類が対象です。会社設定の変更・社外送信は管理者が行います。',
                      ),
                    ),
                  if (_canEditCompany) const CompanyRepresentativeCard(),
                  if (_canEditCompany)
                    Card(child: ListTile(
                      leading: const Icon(Icons.image_outlined),
                      title: Text(SkoLanguageController.isEnglish ? 'Company logo' : '会社ロゴ'),
                      subtitle: Text(SkoLanguageController.isEnglish ? 'Upload image / display ON or OFF' : 'ロゴ登録・表示ON／OFF'),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: _busy ? null : () => Navigator.of(context).push<void>(MaterialPageRoute(builder: (_) => const CompanyLogoSettings113())),
                    )),
                  if (_canEditCompany)
                    Card(
                      child: ListTile(
                        leading: const Icon(Icons.approval_outlined),
                        title: CompanyLogoText113(SkoLanguageController.tr('会社角印')),
                        subtitle: CompanyLogoText113(SkoLanguageController.tr('会社角印のON／OFF')),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: _busy
                            ? null
                            : () => Navigator.of(context).push<void>(
                                MaterialPageRoute(
                                  builder: (_) =>
                                      const CompanySealSettingsPage(),
                                ),
                              ),
                      ),
                    ),
                  if (_canEditCompany)
                    Card(
                      child: ListTile(
                        leading: const Icon(Icons.event_available_outlined),
                        title: CompanyLogoText113(SkoLanguageController.tr('給与の締め日・給料日・確認者')),
                        subtitle: CompanyLogoText113(SkoLanguageController.tr('会社共通の給与設定')),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: _busy
                            ? null
                            : () => Navigator.of(context).push<void>(
                                MaterialPageRoute(
                                  builder: (_) =>
                                      const PayrollConfirmationSettingsPage(),
                                ),
                              ),
                      ),
                    ),
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      CompanyLogoText113(
                        SkoLanguageController.tr("書類"),
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const Spacer(),
                      if (_canEditDocuments)
                        OutlinedButton.icon(
                          onPressed: _busy ? null : _create,
                          icon: const Icon(Icons.add_circle_outline),
                          label: CompanyLogoText113(SkoLanguageController.tr("追加")),
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (_documents.isEmpty)
                    Card(
                      child: Padding(
                        padding: EdgeInsets.all(18),
                        child: CompanyLogoText113(
                          SkoLanguageController.tr("会社提出書類はまだ登録されていません"),
                        ),
                      ),
                    ),
                  for (final row in _documents) _documentCard(row),
                  if (false && _selected.isNotEmpty) ...[
                    const SizedBox(height: 20),
                    CompanyLogoText113(
                      SkoLanguageController.trParams("上位会社へ送信（{value0}件）", {
                        "value0": _selected.length.toString(),
                      }),
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _receiveCode,
                      decoration: InputDecoration(
                        labelText: SkoLanguageController.tr("上位会社の受取コード"),
                        prefixIcon: Icon(Icons.vpn_key_outlined),
                      ),
                      onChanged: (_) => setState(() => _targetCompany = null),
                    ),
                    const SizedBox(height: 8),
                    OutlinedButton.icon(
                      onPressed: _busy ? null : _resolveTarget,
                      icon: const Icon(Icons.verified_outlined),
                      label: CompanyLogoText113(SkoLanguageController.tr("送信先会社を確認")),
                    ),
                    if (_targetCompany != null)
                      ListTile(
                        leading: const Icon(Icons.business_outlined),
                        title: CompanyLogoText113(SkoLanguageController.tr("送信先")),
                        subtitle: CompanyLogoText113(
                          _targetCompany!,
                          style: const TextStyle(fontWeight: FontWeight.w900),
                        ),
                      ),
                    TextField(
                      controller: _note,
                      maxLines: 3,
                      maxLength: 2000,
                      decoration: InputDecoration(
                        labelText: SkoLanguageController.tr("案内・メモ（任意）"),
                      ),
                    ),
                    FilledButton.icon(
                      onPressed: _busy || _targetCompany == null
                          ? null
                          : _confirmSend,
                      icon: const Icon(Icons.send_outlined),
                      label: CompanyLogoText113(SkoLanguageController.tr("内容を確認して送信")),
                    ),
                  ],
                ],
              ),
      ),
    );
  }

  Widget _companyDataCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            CompanyLogoText113(
              SkoLanguageController.tr("会社情報"),
              style: Theme.of(
                context,
              ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 12),
            _companyField(_companyName, '会社名'),
            _companyField(_companyAddress, '会社住所', maxLines: 2),
            _companyField(
              _corporateNumber,
              '法人番号（任意・13桁、個人事業主は空欄）',
              keyboardType: TextInputType.number,
            ),
            _companyField(
              _companyPhone,
              '会社電話番号',
              keyboardType: TextInputType.phone,
            ),
            _companyField(
              _companyFax,
              '会社FAX番号',
              keyboardType: TextInputType.phone,
            ),
            _companyField(
              _companyEmail,
              'メールアドレス',
              keyboardType: TextInputType.emailAddress,
            ),
            const Divider(height: 26),
            CompanyLogoText113(SkoLanguageController.tr('帳票に載せる自由連絡先（任意・2件）')),
            CompanyLogoText113(
              SkoLanguageController.tr(
                '請求書・支払証明書・注文書・請書・給与明細に表示します。個人プロフィールとは別です。',
              ),
            ),
            for (var i = 0; i < 2; i++) ...[
              _companyField(_contactLabels[i], '自由連絡先${i + 1}・項目名'),
              _companyField(_contactValues[i], '自由連絡先${i + 1}・内容', maxLines: 2),
            ],
            if (_bankVisible) ...[
              const Divider(height: 26),
              _companyField(_bankName, '銀行名'),
              _companyField(_bankBranch, '支店名'),
              _companyField(
                _bankAccountNumber,
                '口座番号',
                keyboardType: TextInputType.number,
              ),
              _companyField(_bankAccountHolder, '口座名義'),
            ],
            const SizedBox(height: 6),
            if (_canEditCompany)
              FilledButton.icon(
                onPressed: _busy ? null : _saveCompanyData,
                icon: const Icon(Icons.save_outlined),
                label: CompanyLogoText113(SkoLanguageController.tr("会社データを保存")),
              ),
          ],
        ),
      ),
    );
  }

  Widget _companyField(
    TextEditingController controller,
    String label, {
    int maxLines = 1,
    TextInputType? keyboardType,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: TextField(
        controller: controller,
        readOnly: !_canEditCompany,
        maxLines: maxLines,
        keyboardType: keyboardType,
        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
        ),
      ),
    );
  }

  Future<void> _saveCompanyData() async {
    final repository = _repository;
    if (repository == null || _busy) return;
    final corporate = _corporateNumber.text.replaceAll(RegExp(r'[^0-9]'), '');
    if (corporate.isNotEmpty && corporate.length != 13) {
      setState(() => _error = '法人番号は13桁で入力してください。');
      return;
    }
    var notifyPartners = false;
    try {
      notifyPartners = await repository.companyChangeNoticeEnabled();
    } catch (_) {}
    if (!mounted) return;
    if (notifyPartners) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: CompanyLogoText113(SkoLanguageController.tr("会社情報を変更しますか？")),
          content: CompanyLogoText113(
            SkoLanguageController.tr(
              "契約会社に変更を通知します。相手の旧登録情報は記録に残り、相手が確認して更新します。契約単価は変更しません。",
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: CompanyLogoText113(SkoLanguageController.tr("戻る")),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: CompanyLogoText113(SkoLanguageController.tr("保存して通知")),
            ),
          ],
        ),
      );
      if (confirmed != true) return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await repository.saveCompanyData(
        documentContacts: CompanyDocumentContact.parse([
          for (var i = 0; i < 2; i++)
            {'label': _contactLabels[i].text, 'value': _contactValues[i].text},
        ]),
        name: _companyName.text,
        address: _companyAddress.text,
        corporateNumber: corporate,
        phone: _companyPhone.text,
        fax: _companyFax.text,
        email: _companyEmail.text,
        bankName: _bankName.text,
        bankBranch: _bankBranch.text,
        bankAccountNumber: _bankAccountNumber.text,
        bankAccountHolder: _bankAccountHolder.text,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: CompanyLogoText113(SkoLanguageController.tr("会社データを保存しました"))),
      );
    } catch (error) {
      if (!mounted) return;
      setState(
        () => _error = error is FormatException
            ? SkoLanguageController.trError(error.toString())
            : '会社データを保存できませんでした: $error',
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _documentCard(Map<String, dynamic> row) {
    final id = row['id']?.toString() ?? '';
    final paths = CompanySubmittedDocumentRepository.attachmentPaths(row);
    final path = paths.isEmpty ? '' : paths.first;
    final expires = row['expires_at']?.toString() ?? '';
    return Card(
      child: Column(
        children: [
          CheckboxListTile(
            value: _selected.contains(id),
            onChanged: !_canSend || path.isEmpty
                ? null
                : (value) => setState(() {
                    if (value == true) {
                      _selected.add(id);
                    } else {
                      _selected.remove(id);
                    }
                  }),
            title: CompanyLogoText113(
              row['name']?.toString() ?? SkoLanguageController.tr("会社提出書類"),
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
            subtitle: CompanyLogoText113(
              [
                path.isEmpty
                    ? SkoLanguageController.tr("PDF・画像未登録")
                    : SkoLanguageController.trParams("提出ファイル {value0}枚登録済み", {
                        "value0": paths.length,
                      }),
                if (expires.isNotEmpty)
                  SkoLanguageController.trParams("有効期限 {value0}", {
                    "value0": expires,
                  }),
                if ((row['notes']?.toString() ?? '').isNotEmpty)
                  row['notes'].toString(),
                ...DataDateLabels.labels(
                  createdAt: row['created_at'],
                  updatedAt: row['updated_at'],
                ),
              ].join(' / '),
            ),
            secondary: const Icon(Icons.business_center_outlined),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                if (_canEditDocuments)
                  OutlinedButton.icon(
                    onPressed: _busy ? null : () => _pickFile(row),
                    icon: const Icon(Icons.upload_file_outlined),
                    label: CompanyLogoText113(
                      path.isEmpty
                          ? SkoLanguageController.tr("カメラ・写真・ファイル")
                          : SkoLanguageController.tr("書類を差替"),
                    ),
                  ),
                const SizedBox(width: 8),
                if (_canEditDocuments)
                  TextButton.icon(
                    onPressed: _busy || _repository?.supportsPhotoSets != true
                        ? null
                        : () => _pickMultiplePhotos(row),
                    icon: const Icon(Icons.photo_library_outlined),
                    label: CompanyLogoText113(
                      _repository?.supportsPhotoSets == true
                          ? SkoLanguageController.tr("写真を管理")
                          : SkoLanguageController.tr("複数写真は準備中"),
                    ),
                  ),
                if (path.isNotEmpty)
                  TextButton(
                    onPressed: _busy ? null : () => _previewSavedPhoto(path),
                    child: CompanyLogoText113(SkoLanguageController.tr("書類をプレビュー")),
                  ),
                const SizedBox(width: 8),
                if (_canEditDocuments)
                  TextButton(
                    onPressed: _busy ? null : () => _edit(row),
                    child: CompanyLogoText113(SkoLanguageController.tr("編集")),
                  ),
                if (_canEditDocuments)
                  TextButton.icon(
                    onPressed: _busy ? null : () => _archive(row),
                    icon: const Icon(Icons.delete_outline),
                    label: CompanyLogoText113(SkoLanguageController.tr("一覧から削除")),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _create() async {
    final draft = await _metadataDialog();
    if (draft == null || _repository == null) return;
    setState(() => _busy = true);
    try {
      await _repository.createDocument(
        name: draft.name,
        expiresAt: draft.expiresAt,
        notes: draft.notes,
      );
      await _load();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _edit(Map<String, dynamic> row) async {
    final draft = await _metadataDialog(row: row);
    if (draft == null || _repository == null) return;
    setState(() => _busy = true);
    try {
      await _repository.updateMetadata(
        id: row['id'].toString(),
        name: draft.name,
        expiresAt: draft.expiresAt,
        notes: draft.notes,
      );
      await _load();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<_DocumentDraft?> _metadataDialog({Map<String, dynamic>? row}) async {
    final name = TextEditingController(text: row?['name']?.toString() ?? '');
    final notes = TextEditingController(text: row?['notes']?.toString() ?? '');
    DateTime? expiresAt = _parseDate(row?['expires_at']);
    final result = await showTaskPage<_DocumentDraft>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => TaskPage(
          title: CompanyLogoText113(
            row == null
                ? SkoLanguageController.tr("会社提出書類を追加")
                : SkoLanguageController.tr("会社提出書類を編集"),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: name,
                  autofocus: true,
                  decoration: InputDecoration(
                    labelText: SkoLanguageController.tr("書類種類 *"),
                    hintText: SkoLanguageController.tr("例：建設業許可証"),
                  ),
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: CompanyLogoText113(SkoLanguageController.tr("有効期限")),
                  subtitle: CompanyLogoText113(
                    expiresAt == null
                        ? SkoLanguageController.tr("設定なし")
                        : _formatDate(expiresAt!),
                  ),
                  trailing: const Icon(Icons.calendar_month_outlined),
                  onTap: () async {
                    final now = DateTime.now();
                    final picked = await showDatePicker(
                      context: dialogContext,
                      initialDate: expiresAt ?? now,
                      firstDate: DateTime(1950),
                      lastDate: DateTime(now.year + 30),
                    );
                    if (picked != null) {
                      setDialogState(() => expiresAt = picked);
                    }
                  },
                ),
                TextField(
                  controller: notes,
                  maxLines: 3,
                  decoration: InputDecoration(
                    labelText: SkoLanguageController.tr("メモ"),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: CompanyLogoText113(SkoLanguageController.tr("キャンセル")),
            ),
            FilledButton(
              onPressed: () {
                if (name.text.trim().isEmpty) return;
                Navigator.pop(
                  dialogContext,
                  _DocumentDraft(
                    name: name.text.trim(),
                    expiresAt: expiresAt,
                    notes: notes.text.trim(),
                  ),
                );
              },
              child: CompanyLogoText113(SkoLanguageController.tr("保存")),
            ),
          ],
        ),
      ),
    );
    name.dispose();
    notes.dispose();
    return result;
  }

  // Keep all selected sides in memory until the user confirms the set.
  // Existing server attachments are never overwritten by a second photo.
  Future<void> _pickMultiplePhotos(Map<String, dynamic> row) async {
    final photos = DocumentPhotoDraft<Object>(
      CompanySubmittedDocumentRepository.attachmentPaths(row),
    );
    var saving = false;
    String? saveError;
    if (!mounted || _busy || (row['id']?.toString() ?? '').isEmpty) return;
    await showTaskPage<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, refresh) => TaskPage(
          title: CompanyLogoText113(
            SkoLanguageController.trParams("書類の写真（表・裏）: {value0}", {
              "value0": row['name'] ?? '',
            }),
          ),
          scrollable: true,
          content: SizedBox(
            width: 340,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (saveError != null) CompanyLogoText113(saveError!),
                  for (var i = 0; i < photos.length; i++)
                    CompanyDocumentPhotoRow(
                      label: i == 0
                          ? '表面'
                          : i == 1
                          ? '裏面'
                          : '追加写真 ${i - 1}',
                      subtitle: photos.photos[i] is XFile
                          ? (photos.photos[i] as XFile).name
                          : '登録済み',
                      onMoveUp: saving || i == 0
                          ? null
                          : () => refresh(() => photos.move(i, i - 1)),
                      onMoveDown: saving || i == photos.length - 1
                          ? null
                          : () => refresh(() => photos.move(i, i + 1)),
                      onReplace: saving
                          ? null
                          : () async {
                              final picked = await _imagePicker.pickImage(
                                source: ImageSource.gallery,
                                imageQuality: 90,
                                maxWidth: 2600,
                              );
                              if (picked != null && dialogContext.mounted) {
                                refresh(() => photos.replaceAt(i, picked));
                              }
                            },
                      onRemove: saving
                          ? null
                          : () => refresh(() => photos.removeAt(i)),
                      onPreview: () async {
                        final selected = photos.photos[i];
                        if (selected is String) {
                          await _previewSavedPhoto(selected);
                          return;
                        }
                        final bytes = await (selected as XFile).readAsBytes();
                        if (!context.mounted || !dialogContext.mounted) return;
                        await showDialog<void>(
                          context: context,
                          builder: (previewContext) => AlertDialog(
                            content: InteractiveViewer(
                              child: Image.memory(bytes, fit: BoxFit.contain),
                            ),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.pop(previewContext),
                                child: CompanyLogoText113(SkoLanguageController.tr("閉じる")),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  TextButton.icon(
                    onPressed: saving
                        ? null
                        : () async {
                            final picked = await _imagePicker.pickImage(
                              source: ImageSource.camera,
                              imageQuality: 90,
                              maxWidth: 2600,
                            );
                            if (picked != null &&
                                context.mounted &&
                                dialogContext.mounted) {
                              refresh(() => photos.add(picked));
                            }
                          },
                    icon: const Icon(Icons.add_a_photo_outlined),
                    label: CompanyLogoText113(SkoLanguageController.tr("写真を撮影して追加")),
                  ),
                  TextButton.icon(
                    onPressed: saving
                        ? null
                        : () async {
                            final picked = await _imagePicker.pickMultiImage(
                              imageQuality: 90,
                              maxWidth: 2600,
                            );
                            if (context.mounted &&
                                dialogContext.mounted &&
                                picked.isNotEmpty) {
                              refresh(() => photos.addAll(picked));
                            }
                          },
                    icon: const Icon(Icons.add_photo_alternate_outlined),
                    label: CompanyLogoText113(SkoLanguageController.tr("ライブラリから追加")),
                  ),
                  const SizedBox(height: 8),
                  CompanyLogoText113(
                    SkoLanguageController.trParams(
                      "選択中: {value0}枚（保存前） / 表裏: {value1}",
                      {
                        "value0": photos.length,
                        "value1": photos.hasFrontAndBack
                            ? SkoLanguageController.tr("選択済み")
                            : SkoLanguageController.tr("未完了"),
                      },
                    ),
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  CompanyLogoText113(
                    SkoLanguageController.tr(
                      "登録写真と追加写真をまとめて保存します。矢印で表・裏・追加写真の順序を変更できます。差し替えボタンでその位置の写真を変更できます。「写真を削除」で選択から外し、「写真を保存」で反映します。閉じるだけでは変更されません。",
                    ),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            FilledButton(
              onPressed: saving
                  ? null
                  : () async {
                      refresh(() {
                        saving = true;
                        saveError = null;
                      });
                      try {
                        final files =
                            <
                              ({
                                Uint8List bytes,
                                String filename,
                                String contentType,
                              })
                            >[];
                        final selected = List<Object>.of(photos.photos);
                        final retained = selected.whereType<String>().toList();
                        final insertionIndices = <int>[];
                        for (var i = 0; i < selected.length; i++) {
                          if (selected[i] is! XFile) continue;
                          final photo = selected[i] as XFile;
                          insertionIndices.add(i);
                          files.add((
                            bytes: await photo.readAsBytes(),
                            filename: photo.name,
                            contentType: photo.mimeType ?? 'image/jpeg',
                          ));
                        }
                        await _repository!.savePhotos(
                          id: row['id'].toString(),
                          retainedPaths: List.of(retained),
                          files: files,
                          insertionIndices: insertionIndices,
                          expectedPaths:
                              CompanySubmittedDocumentRepository.attachmentPaths(
                                row,
                              ),
                        );
                        if (!dialogContext.mounted) return;
                        Navigator.pop(dialogContext);
                        await _load();
                      } catch (error) {
                        if (dialogContext.mounted) {
                          refresh(() {
                            saving = false;
                            saveError = '保存できませんでした: $error';
                          });
                        }
                      }
                    },
              child: CompanyLogoText113(
                saving
                    ? SkoLanguageController.tr("保存中")
                    : SkoLanguageController.tr("写真を保存"),
              ),
            ),
            TextButton(
              onPressed: saving || photos.isEmpty
                  ? null
                  : () => refresh(photos.clear),
              child: CompanyLogoText113(SkoLanguageController.tr("選択をすべて解除")),
            ),
            TextButton(
              onPressed: saving ? null : () => Navigator.pop(dialogContext),
              child: CompanyLogoText113(SkoLanguageController.tr('戻る')),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _previewSavedPhoto(String path) async {
    try {
      final bytes = await _repository!.downloadAttachment(path);
      if (!mounted) return;
      if (path.toLowerCase().endsWith('.pdf')) {
        await Navigator.of(context).push<void>(
          MaterialPageRoute(
            builder: (_) => Scaffold(
              appBar: AppBar(title: CompanyLogoText113(SkoLanguageController.tr("添付PDF"))),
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
      await showDialog<void>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          content: InteractiveViewer(
            child: Image.memory(
              bytes,
              errorBuilder: (_, error, stack) =>
                  CompanyLogoText113(SkoLanguageController.tr("写真を表示できませんでした。")),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: CompanyLogoText113(SkoLanguageController.tr("閉じる")),
            ),
          ],
        ),
      );
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: CompanyLogoText113(
              SkoLanguageController.trParams("写真を表示できませんでした: {value0}", {
                "value0": error,
              }),
            ),
          ),
        );
      }
    }
  }

  Future<void> _pickFile(Map<String, dynamic> row) async {
    final source = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(Icons.camera_alt_outlined),
              title: CompanyLogoText113(SkoLanguageController.tr("カメラで撮影")),
              onTap: () => Navigator.pop(sheetContext, 'camera'),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: CompanyLogoText113(SkoLanguageController.tr("写真ライブラリから選択")),
              onTap: () => Navigator.pop(sheetContext, 'photo'),
            ),
            ListTile(
              leading: const Icon(Icons.upload_file_outlined),
              title: CompanyLogoText113(SkoLanguageController.tr("PDF・ファイルから選択")),
              onTap: () => Navigator.pop(sheetContext, 'file'),
            ),
          ],
        ),
      ),
    );
    if (source == null || !mounted) return;

    if (source == 'camera' || source == 'photo') {
      final image = await _imagePicker.pickImage(
        source: source == 'camera' ? ImageSource.camera : ImageSource.gallery,
        imageQuality: 90,
        maxWidth: 2600,
      );
      if (image == null) return;
      await _uploadDocumentBytes(
        row: row,
        bytes: await image.readAsBytes(),
        filename: image.name,
        contentType: image.mimeType ?? 'image/jpeg',
      );
      return;
    }

    final file = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: const ['pdf', 'jpg', 'jpeg', 'png', 'heic', 'heif'],
    );
    if (file == null) return;
    await _uploadDocumentBytes(
      row: row,
      bytes: await file.readAsBytes(),
      filename: file.name,
      contentType: _contentType(file.extension),
    );
  }

  Future<void> _uploadDocumentBytes({
    required Map<String, dynamic> row,
    required List<int> bytes,
    required String filename,
    required String contentType,
  }) async {
    final repository = _repository;
    if (repository == null) return;
    setState(() => _busy = true);
    try {
      await repository.upload(
        id: row['id'].toString(),
        bytes: Uint8List.fromList(bytes),
        filename: filename,
        contentType: contentType,
      );
      await _load();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _archive(Map<String, dynamic> row) async {
    if (_repository == null) return;
    final name = row['name']?.toString() ?? '会社提出書類';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: CompanyLogoText113(SkoLanguageController.tr("会社提出書類を一覧から削除")),
        content: CompanyLogoText113(
          SkoLanguageController.trParams(
            "{value0}を一覧から外します。履歴・送信済みデータは削除しません。",
            {"value0": name},
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: CompanyLogoText113(SkoLanguageController.tr("戻る")),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: CompanyLogoText113(SkoLanguageController.tr("一覧から削除")),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    setState(() => _busy = true);
    try {
      await _repository.archive(row['id'].toString());
      await _load();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _resolveTarget() async {
    final exchange = _exchange;
    if (exchange == null || _receiveCode.text.trim().isEmpty) return;
    final row = await exchange.resolveReceiveCode(_receiveCode.text);
    if (!mounted) return;
    setState(() => _targetCompany = row['company_name']?.toString());
  }

  Future<void> _confirmSend() async {
    final exchange = _exchange;
    final target = _targetCompany;
    if (exchange == null || target == null) return;
    final selectedRows = _documents
        .where((row) => _selected.contains(row['id']?.toString()))
        .toList(growable: false);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: CompanyLogoText113(SkoLanguageController.tr("送信内容の最終確認")),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CompanyLogoText113(
                SkoLanguageController.trParams("送信先: {value0}", {
                  "value0": target,
                }),
              ),
              const SizedBox(height: 8),
              for (final row in selectedRows)
                CompanyLogoText113(
                  '・' +
                      (row['name']?.toString() ??
                          SkoLanguageController.tr("会社提出書類")),
                ),
              const SizedBox(height: 12),
              CompanyLogoText113(
                SkoLanguageController.tr("会社提出書類として、出所会社を保持したまま上位会社へ送信します。"),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: CompanyLogoText113(SkoLanguageController.tr("戻る")),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: CompanyLogoText113(SkoLanguageController.tr("この内容で送信")),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    setState(() => _busy = true);
    try {
      await exchange.send(
        requestId: _requestId(),
        receiveCode: _receiveCode.text,
        items: [
          for (final row in selectedRows)
            {'id': row['id'].toString(), 'kind': 'company'},
        ],
        note: _note.text,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: CompanyLogoText113(
            SkoLanguageController.trParams("{value0}へ会社提出書類を送信しました", {
              "value0": target,
            }),
          ),
        ),
      );
      setState(() {
        _selected.clear();
        _targetCompany = null;
      });
      _receiveCode.clear();
      _note.clear();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _reload() {
    setState(() => _loading = true);
    _load();
  }

  DateTime? _parseDate(Object? value) {
    final text = value?.toString();
    return text == null || text.isEmpty ? null : DateTime.tryParse(text);
  }

  String _formatDate(DateTime value) {
    return value.year.toString() +
        '/' +
        value.month.toString().padLeft(2, '0') +
        '/' +
        value.day.toString().padLeft(2, '0');
  }

  String _contentType(String? extension) {
    return switch (extension?.toLowerCase()) {
      'pdf' => 'application/pdf',
      'png' => 'image/png',
      'heic' => 'image/heic',
      'heif' => 'image/heif',
      _ => 'image/jpeg',
    };
  }

  String _requestId() {
    final random = Random.secure();
    final bytes = List<int>.generate(16, (_) => random.nextInt(256));
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;
    final hex = bytes
        .map((value) => value.toRadixString(16).padLeft(2, '0'))
        .join();
    return hex.substring(0, 8) +
        '-' +
        hex.substring(8, 12) +
        '-' +
        hex.substring(12, 16) +
        '-' +
        hex.substring(16, 20) +
        '-' +
        hex.substring(20);
  }
}

class _DocumentDraft {
  const _DocumentDraft({
    required this.name,
    required this.expiresAt,
    required this.notes,
  });

  final String name;
  final DateTime? expiresAt;
  final String notes;
}
