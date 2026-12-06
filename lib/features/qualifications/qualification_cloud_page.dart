import '../../branding/company_logo_text113.dart';
import '../../widgets/task_page.dart';
import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../auth/secondary_reset_session_guard.dart';

import '../../domain/company_data_transfer.dart';
import '../common/data_date_labels.dart';
import '../people/personnel_export_page.dart';
import '../../international/language_controller.dart';
import 'qualification_cloud_repository.dart';
import 'qualification_send_page.dart';
import 'qualification_certificate_page.dart';
import 'qualification_certificate_repository.dart';
import '../shared/resource_registration_card.dart';

class QualificationCloudPage extends StatefulWidget {
  const QualificationCloudPage({
    super.key,
    this.repository,
    this.certificateRepository,
  });
  @visibleForTesting
  final QualificationCloudRepository? repository;
  @visibleForTesting
  final QualificationCertificateRepository? certificateRepository;

  @override
  State<QualificationCloudPage> createState() => _QualificationCloudPageState();
}

class _QualificationCloudPageState extends State<QualificationCloudPage> {
  late final QualificationCloudRepository? _repository;
  final _workerQueryController = TextEditingController();
  final _qualificationQueryController = TextEditingController();

  List<Map<String, dynamic>> _masters = [];
  List<Map<String, dynamic>> _workers = [];
  List<Map<String, dynamic>> _qualifications = [];
  bool Function()? _galleryLease;
  int _galleryGeneration = 0;
  final _galleryChanges = ValueNotifier(0);
  bool _loading = true;
  bool _registrationDialogOpen = false;
  bool _canManageMaster = false;
  bool _canManageWorkerQualifications = false;
  bool _showExpiringOnly = false;
  bool _canEditCertificates = false;
  late final QualificationCertificateRepository? _certificateRepository;
  String _workerQuery = '';
  String _qualificationQuery = '';
  String? _selectedWorkerId;
  String? _error;

  SecondaryResetSessionGuard? _pageSessionGuard;
  bool _pageSessionInvalidated = false;

  bool _pageSessionObservedInvalid = false;

  bool get _pageSessionCurrent {
    if (_pageSessionInvalidated || _pageSessionObservedInvalid) return false;
    if (_pageSessionGuard?.isCurrent != true) {
      // A build/request that observes a silent session change retires this State.
      // Even a later silent return to the original SID must not reveal old rows.
      _pageSessionObservedInvalid = true;
      return false;
    }
    return true;
  }

  void _bindPageSession() {
    final repository = _repository;
    if (repository == null) {
      _pageSessionInvalidated = true;
      return;
    }
    try {
      _pageSessionGuard = SecondaryResetSessionGuard(
        currentSession: () => repository.currentSession,
        changes: repository.attachmentAuthChanges,
        onInvalidated: _invalidatePageSession,
      );
    } catch (_) {
      _pageSessionInvalidated = true;
    }
  }

  void _invalidatePageSession() {
    if (!mounted || _pageSessionInvalidated) return;
    setState(() {
      _pageSessionInvalidated = true;
      _galleryGeneration++;
      _galleryChanges.value++;
      _galleryLease = null;
      _selectedWorkerId = null;
      _masters = [];
      _workers = [];
      _qualifications = [];
      _canManageMaster = false;
      _canManageWorkerQualifications = false;
      _canEditCertificates = false;
      _workerQueryController.clear();
      _qualificationQueryController.clear();
      _workerQuery = '';
      _qualificationQuery = '';
      _loading = false;
      _error = null;
    });
  }

  Widget _sessionChangedPage() => Scaffold(
    appBar: AppBar(
      title: CompanyLogoText113(
        SkoLanguageController.isEnglish
            ? 'Session changed'
            : SkoLanguageController.tr("ログイン状態が変わりました"),
      ),
    ),
    body: Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: CompanyLogoText113(
          SkoLanguageController.isEnglish
              ? 'Close this page and reopen it from your current account.'
              : SkoLanguageController.tr("この画面を閉じて、現在のアカウントから開き直してください。"),
          textAlign: TextAlign.center,
        ),
      ),
    ),
  );

  @override
  void initState() {
    super.initState();
    _repository =
        widget.repository ?? QualificationCloudRepository.maybeCreate();
    // An injected main repository must not silently mix with the global client.
    _certificateRepository =
        widget.certificateRepository ??
        (widget.repository == null
            ? QualificationCertificateRepository.maybeCreate()
            : null);
    _bindPageSession();
    if (_pageSessionCurrent) _load();
  }

  @override
  void dispose() {
    unawaited(_pageSessionGuard?.close());
    _galleryGeneration++;
    _galleryChanges.value++;
    _galleryChanges.dispose();
    _workerQueryController.dispose();
    _qualificationQueryController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    if (!_pageSessionCurrent) {
      _invalidatePageSession();
      return;
    }
    final galleryGeneration = ++_galleryGeneration;
    _galleryChanges.value++;
    final repository = _repository;
    if (repository == null) {
      if (!_pageSessionCurrent ||
          !mounted ||
          galleryGeneration != _galleryGeneration) {
        return;
      }
      setState(() {
        _loading = false;
        _error = 'Supabase接続が利用できません。';
      });
      return;
    }

    try {
      bool Function()? galleryLease;
      try {
        galleryLease = await repository.captureAttachmentReadScope();
      } catch (_) {
        galleryLease = null;
      }

      final values = await Future.wait([
        repository.loadAll(),
        repository.canManageMaster(),
        repository.canManageWorkerQualifications(),
        _certificateRepository?.canManageCertificates() ?? Future.value(false),
      ]);
      final data = values[0] as Map<String, dynamic>;
      if (!_pageSessionCurrent ||
          !mounted ||
          galleryGeneration != _galleryGeneration) {
        return;
      }
      setState(() {
        _galleryLease = galleryGeneration == _galleryGeneration
            ? galleryLease
            : null;
        _masters = List<Map<String, dynamic>>.from(data['masters'] as List);
        _workers = List<Map<String, dynamic>>.from(data['workers'] as List);
        _qualifications = List<Map<String, dynamic>>.from(
          data['qualifications'] as List,
        );
        _canManageMaster = values[1] as bool;
        _canManageWorkerQualifications = values[2] as bool;
        _canEditCertificates = values[3] as bool;
        _loading = false;
        _error = null;
      });
    } catch (error) {
      if (!_pageSessionCurrent ||
          !mounted ||
          galleryGeneration != _galleryGeneration) {
        return;
      }
      setState(() {
        _loading = false;
        _error = error.toString();
      });
    }
  }

  void _selectGalleryWorker(String? worker) {
    if (_selectedWorkerId == worker) {
      return;
    }
    _selectedWorkerId = worker;
    _galleryGeneration++;
    _galleryChanges.value++;
    setState(() {});
  }

  ResourceAttachmentGallery? _galleryForWorker(String workerId) {
    final repository = _certificateRepository, rows = _qualifications;
    final lease = _galleryLease, galleryGeneration = _galleryGeneration;
    final workers = _workers.where((row) => row['id'] == workerId).toList();
    final company = workers.length == 1
        ? workers.single['company_id']?.toString()
        : null;
    final actor = repository?.currentUserId, selection = _selectedWorkerId;
    if (repository == null ||
        lease == null ||
        !lease() ||
        actor == null ||
        company == null ||
        company.isEmpty) {
      return null;
    }
    bool current() =>
        mounted &&
        !_loading &&
        galleryGeneration == _galleryGeneration &&
        lease() &&
        identical(rows, _qualifications) &&
        _selectedWorkerId == selection &&
        repository.currentUserId == actor &&
        _workers.any(
          (row) => row['id'] == workerId && row['company_id'] == company,
        );
    if (rows.any(
      (row) =>
          row['worker_id'] == workerId &&
          row['company_id'] != company &&
          row['_unregistered'] != true,
    )) {
      return null;
    }
    final titles = {
      for (final row in _masters) row['id']: row['name']?.toString() ?? '資格',
    };
    final entries = <ResourceAttachment>[];
    for (final row in rows.where(
      (row) =>
          row['worker_id'] == workerId &&
          row['company_id'] == company &&
          row['_unregistered'] != true,
    )) {
      final id = row['id']?.toString();
      if (id == null || id.isEmpty) {
        continue;
      }
      final paths = [
        row['attachment_path'],
        row['attachment_back_path'],
        ...?row['attachment_extra_paths'] as List?,
      ];
      for (var i = 0; i < paths.length; i++) {
        final path = paths[i];
        if (path is! String || path.trim().isEmpty) {
          continue;
        }
        Future<T> checked<T>(Future<T> Function() operation) async {
          if (!current()) throw StateError('Attachment scope changed');
          final value = await operation();
          if (!current()) throw StateError('Attachment scope changed');
          return value;
        }

        entries.add(
          ResourceAttachment(
            label: i == 0
                ? '表面'
                : i == 1
                ? '裏面'
                : '追加写真 ${i - 1}',
            path: path,
            loadThumbnail: () =>
                checked(() => repository.downloadThumbnail(path)),
            loadBytes: () => checked(() => repository.downloadAttachment(path)),
            validateAccess: () =>
                checked(() => repository.validateAttachmentAccess(path)),
            previewKey: 'qualification:$id:$i',
            recordTitle: titles[row['qualification_master_id']] ?? '資格',
          ),
        );
      }
    }
    return ResourceAttachmentGallery(
      source: rows,
      workerId: workerId,
      companyId: company,
      isCurrent: current,
      signal: _galleryChanges,
      changes: _repository!.attachmentAuthChanges,
      entries: entries,
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!_pageSessionCurrent) return _sessionChangedPage();
    SkoLanguageController.watch(context);
    final now = DateTime.now();
    final masterById = {
      for (final row in _masters) row['id']?.toString() ?? '': row,
    };
    final workerById = {
      for (final row in _workers) row['id']?.toString() ?? '': row,
    };
    final workerNeedle = _workerQuery.trim().toLowerCase();
    final qualificationNeedle = _qualificationQuery.trim().toLowerCase();
    final filteredWorkers = _workers
        .where((row) {
          if (workerNeedle.isEmpty) return true;
          return [
            row['name'],
            row['affiliation'],
          ].whereType<Object>().join(' ').toLowerCase().contains(workerNeedle);
        })
        .toList(growable: false);

    final listed = _qualifications;
    final filtered = listed
        .where((row) {
          final master =
              masterById[row['qualification_master_id']?.toString() ?? ''];
          final expiry = _parseDate(row['expires_at']);
          final isExpired = expiry != null && expiry.isBefore(_dateOnly(now));
          final isExpiringSoon =
              expiry != null &&
              !isExpired &&
              !expiry.isAfter(_dateOnly(now).add(const Duration(days: 90)));
          final matchesExpiry =
              !_showExpiringOnly || isExpired || isExpiringSoon;
          final matchesWorker =
              _selectedWorkerId == null ||
              row['worker_id']?.toString() == _selectedWorkerId;
          final qualificationHaystack = [
            master?['name'],
            master?['category'],
            master?['issuer'],
            row['certificate_number'],
            row['issuer'],
            row['notes'],
          ].whereType<Object>().join(' ').toLowerCase();
          final matchesQualification =
              qualificationNeedle.isEmpty ||
              qualificationHaystack.contains(qualificationNeedle);
          return matchesExpiry && matchesWorker && matchesQualification;
        })
        .toList(growable: false);

    return Scaffold(
      resizeToAvoidBottomInset: !_registrationDialogOpen,
      appBar: AppBar(
        toolbarHeight: kToolbarHeight,
        title: CompanyLogoText113(SkoLanguageController.tr("従業員資格")),
        actions: [
          IconButton(
            tooltip: SkoLanguageController.tr("親会社に送る"),
            onPressed: _loading || _workers.isEmpty
                ? null
                : () => _openExport(PersonnelExportOperation.send),
            icon: const Icon(Icons.send_outlined),
          ),
          IconButton(
            tooltip: SkoLanguageController.tr("印刷"),
            onPressed: _loading || _workers.isEmpty
                ? null
                : () => _openExport(PersonnelExportOperation.print),
            icon: const Icon(Icons.print_outlined),
          ),
          IconButton(
            tooltip: SkoLanguageController.tr("資格マスター管理"),
            onPressed: _loading || !_canManageWorkerQualifications
                ? null
                : _manageMasters,
            icon: const Icon(Icons.manage_accounts_outlined),
          ),
          IconButton(
            tooltip: SkoLanguageController.tr("資格マスター追加"),
            onPressed: _loading || !_canManageMaster ? null : _addMaster,
            icon: const Icon(Icons.library_add_outlined),
          ),
          IconButton(
            tooltip: SkoLanguageController.tr("再読み込み"),
            onPressed: _loading
                ? null
                : () {
                    setState(() => _loading = true);
                    _load();
                  },
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      bottomNavigationBar: ResourceRegistrationFooter(
        label: '資格を登録',
        onPressed:
            _loading ||
                !_canManageWorkerQualifications ||
                _masters.isEmpty ||
                _workers.isEmpty
            ? null
            : _addQualification,
      ),
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 6),
                    child: TextField(
                      controller: _workerQueryController,
                      decoration: InputDecoration(
                        prefixIcon: Icon(Icons.person_search_outlined),
                        hintText: SkoLanguageController.tr("従業員名で検索"),
                      ),
                      onChanged: (value) =>
                          setState(() => _workerQuery = value),
                    ),
                  ),
                  SizedBox(
                    height: 72,
                    child: ListView(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      scrollDirection: Axis.horizontal,
                      children: [
                        ChoiceChip(
                          label: CompanyLogoText113(
                            SkoLanguageController.tr("全員"),
                          ),
                          selected: _selectedWorkerId == null,
                          onSelected: (_) => _selectGalleryWorker(null),
                        ),
                        const SizedBox(width: 8),
                        for (final worker in filteredWorkers) ...[
                          ChoiceChip(
                            label: CompanyLogoText113(
                              worker['name']?.toString() ??
                                  SkoLanguageController.tr("名前未登録"),
                            ),
                            selected:
                                _selectedWorkerId == worker['id']?.toString(),
                            onSelected: (_) =>
                                _selectGalleryWorker(worker['id']?.toString()),
                          ),
                          const SizedBox(width: 8),
                        ],
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                    child: TextField(
                      controller: _qualificationQueryController,
                      decoration: InputDecoration(
                        prefixIcon: Icon(Icons.search),
                        hintText: SkoLanguageController.tr("資格種類・証明書番号で検索"),
                      ),
                      onChanged: (value) =>
                          setState(() => _qualificationQuery = value),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Row(
                      children: [
                        Expanded(
                          child: FilterChip(
                            label: CompanyLogoText113(
                              SkoLanguageController.tr("期限切れ・90日以内"),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                            selected: _showExpiringOnly,
                            onSelected: (value) =>
                                setState(() => _showExpiringOnly = value),
                          ),
                        ),
                        const SizedBox(width: 12),
                        CompanyLogoText113(
                          SkoLanguageController.trParams("{value0}件", {
                            "value0": filtered.length,
                          }),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
              ),
            ),
            if (_loading || _error != null || filtered.isEmpty)
              SliverFillRemaining(
                hasScrollBody: false,
                child: _loading
                    ? const Center(child: CircularProgressIndicator())
                    : _error != null
                    ? _ErrorState(message: _error!, onRetry: _load)
                    : _EmptyState(
                        hasMaster: _masters.isNotEmpty,
                        hasWorker: _workers.isNotEmpty,
                        onAddMaster: _canManageMaster ? _addMaster : null,
                        onAddQualification: _canManageWorkerQualifications
                            ? _addQualification
                            : null,
                      ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                sliver: SliverList.separated(
                  itemCount: filtered.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    final row = filtered[index];
                    final master =
                        masterById[row['qualification_master_id']?.toString() ??
                            ''];
                    final worker =
                        workerById[row['worker_id']?.toString() ?? ''];
                    final expiry = _parseDate(row['expires_at']);
                    final status = _expiryLabel(expiry, now);
                    final unregistered = row['_unregistered'] == true;
                    final actor = _certificateRepository?.currentUserId;
                    final attachments = [
                      for (final (index, field, label) in [
                        (0, 'attachment_path', '表面'),
                        (1, 'attachment_back_path', '裏面'),
                      ])
                        _qualificationAttachment(
                          label: label,
                          previewKey: 'qualification:${row['id']}:$index',
                          title: master?['name']?.toString() ?? '資格',
                          path: row[field]?.toString(),
                          known: unregistered || row.containsKey(field),
                          repository: _certificateRepository,
                          actor: actor,
                        ),
                    ];
                    return ResourceRegistrationCard(
                      key: ValueKey(
                        'managed-qualification:$actor:${row['worker_id']}:${row['id'] ?? row['qualification_master_id']}',
                      ),
                      title: master?['name']?.toString() ?? '資格',
                      icon: Icons.badge_outlined,
                      registered: !unregistered,
                      registeredActionLabel: '詳細を確認',
                      dateLabel:
                          '${(row['issued_at']?.toString() ?? '').isEmpty ? '取得日 未設定' : '取得日 ${row['issued_at']}'}　区分 ${(master?['category']?.toString().trim().isNotEmpty ?? false) ? master!['category'] : '未設定'}',
                      detailLabel: worker?['name']?.toString() ?? '',
                      attachments: attachments,
                      gallery: _galleryForWorker(row['worker_id'].toString()),
                      requireGalleryScope: true,
                      onAction: unregistered
                          ? _canManageWorkerQualifications
                                ? () => _addQualification(
                                    initialMasterId:
                                        row['qualification_master_id']
                                            ?.toString(),
                                  )
                                : null
                          : () => _showDetails(row, master, worker, status),
                      onOpenDetail: unregistered
                          ? null
                          : () => _showDetails(row, master, worker, status),
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }

  List<PersonnelExportWorker> get _exportWorkers => _workers
      .map(
        (row) => PersonnelExportWorker(
          id: row['id']?.toString() ?? '',
          name: row['name']?.toString() ?? '名称未設定',
          originCompanyName: row['affiliation']?.toString(),
        ),
      )
      .where((worker) => worker.id.isNotEmpty)
      .toList(growable: false);

  Future<void> _openExport(PersonnelExportOperation operation) async {
    if (operation == PersonnelExportOperation.send) {
      final workerIds = _workers
          .map((row) => row['id']?.toString() ?? '')
          .where((id) => id.isNotEmpty)
          .toSet();
      await Navigator.of(context).push<bool>(
        MaterialPageRoute(
          builder: (_) => QualificationSendPage(workerIds: workerIds),
        ),
      );
      return;
    }

    await Navigator.of(context).push<PersonnelExportResult>(
      MaterialPageRoute(
        builder: (_) => PersonnelExportPage(
          title: '資格データ',
          workers: _exportWorkers,
          operation: operation,
          fixedKind: TransferPayloadKind.qualificationsOnly,
        ),
      ),
    );
  }

  Future<void> _addMaster() async {
    final repository = _repository;
    if (repository == null) return;
    final nameController = TextEditingController();
    String? selectedCategory;
    final issuerController = TextEditingController();
    final notesController = TextEditingController();
    var expiryRequired = false;

    setState(() => _registrationDialogOpen = true);
    Future<dynamic>? dialogCompleted;
    final draft = await showTaskPage<Map<String, dynamic>>(
      context: context,
      builder: (dialogContext) {
        dialogCompleted ??= ModalRoute.of(dialogContext)?.completed;
        return StatefulBuilder(
          builder: (context, setDialogState) => TaskPage(
            insetPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 24,
            ),
            constraints: const BoxConstraints(maxWidth: 560),
            title: CompanyLogoText113(SkoLanguageController.tr("資格マスター追加")),
            content: SizedBox(
              width: double.maxFinite,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: nameController,
                      autofocus: true,
                      decoration: InputDecoration(
                        labelText: SkoLanguageController.tr("資格・免許・講習名 *"),
                      ),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      initialValue: selectedCategory,
                      decoration: InputDecoration(
                        labelText: SkoLanguageController.tr("区分"),
                      ),
                      items: [
                        DropdownMenuItem(
                          value: '国家資格',
                          child: CompanyLogoText113(SkoLanguageController.tr("国家資格")),
                        ),
                        DropdownMenuItem(
                          value: '技能講習',
                          child: CompanyLogoText113(SkoLanguageController.tr("技能講習")),
                        ),
                        DropdownMenuItem(
                          value: '実技講習',
                          child: CompanyLogoText113(SkoLanguageController.tr("実技講習")),
                        ),
                        DropdownMenuItem(
                          value: '安全教育',
                          child: CompanyLogoText113(SkoLanguageController.tr("安全教育")),
                        ),
                        DropdownMenuItem(
                          value: '特別教育',
                          child: CompanyLogoText113(SkoLanguageController.tr("特別教育")),
                        ),
                      ],
                      onChanged: (value) =>
                          setDialogState(() => selectedCategory = value),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: issuerController,
                      decoration: InputDecoration(
                        labelText: SkoLanguageController.tr("発行元・実施機関"),
                      ),
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: CompanyLogoText113(SkoLanguageController.tr("有効期限あり")),
                      value: expiryRequired,
                      onChanged: (value) =>
                          setDialogState(() => expiryRequired = value),
                    ),
                    TextField(
                      controller: notesController,
                      decoration: InputDecoration(
                        labelText: SkoLanguageController.tr("備考"),
                      ),
                      maxLines: 2,
                    ),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: CompanyLogoText113(SkoLanguageController.tr("キャンセル")),
              ),
              FilledButton(
                onPressed: () {
                  if (nameController.text.trim().isEmpty) return;
                  Navigator.pop(dialogContext, {
                    'name': nameController.text.trim(),
                    'category': selectedCategory ?? '',
                    'issuer': issuerController.text.trim(),
                    'expiryRequired': expiryRequired,
                    'notes': notesController.text.trim(),
                  });
                },
                child: CompanyLogoText113(SkoLanguageController.tr("追加")),
              ),
            ],
          ),
        );
      },
    );

    void disposeDraft() {
      nameController.dispose();
      issuerController.dispose();
      notesController.dispose();
      if (mounted) {
        setState(() => _registrationDialogOpen = false);
      }
    }

    final completed = dialogCompleted;
    if (completed == null) {
      disposeDraft();
    } else {
      unawaited(completed.then((_) => disposeDraft()));
    }
    if (draft == null) return;

    try {
      final inserted = await repository.insertMaster(
        name: draft['name'] as String,
        category: draft['category'] as String,
        issuer: draft['issuer'] as String,
        expiryRequired: draft['expiryRequired'] as bool,
        notes: draft['notes'] as String,
      );
      if (!mounted) return;
      setState(() => _masters.add(inserted));
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: CompanyLogoText113(SkoLanguageController.tr("資格マスターを追加しました"))),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: CompanyLogoText113(
            SkoLanguageController.trParams("追加できませんでした: {value0}", {
              "value0": error,
            }),
          ),
        ),
      );
    }
  }

  Future<void> _addQualification({String? initialMasterId}) async {
    final repository = _repository;
    if (repository == null) return;
    if (_masters.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: CompanyLogoText113(SkoLanguageController.tr("先に資格マスターを追加してください"))),
      );
      return;
    }
    if (_workers.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: CompanyLogoText113(SkoLanguageController.tr("先に社員・作業員を登録してください"))),
      );
      return;
    }

    var workerId = _selectedWorkerId ?? _workers.first['id']?.toString();
    var masterId = _masters.any((m) => m['id']?.toString() == initialMasterId)
        ? initialMasterId
        : _masters.first['id']?.toString();
    final certificateController = TextEditingController();
    final issuerController = TextEditingController();
    final notesController = TextEditingController();
    DateTime? issuedAt;
    DateTime? expiresAt;

    setState(() => _registrationDialogOpen = true);
    Future<dynamic>? dialogCompleted;
    final draft = await showTaskPage<Map<String, dynamic>>(
      context: context,
      builder: (dialogContext) {
        dialogCompleted ??= ModalRoute.of(dialogContext)?.completed;
        return StatefulBuilder(
          builder: (context, setDialogState) => TaskPage(
            insetPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 24,
            ),
            constraints: const BoxConstraints(maxWidth: 560),
            title: CompanyLogoText113(SkoLanguageController.tr("資格登録")),
            content: SizedBox(
              width: double.maxFinite,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    DropdownButtonFormField<String>(
                      isExpanded: true,
                      initialValue: workerId,
                      decoration: InputDecoration(
                        labelText: SkoLanguageController.tr("保有者"),
                      ),
                      items: _workers
                          .map(
                            (row) => DropdownMenuItem<String>(
                              value: row['id']?.toString(),
                              child: CompanyLogoText113(row['name']?.toString() ?? ''),
                            ),
                          )
                          .toList(),
                      onChanged: (value) =>
                          setDialogState(() => workerId = value),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      isExpanded: true,
                      initialValue: masterId,
                      decoration: InputDecoration(
                        labelText: SkoLanguageController.tr("資格・免許・講習"),
                      ),
                      items: _masters
                          .map(
                            (row) => DropdownMenuItem<String>(
                              value: row['id']?.toString(),
                              child: CompanyLogoText113(row['name']?.toString() ?? ''),
                            ),
                          )
                          .toList(),
                      onChanged: (value) =>
                          setDialogState(() => masterId = value),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: certificateController,
                      decoration: InputDecoration(
                        labelText: SkoLanguageController.tr("証明書番号"),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: issuerController,
                      decoration: InputDecoration(
                        labelText: SkoLanguageController.tr("発行元"),
                      ),
                    ),
                    const SizedBox(height: 12),
                    _DateRow(
                      label: '取得日',
                      value: issuedAt,
                      onTap: () async {
                        final picked = await _pickDate(dialogContext, issuedAt);
                        if (picked != null) {
                          setDialogState(() => issuedAt = picked);
                        }
                      },
                    ),
                    _DateRow(
                      label: '有効期限',
                      value: expiresAt,
                      onTap: () async {
                        final picked = await _pickDate(
                          dialogContext,
                          expiresAt,
                        );
                        if (picked != null) {
                          setDialogState(() => expiresAt = picked);
                        }
                      },
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: notesController,
                      decoration: InputDecoration(
                        labelText: SkoLanguageController.tr("備考"),
                      ),
                      maxLines: 2,
                    ),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: CompanyLogoText113(SkoLanguageController.tr("キャンセル")),
              ),
              FilledButton(
                onPressed: workerId == null || masterId == null
                    ? null
                    : () => Navigator.pop(dialogContext, {
                        'workerId': workerId,
                        'masterId': masterId,
                        'certificateNumber': certificateController.text.trim(),
                        'issuer': issuerController.text.trim(),
                        'issuedAt': issuedAt,
                        'expiresAt': expiresAt,
                        'notes': notesController.text.trim(),
                      }),
                child: CompanyLogoText113(SkoLanguageController.tr("登録")),
              ),
            ],
          ),
        );
      },
    );

    void disposeDraft() {
      certificateController.dispose();
      issuerController.dispose();
      notesController.dispose();
      if (mounted) {
        setState(() => _registrationDialogOpen = false);
      }
    }

    // Dialog results precede the reverse animation. Keep its controllers alive
    // until the actual route subtree has finished using them.
    final completed = dialogCompleted;
    if (completed == null) {
      disposeDraft();
    } else {
      unawaited(completed.then((_) => disposeDraft()));
    }
    if (draft == null) return;

    try {
      final inserted = await repository.insertWorkerQualification(
        workerId: draft['workerId'] as String,
        qualificationMasterId: draft['masterId'] as String,
        certificateNumber: draft['certificateNumber'] as String,
        issuer: draft['issuer'] as String,
        issuedAt: draft['issuedAt'] as DateTime?,
        expiresAt: draft['expiresAt'] as DateTime?,
        notes: draft['notes'] as String,
      );
      if (!mounted) return;
      setState(() => _qualifications.insert(0, inserted));
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: CompanyLogoText113(SkoLanguageController.tr("資格をクラウドに登録しました"))),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: CompanyLogoText113(
            SkoLanguageController.trParams("登録できませんでした: {value0}", {
              "value0": error,
            }),
          ),
        ),
      );
    }
  }

  Future<DateTime?> _pickDate(BuildContext context, DateTime? current) {
    final now = DateTime.now();
    return showDatePicker(
      context: context,
      initialDate: current ?? now,
      firstDate: DateTime(1950),
      lastDate: DateTime(now.year + 30),
    );
  }

  Future<void> _changeMasterCategory(Map<String, dynamic> master) async {
    final repository = _repository;
    final masterId = master['id']?.toString() ?? '';
    if (repository == null ||
        masterId.isEmpty ||
        !_canManageWorkerQualifications) {
      return;
    }
    final choice = await showDialog<String>(
      context: context,
      builder: (context) => SimpleDialog(
        title: CompanyLogoText113(SkoLanguageController.tr("資格区分を変更")),
        children: [
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 24),
            child: CompanyLogoText113(SkoLanguageController.tr("同じ資格を持つ全員の区分に反映されます。")),
          ),
          for (final category in const ['国家資格', '技能講習', '実技講習', '安全教育', '特別教育'])
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, category),
              child: CompanyLogoText113(category),
            ),
        ],
      ),
    );
    if (choice == null) return;
    try {
      await repository.updateMasterCategory(masterId, choice);
      if (!mounted) return;
      await _load();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: CompanyLogoText113(SkoLanguageController.tr("資格区分を更新しました"))),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: CompanyLogoText113(SkoLanguageController.tr("資格区分を更新できませんでした"))),
      );
    }
  }

  Future<void> _manageMasters() async {
    if (!_canManageWorkerQualifications) return;
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => SimpleDialog(
        title: CompanyLogoText113(SkoLanguageController.tr("資格マスター管理")),
        children: [
          for (final master in _masters)
            ListTile(
              title: CompanyLogoText113(
                master['name']?.toString() ?? SkoLanguageController.tr("資格"),
              ),
              subtitle: CompanyLogoText113(
                master['category']?.toString() ??
                    SkoLanguageController.tr("区分未設定"),
              ),
              trailing: Wrap(
                children: [
                  IconButton(
                    tooltip: SkoLanguageController.tr("区分を変更"),
                    icon: const Icon(Icons.edit_outlined),
                    onPressed: () {
                      Navigator.pop(dialogContext);
                      _changeMasterCategory(master);
                    },
                  ),
                  IconButton(
                    tooltip: SkoLanguageController.tr("削除は準備中"),
                    icon: Icon(Icons.delete_outline),
                    onPressed: null,
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  void _showDetails(
    Map<String, dynamic> row,
    Map<String, dynamic>? master,
    Map<String, dynamic>? worker,
    String status,
  ) {
    showTaskSheetPage<void>(
      pageTitle: SkoLanguageController.isEnglish
          ? "Qualification details"
          : "資格の詳細",
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CompanyLogoText113(
                  master?['name']?.toString() ?? SkoLanguageController.tr("資格"),
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 12),
                CompanyLogoText113(
                  SkoLanguageController.trParams("保有者: {value0}", {
                    "value0": worker?['name'] ?? SkoLanguageController.tr("不明"),
                  }),
                ),
                if ((master?['category']?.toString() ?? '').isNotEmpty)
                  CompanyLogoText113(
                    SkoLanguageController.trParams("分類: {value0}", {
                      "value0": master?['category'],
                    }),
                  ),
                if (_canManageWorkerQualifications && master != null)
                  TextButton(
                    onPressed: () {
                      Navigator.pop(sheetContext);
                      _changeMasterCategory(master);
                    },
                    child: CompanyLogoText113(SkoLanguageController.tr("資格区分を変更")),
                  ),
                if (_canManageWorkerQualifications && master != null)
                  CompanyLogoText113(SkoLanguageController.tr("資格マスターの削除は準備中です。")),
                if ((row['issuer']?.toString() ?? '').isNotEmpty)
                  CompanyLogoText113(
                    SkoLanguageController.trParams("発行元: {value0}", {
                      "value0": row['issuer'],
                    }),
                  ),
                if ((row['certificate_number']?.toString() ?? '').isNotEmpty)
                  CompanyLogoText113(
                    SkoLanguageController.trParams("証明書番号: {value0}", {
                      "value0": row['certificate_number'],
                    }),
                  ),
                if (row['issued_at'] != null)
                  CompanyLogoText113(
                    SkoLanguageController.trParams("取得日: {value0}", {
                      "value0": row['issued_at'],
                    }),
                  ),
                if (row['expires_at'] != null)
                  CompanyLogoText113(
                    SkoLanguageController.trParams("有効期限: {value0}", {
                      "value0": row['expires_at'],
                    }),
                  ),
                CompanyLogoText113(
                  SkoLanguageController.trParams("状態: {value0}", {
                    "value0": status,
                  }),
                ),
                if ((row['notes']?.toString() ?? '').isNotEmpty)
                  CompanyLogoText113(
                    SkoLanguageController.trParams("備考: {value0}", {
                      "value0": row['notes'],
                    }),
                  ),
                if ((row['attachment_path']?.toString() ?? '').isNotEmpty)
                  CompanyLogoText113(SkoLanguageController.tr("証明書画像: 登録済み")),
                for (final label in DataDateLabels.labels(
                  createdAt: row['created_at'],
                  updatedAt: row['updated_at'],
                ))
                  CompanyLogoText113(SkoLanguageController.tr(label)),
                const SizedBox(height: 16),
                if (_canManageWorkerQualifications && _canEditCertificates)
                  OutlinedButton.icon(
                    onPressed: () async {
                      Navigator.pop(sheetContext);
                      await Navigator.push<void>(
                        context,
                        MaterialPageRoute(
                          builder: (_) => QualificationCertificatePage(
                            initialQualificationId: row['id']?.toString(),
                            repository: _certificateRepository,
                          ),
                        ),
                      );
                      if (mounted) await _load();
                    },
                    icon: const Icon(Icons.edit_outlined),
                    label: CompanyLogoText113(SkoLanguageController.tr('資格証を確認')),
                  ),
                if (QualificationCloudRepository.ownPhotoAttachments(
                  row,
                ).isNotEmpty)
                  TextButton(
                    onPressed: () {
                      final gallery = _galleryForWorker(
                        row['worker_id'].toString(),
                      );
                      showResourceAttachments(
                        context,
                        title: master?['name']?.toString() ?? '資格',
                        gallery: gallery,
                        requireGalleryScope: true,
                        attachments:
                            gallery?.entries
                                .where(
                                  (entry) => entry.previewKey!.startsWith(
                                    'qualification:${row['id']}:',
                                  ),
                                )
                                .toList() ??
                            const [],
                      );
                    },
                    child: CompanyLogoText113(SkoLanguageController.tr("すべての添付を確認")),
                  ),
                if (_canManageWorkerQualifications)
                  OutlinedButton.icon(
                    onPressed: () async {
                      Navigator.pop(sheetContext);
                      await _delete(row['id']?.toString() ?? '');
                    },
                    icon: const Icon(Icons.info_outline),
                    label: CompanyLogoText113(SkoLanguageController.tr('登録後の変更について')),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _delete(String id) async {
    // No manager change-approval contract is available. Keep even a captured
    // legacy delete callback from reaching the direct repository delete path.
    if (!mounted || id.isEmpty) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: CompanyLogoText113(
          SkoLanguageController.tr(registeredQualificationChangeNotice),
        ),
      ),
    );
  }

  DateTime? _parseDate(Object? value) {
    if (value == null) return null;
    return DateTime.tryParse(value.toString());
  }

  DateTime _dateOnly(DateTime value) =>
      DateTime(value.year, value.month, value.day);

  String _expiryLabel(DateTime? expiry, DateTime now) {
    if (expiry == null) return SkoLanguageController.tr("期限なし");
    final today = _dateOnly(now);
    final end = _dateOnly(expiry);
    if (end.isBefore(today)) return SkoLanguageController.tr("期限切れ");
    if (!end.isAfter(today.add(const Duration(days: 90)))) {
      return SkoLanguageController.tr("90日以内に期限");
    }
    return SkoLanguageController.trParams("期限 {value0}", {
      "value0": _formatDate(end),
    });
  }

  String _formatDate(DateTime value) {
    final month = value.month.toString().padLeft(2, '0');
    final day = value.day.toString().padLeft(2, '0');
    return '${value.year}/$month/$day';
  }
}

class _DateRow extends StatelessWidget {
  const _DateRow({
    required this.label,
    required this.value,
    required this.onTap,
  });

  final String label;
  final DateTime? value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    SkoLanguageController.watch(context);
    final text = value == null
        ? SkoLanguageController.tr('未設定')
        : '${value!.year}/${value!.month.toString().padLeft(2, '0')}/${value!.day.toString().padLeft(2, '0')}';
    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: CompanyLogoText113(SkoLanguageController.tr(label)),
      subtitle: CompanyLogoText113(text),
      trailing: const Icon(Icons.calendar_month_outlined),
      onTap: onTap,
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({
    required this.hasMaster,
    required this.hasWorker,
    required this.onAddMaster,
    required this.onAddQualification,
  });

  final bool hasMaster;
  final bool hasWorker;
  final VoidCallback? onAddMaster;
  final VoidCallback? onAddQualification;

  @override
  Widget build(BuildContext context) {
    SkoLanguageController.watch(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.badge_outlined, size: 48),
            const SizedBox(height: 12),
            CompanyLogoText113(SkoLanguageController.tr("資格登録はまだありません")),
            const SizedBox(height: 8),
            CompanyLogoText113(
              !hasMaster
                  ? SkoLanguageController.tr("最初に資格マスターを追加してください。")
                  : !hasWorker
                  ? SkoLanguageController.tr("社員・作業員を登録すると資格を紐づけられます。")
                  : SkoLanguageController.tr("資格登録ボタンから保有資格を追加できます。"),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            if (!hasMaster && onAddMaster != null)
              FilledButton.icon(
                onPressed: onAddMaster,
                icon: const Icon(Icons.library_add_outlined),
                label: CompanyLogoText113(SkoLanguageController.tr("資格マスター追加")),
              )
            else if (hasWorker && onAddQualification != null)
              FilledButton.icon(
                onPressed: onAddQualification,
                icon: const Icon(Icons.add_card),
                label: CompanyLogoText113(SkoLanguageController.tr("資格登録")),
              ),
          ],
        ),
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    SkoLanguageController.watch(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.cloud_off_outlined, size: 42),
            const SizedBox(height: 12),
            CompanyLogoText113(SkoLanguageController.tr("クラウドデータを読み込めませんでした")),
            const SizedBox(height: 8),
            CompanyLogoText113(
              SkoLanguageController.tr(message),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: CompanyLogoText113(SkoLanguageController.tr("再試行")),
            ),
          ],
        ),
      ),
    );
  }
}

ResourceAttachment _qualificationAttachment({
  required String label,
  required String previewKey,
  required String title,
  required String? path,
  required bool known,
  required QualificationCertificateRepository? repository,
  required String? actor,
}) {
  Future<T> checked<T>(Future<T> Function() operation) async {
    if (actor == null || actor != repository?.currentUserId) {
      throw StateError('Session changed');
    }
    final value = await operation();
    if (actor != repository?.currentUserId) throw StateError('Session changed');
    return value;
  }

  final registered = path?.trim().isNotEmpty == true && repository != null;
  return ResourceAttachment(
    label: label,
    path: path,
    previewKey: previewKey,
    recordTitle: title,
    known: known,
    loadThumbnail: registered
        ? () => checked<Uint8List>(() => repository.downloadThumbnail(path!))
        : null,
    loadBytes: registered
        ? () => checked<Uint8List>(() => repository.downloadAttachment(path!))
        : null,
    validateAccess: registered
        ? () => checked<void>(() => repository.validateAttachmentAccess(path!))
        : null,
  );
}
