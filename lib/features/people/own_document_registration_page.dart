import '../../widgets/collapsible_controls133.dart';
import '../../data/supabase_backend.dart';
import '../document_warehouse/document_warehouse_page87.dart';
import '../document_warehouse/document_warehouse_transport87.dart';
import '../../widgets/task_page.dart';
import '../../international/language_controller.dart';
import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:image_picker/image_picker.dart';

import 'worker_document_repository.dart';
import 'own_form105.dart';
import 'own_form_page105.dart';
import 'tablet_handoff107_page.dart';
import 'tablet_receipt107_page.dart';
import 'own_bank_account_page.dart';
import 'own_bank_account_repository.dart';
import 'worker_document_exemption.dart';
import 'worker_document_display_status.dart';
import 'worker_document_change_flow.dart';
import 'worker_document_admin_correction_entry.dart';
import 'worker_document_admin_correction_repository.dart';
import 'worker_document_change_repository.dart';
import '../shared/resource_registration_card.dart';
import '../common/data_date_labels.dart';
import '../notifications/required_document_labels.dart';

import 'worker_document_scope.dart';
import 'worker_document_photos.dart';
import 'worker_document_photo_editor.dart';

abstract interface class OwnDocumentRegistrationGateway {
  Future<Map<String, List<Map<String, dynamic>>>> loadAll();

  Future<void> saveOwnDocument({
    required String requirementId,
    DateTime? expiresAt,
    required String notes,
    Uint8List? attachmentBytes,
    String? originalFilename,
    bool requireEmptyAttachment = false,
  });
}

abstract interface class OwnDriverLicensePossessionGateway
    implements OwnDocumentRegistrationGateway {
  Future<void> setOwnDriverLicensePossession({
    required String companyId,
    required String workerId,
    required String requirementId,
    required bool hasLicense,
    required int expectedVersion,
  });
}

abstract interface class OwnDocumentPhotoGateway
    implements OwnDocumentRegistrationGateway {
  bool get photoEditingAvailable;
  Future<String> signedUrl(String path);
  Future<void> savePhotos({
    required String requirementId,
    DateTime? expiresAt,
    required String notes,
    required List<WorkerDocumentPhoto> photos,
    required List<String> expectedPaths,
  });
  Future<void> editPhotos(
    Map<String, dynamic> row,
    List<WorkerDocumentPhoto> photos,
  );
}

abstract interface class OwnDocumentGalleryGateway
    implements OwnDocumentPhotoGateway {
  Future<bool Function()> captureAttachmentReadScope();
  Stream<Object?> get attachmentAuthChanges;
}

abstract interface class OwnDocumentChangeGateway
    implements OwnDocumentRegistrationGateway {
  String? get actorId;
  bool get isCurrentActor;
  Future<String> changeCompanyId();
  WorkerDocumentChangeRepository createChangeRepository();
  Future<String> signedUrl(String path);
}

abstract interface class OwnDocumentAdminCorrectionGateway {
  Future<List<String>> pendingAdminCorrectionTargets(String companyId);
  Future<WorkerDocumentAdminCorrectionRepository>
  createAdminCorrectionRepository({
    required String companyId,
    required String targetId,
    required bool Function() isCurrentTarget,
  });
}

class _OwnDocumentRepositoryGateway
    implements
        OwnDocumentRegistrationGateway,
        OwnDocumentPhotoGateway,
        OwnDocumentChangeGateway,
        OwnDocumentGalleryGateway,
        OwnDocumentAdminCorrectionGateway,
        OwnDriverLicensePossessionGateway,
        OwnFormGateway105 {
  _OwnDocumentRepositoryGateway(this.repository) : actorId = repository.actorId;
  final WorkerDocumentRepository repository;
  @override
  final String? actorId;

  @override
  Future<Map<String, dynamic>> formRequest105(
    String action, [
    Map<String, dynamic> value = const {},
  ]) => repository.warehouseRequest104(action, value);
  @override
  Future<Uint8List> formSource105(String assetId, String companyId) =>
      repository.ownFormSource105(assetId, companyId);
  @override
  Future<bool Function()> captureFormScope105() =>
      repository.captureAttachmentReadScope();
  @override
  Stream<Object?> get formAuthChanges105 => repository.attachmentAuthChanges;
  @override
  String formOperation105() => repository.warehouseOperation104();

  @override
  bool get isCurrentActor => actorId != null && actorId == repository.actorId;
  @override
  Future<String> changeCompanyId() async =>
      (await repository.membership()).companyId;
  @override
  WorkerDocumentChangeRepository createChangeRepository() =>
      repository.createChangeRepository();
  @override
  Future<List<String>> pendingAdminCorrectionTargets(String companyId) =>
      repository.pendingAdminCorrectionTargets(companyId);
  @override
  Future<WorkerDocumentAdminCorrectionRepository>
  createAdminCorrectionRepository({
    required String companyId,
    required String targetId,
    required bool Function() isCurrentTarget,
  }) => repository.createAdminCorrectionRepository(
    companyId: companyId,
    targetId: targetId,
    isCurrentTarget: isCurrentTarget,
  );

  @override
  Future<bool Function()> captureAttachmentReadScope() =>
      repository.captureAttachmentReadScope();
  @override
  Stream<Object?> get attachmentAuthChanges => repository.attachmentAuthChanges;

  @override
  bool get photoEditingAvailable => repository.photoEditingAvailable;

  Future<Uint8List> downloadThumbnail(String path) =>
      repository.downloadThumbnail(path);
  Future<Uint8List> downloadAttachment(String path) =>
      repository.downloadAttachment(path);

  Future<void> validateAttachmentAccess(String path) =>
      repository.validateAttachmentAccess(path);

  @override
  Future<String> signedUrl(String path) async {
    if (actorId == null || actorId != repository.actorId)
      throw StateError('Session changed');
    final url = await repository.createSignedAttachmentUrl(path);
    if (actorId != repository.actorId) throw StateError('Session changed');
    return url;
  }

  @override
  Future<void> savePhotos({
    required String requirementId,
    DateTime? expiresAt,
    required String notes,
    required List<WorkerDocumentPhoto> photos,
    required List<String> expectedPaths,
  }) => repository.saveOwnDocumentPhotos(
    requirementId: requirementId,
    expiresAt: expiresAt,
    notes: notes,
    photos: photos,
    expectedPaths: expectedPaths,
  );

  @override
  Future<void> editPhotos(
    Map<String, dynamic> row,
    List<WorkerDocumentPhoto> photos,
  ) async {
    await repository.saveAttachmentPhotos(row: row, photos: photos, own: true);
  }

  @override
  Future<Map<String, List<Map<String, dynamic>>>> loadAll() async {
    if (actorId == null || actorId != repository.actorId)
      throw StateError('Session changed');
    final data = await repository.loadOwnDocuments();
    if (actorId != repository.actorId) throw StateError('Session changed');
    return data;
  }

  @override
  Future<void> setOwnDriverLicensePossession({
    required String companyId,
    required String workerId,
    required String requirementId,
    required bool hasLicense,
    required int expectedVersion,
  }) async {
    if (!isCurrentActor) throw StateError('Session changed');
    await repository.setOwnDriverLicensePossession(
      companyId: companyId,
      workerId: workerId,
      requirementId: requirementId,
      hasLicense: hasLicense,
      expectedVersion: expectedVersion,
    );
    if (!isCurrentActor) throw StateError('Session changed');
  }

  @override
  Future<void> saveOwnDocument({
    required String requirementId,
    DateTime? expiresAt,
    required String notes,
    Uint8List? attachmentBytes,
    String? originalFilename,
    bool requireEmptyAttachment = false,
  }) => repository.saveOwnDocument(
    requirementId: requirementId,
    expiresAt: expiresAt,
    notes: notes,
    attachmentBytes: attachmentBytes,
    originalFilename: originalFilename,
    requireEmptyAttachment: requireEmptyAttachment,
  );
}

class OwnDocumentRegistrationPage extends StatefulWidget {
  const OwnDocumentRegistrationPage({
    super.key,
    this.gateway,
    this.companyId,
    this.pickPhoto,
    this.bankGateway,
    this.sharedDocumentBuilder,
    this.warehouseCapabilitiesLoader,
    this.warehouseManagementBuilder,
    this.onOpenProfile,
  });

  final Widget Function(String companyId, String workerId)?
  sharedDocumentBuilder;
  @visibleForTesting
  final Future<Set<String>> Function(String companyId, String workerId)?
  warehouseCapabilitiesLoader;
  @visibleForTesting
  final Widget Function(String companyId, String workerId)?
  warehouseManagementBuilder;
  final String? companyId;
  final Future<void> Function()? onOpenProfile;
  final OwnDocumentRegistrationGateway? gateway;
  final OwnBankAccountGateway? bankGateway;
  final Future<XFile?> Function(ImageSource source)? pickPhoto;

  @override
  State<OwnDocumentRegistrationPage> createState() =>
      _OwnDocumentRegistrationPageState();
}

class _OwnDocumentRegistrationPageState
    extends State<OwnDocumentRegistrationPage> {
  OwnDocumentRegistrationGateway? _repository;
  final _picker = ImagePicker();
  OwnBankAccountGateway? _bankGateway;
  OwnBankAccountState? _bankState;
  String? _bankWorkerId, _bankCompanyId;

  List<Map<String, dynamic>> _requirements = const [];
  List<Map<String, dynamic>> _statuses = const [];
  List<Map<String, dynamic>> _exemptions = const [];
  Map<String, dynamic>? _worker;
  bool Function()? _galleryLease;
  int _galleryGeneration = 0;
  final _galleryChanges = ValueNotifier(0);
  bool _warehouseManage87 = false;
  bool _loading = true;
  bool _saving = false;
  String? _error;
  String _query = '';
  List<Map<String, dynamic>> _formTasks105 = const [];
  String? _formsError105;
  bool _companySelection105 = false;
  Set<String> _formBoundIds105 = const {};
  Set<String> get _formIds105 => _formBoundIds105;

  @override
  void initState() {
    super.initState();
    final repository = widget.gateway == null
        ? WorkerDocumentRepository.maybeCreate()
        : null;
    _repository =
        widget.gateway ??
        (repository == null ? null : _OwnDocumentRepositoryGateway(repository));
    _load();
    if (widget.companyId != null)
      unawaited(_checkWarehouseManagement87(_galleryGeneration));
  }

  @override
  void didUpdateWidget(covariant OwnDocumentRegistrationPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.companyId != widget.companyId) {
      _warehouseManage87 = false;
      _worker = null;
      _requirements = const [];
      _formTasks105 = const [];
      _formBoundIds105 = const {};
      _statuses = const [];
      _exemptions = const [];
      _load();
      if (widget.companyId != null)
        unawaited(_checkWarehouseManagement87(_galleryGeneration));
    }
  }

  Future<void> _load() async {
    final generation = ++_galleryGeneration;
    _galleryChanges.value++;
    final repository = _repository;
    if (repository == null) {
      setState(() {
        _loading = false;
        _error = 'クラウド接続を確認できません。';
      });
      return;
    }
    setState(() {
      _loading = true;
      _warehouseManage87 = false;
      _error = null;
    });
    try {
      bool Function()? galleryLease;
      if (repository is OwnDocumentGalleryGateway) {
        try {
          galleryLease = await repository.captureAttachmentReadScope();
        } catch (_) {
          galleryLease = null;
        }
      }
      final data = await repository.loadAll();
      if (!mounted || generation != _galleryGeneration) return;
      final workers = data['workers'] ?? const <Map<String, dynamic>>[];
      if (widget.companyId != null &&
          workers.any((w) => w['company_id'] != widget.companyId))
        throw StateError('会社の状態が変わりました。開き直してください。');
      List<Map<String, dynamic>> formTasks = const [];
      Set<String> formBoundIds = const {};
      String? formsError;
      var companySelection = false;
      if (repository is OwnFormGateway105) {
        try {
          final workspace = await (repository as OwnFormGateway105)
              .formRequest105('form_workspace');
          if (workers.length != 1 ||
              workspace['company_id'] != workers.single['company_id'] ||
              workspace['worker_id'] != workers.single['id'] ||
              workspace['tasks'] is! List ||
              workspace['company_selection_confirmed'] is! bool) {
            throw const FormatException('書類の対象を確認できません。');
          }
          formTasks = (workspace['tasks'] as List)
              .map((e) => Map<String, dynamic>.from(e as Map))
              .toList();
          if (formTasks.any(
                (e) =>
                    e['requirement_id'] is! String ||
                    e['name'] is! String ||
                    e['stage'] is! String ||
                    e['available'] is! bool,
              ) ||
              formTasks.map((e) => e['requirement_id']).toSet().length !=
                  formTasks.length) {
            throw const FormatException('書類一覧を確認できません。');
          }
          final allBound = workspace['bound_requirement_ids'];
          if (workspace.containsKey('bound_requirement_ids')) {
            if (allBound is! List ||
                allBound.any((id) => id is! String || id.trim().isEmpty) ||
                allBound.toSet().length != allBound.length) {
              throw const FormatException('倉庫書式の指定を確認できません。');
            }
            formBoundIds = allBound.cast<String>().toSet();
            final ownRequirementIds =
                (data['requirements'] ?? const <Map<String, dynamic>>[])
                    .map((r) => r['id'])
                    .toSet();
            if (!ownRequirementIds.containsAll(formBoundIds) ||
                !formBoundIds.containsAll(
                  formTasks.map((t) => t['requirement_id'] as String),
                )) {
              throw const FormatException('必要書類と倉庫書式の指定が一致しません。');
            }
          } else {
            // Baseline105 has no age-specific task omission. New backends send
            // all bound IDs so inapplicable age forms never fall back to photos.
            formBoundIds = formTasks
                .map((t) => t['requirement_id'] as String)
                .toSet();
          }
          if (workspace['tablet_contract_version'] == 1) {
            final tablet = await (repository as OwnFormGateway105)
                .formRequest105('tablet_own_workspace');
            if (tablet['company_id'] != workspace['company_id'] ||
                tablet['worker_id'] != workspace['worker_id'] ||
                tablet['tasks'] is! List)
              throw const FormatException('本サインの状況を確認できません。');
            formTasks = mergeTabletWorkspace107(
              formTasks,
              tablet['tasks'] as List,
            );
          }
          companySelection = workspace['company_selection_confirmed'] == true;
        } catch (_) {
          formsError = '会社が指定した入力・署名書類の状況を取得できません。再読み込みして確認してください。';
        }
      }
      if (!mounted || generation != _galleryGeneration) return;
      final banks = (data['requirements'] ?? const <Map<String, dynamic>>[])
          .where((r) => r['name'] == '銀行口座情報' && r['is_active'] != false)
          .toList();
      final companies = banks
          .map((r) => r['company_id']?.toString())
          .whereType<String>()
          .toSet();
      final workerId = workers.length == 1
          ? workers.single['id']?.toString()
          : null;
      final companyId = companies.length == 1 ? companies.single : null;
      OwnBankAccountState? bankState;
      if (banks.isNotEmpty && workerId != null && companyId != null) {
        try {
          if (_bankGateway == null) {
            _bankGateway =
                widget.bankGateway ??
                OwnBankAccountRepository.maybeCreate(
                  workerId: workerId,
                  companyId: companyId,
                );
            _bankWorkerId = workerId;
            _bankCompanyId = companyId;
            _bankGateway?.addListener(_bankChanged);
          }
          if (_bankWorkerId == workerId && _bankCompanyId == companyId)
            bankState = await _bankGateway?.load();
        } catch (_) {
          /* Unavailable evidence remains unknown, never registered. */
        }
      }
      if (!mounted || generation != _galleryGeneration) return;
      if (_bankGateway?.isCurrent != true) bankState = null;
      setState(() {
        _galleryLease = generation == _galleryGeneration ? galleryLease : null;
        _worker = workers.isEmpty ? null : workers.first;
        _formTasks105 = formTasks;
        _formBoundIds105 = formBoundIds;
        _formsError105 = formsError;
        _companySelection105 = companySelection;
        _bankState = bankState;
        _requirements = (data['requirements'] ?? const <Map<String, dynamic>>[])
            .where((row) => row['is_active'] != false)
            .toList(growable: false);
        _statuses = data['statuses'] ?? const <Map<String, dynamic>>[];
        _exemptions = data['exemptions'] ?? const <Map<String, dynamic>>[];
        _loading = false;
      });
      if (widget.companyId != null)
        unawaited(_checkWarehouseManagement87(generation));
    } catch (error) {
      if (!mounted || generation != _galleryGeneration) return;
      setState(() {
        _loading = false;
        _error = error.toString();
      });
      if (widget.companyId != null)
        unawaited(_checkWarehouseManagement87(generation));
    }
  }

  Future<void> _setLicensePossession(
    Map<String, dynamic> requirement,
    Map<String, dynamic>? exemption, {
    required bool hasLicense,
  }) async {
    final gateway = _repository;
    final worker = _worker;
    if (_saving ||
        gateway is! OwnDriverLicensePossessionGateway ||
        worker == null ||
        worker['affiliation'] != 'employee' ||
        worker['status'] != 'active') {
      return;
    }
    final workerId = worker['id'];
    final companyId = worker['company_id'];
    final requirementId = requirement['id'];
    if (workerId is! String ||
        companyId is! String ||
        requirementId is! String ||
        requirement['company_id'] != companyId ||
        requirement['name'] != '運転免許証' ||
        requirement['scope'] != 'internal') {
      return;
    }
    final generation = _galleryGeneration;
    setState(() => _saving = true);
    var saved = false;
    try {
      await gateway.setOwnDriverLicensePossession(
        companyId: companyId,
        workerId: workerId,
        requirementId: requirementId,
        hasLicense: hasLicense,
        expectedVersion: exemption?['version'] as int? ?? 0,
      );
      if (!mounted ||
          generation != _galleryGeneration ||
          !identical(worker, _worker)) {
        return;
      }
      saved = true;
    } catch (_) {
      if (mounted && generation == _galleryGeneration) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              SkoLanguageController.tr('免許証の保存結果を確認できません。再読み込みして確認してください。'),
            ),
          ),
        );
      }
    } finally {
      if (mounted && generation == _galleryGeneration) {
        // Re-read after success or an unknown response; never optimistically
        // exempt a requirement, and never repeat the mutation automatically.
        await _load();
        if (mounted) setState(() => _saving = false);
      }
    }
    if (saved && hasLicense && mounted && _error == null) {
      await _registerDocument(initialRequirementId: requirementId);
    }
  }

  void _bankChanged() {
    if (mounted && _bankGateway?.isCurrent != true)
      setState(() => _bankState = null);
  }

  @override
  void dispose() {
    _galleryGeneration++;
    _galleryChanges.value++;
    _galleryChanges.dispose();
    _bankGateway?.removeListener(_bankChanged);
    if (widget.bankGateway == null && _bankGateway != null)
      unawaited(_bankGateway!.close());
    super.dispose();
  }

  Future<void> _openBank() async {
    if (_saving || _bankWorkerId == null || _bankCompanyId == null) return;
    setState(() => _saving = true);
    try {
      await Navigator.of(context).push<void>(
        MaterialPageRoute(
          builder: (_) => OwnBankAccountPage(
            workerId: _bankWorkerId!,
            companyId: _bankCompanyId!,
            gateway: _bankGateway,
          ),
        ),
      );
      if (mounted) await _load();
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Map<String, dynamic>? _statusFor(String requirementId) {
    for (final row in _statuses) {
      if (row['requirement_id']?.toString() == requirementId) return row;
    }
    return null;
  }

  Future<void> _recoverAdminCorrections() async {
    final changes = _repository;
    final admin = _repository;
    if (changes is! OwnDocumentChangeGateway ||
        admin is! OwnDocumentAdminCorrectionGateway) {
      return;
    }
    final adminAccess = admin as OwnDocumentAdminCorrectionGateway;
    final actor = changes.actorId;
    try {
      final companyId = await changes.changeCompanyId();
      bool current() =>
          mounted &&
          identical(_repository, changes) &&
          changes.isCurrentActor &&
          changes.actorId == actor;
      if (!mounted || actor == null || !current()) {
        return;
      }
      await recoverPendingWorkerDocumentAdminCorrections(
        context: context,
        pendingTargets: () =>
            adminAccess.pendingAdminCorrectionTargets(companyId),
        createRepository: (target) =>
            adminAccess.createAdminCorrectionRepository(
              companyId: companyId,
              targetId: target,
              isCurrentTarget: current,
            ),
        isCurrent: current,
      );
      if (mounted) {
        await _load();
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              SkoLanguageController.tr("書類訂正の結果を確認できません。変更IDは保持しています。"),
            ),
          ),
        );
      }
    }
  }

  Future<bool> _changeRegistered(Map<String, dynamic>? row) async {
    if (!workerDocumentHasRegisteredContent(row)) return false;
    try {
      final gateway = _repository;
      if (gateway is! OwnDocumentChangeGateway) {
        if (mounted)
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(SkoLanguageController.tr("書類変更申請は準備中です。"))),
          );
        return true;
      }
      final actor = gateway.actorId;
      if (actor == null || !gateway.isCurrentActor) return true;
      final changes = gateway.createChangeRepository();
      try {
        final companyId = await gateway.changeCompanyId();
        if (!mounted || !changes.isCurrentActor || !gateway.isCurrentActor)
          return true;
        if (gateway is OwnDocumentAdminCorrectionGateway) {
          final adminGateway = gateway as OwnDocumentAdminCorrectionGateway;
          final snapshot = Map<String, dynamic>.from(row ?? const {});
          bool currentTarget() =>
              mounted &&
              identical(_repository, gateway) &&
              gateway.isCurrentActor &&
              snapshot['company_id'] == companyId &&
              _worker?['company_id'] == companyId &&
              _worker?['id'] == snapshot['worker_id'];
          final adminCorrection = await adminGateway
              .createAdminCorrectionRepository(
                companyId: companyId,
                targetId: snapshot['id'] as String,
                isCurrentTarget: currentTarget,
              );
          if (!mounted) {
            adminCorrection.dispose();
            return true;
          }
          Map<String, dynamic>? requirement;
          for (final item in _requirements) {
            if (item['id'] == snapshot['requirement_id']) {
              requirement = item;
              break;
            }
          }
          final handled = await openWorkerDocumentAdminCorrection(
            context: context,
            repository: adminCorrection,
            snapshot: snapshot,
            documentName: requirement?['name']?.toString() ?? '書類',
            isCurrentTarget: currentTarget,
          );
          if (handled) {
            if (mounted) {
              await _load();
            }
            return true;
          }
        }
        if (!mounted || !changes.isCurrentActor || !gateway.isCurrentActor) {
          return true;
        }
        await Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => WorkerDocumentChangePage(
              repository: changes,
              actor: actor,
              companyId: companyId,
              row: row!,
              signedUrl: gateway is _OwnDocumentRepositoryGateway
                  ? null
                  : gateway.signedUrl,
              thumbnail: gateway is _OwnDocumentRepositoryGateway
                  ? gateway.downloadThumbnail
                  : null,
              download: gateway is _OwnDocumentRepositoryGateway
                  ? gateway.downloadAttachment
                  : null,
              isCurrent: () => mounted && gateway.isCurrentActor,
            ),
          ),
        );
      } finally {
        await changes.dispose();
      }
      if (mounted) await _load();
      return true;
    } catch (_) {
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              SkoLanguageController.tr("変更申請を開けません。接続とログイン状態を確認してください。"),
            ),
          ),
        );
      return true;
    }
  }

  Future<void> _registerDocument({String? initialRequirementId}) async {
    final repository = _repository;
    if (repository == null ||
        _requirements.isEmpty ||
        _saving ||
        _formsError105 != null)
      return;
    if (initialRequirementId != null &&
        _formIds105.contains(initialRequirementId)) {
      await _openForm105(initialRequirementId);
      return;
    }

    final initial = _requirements.where(
      (r) => r['id']?.toString() == initialRequirementId,
    );
    if ((initialRequirementId != null &&
            initial.any((r) => r['name'] == '銀行口座情報')) ||
        _requirements.every((r) => r['name'] == '銀行口座情報')) {
      await _openBank();
      return;
    }
    if (initialRequirementId != null &&
        await _changeRegistered(_statusFor(initialRequirementId)))
      return;
    if (!mounted) return;

    final needle = _query.trim().toLowerCase();
    final candidates = _requirements
        .where((row) {
          if (_formIds105.contains(row['id']) || row['name'] == '銀行口座情報')
            return false;
          if (documentExemptionFor(
                _exemptions,
                _worker?['id']?.toString(),
                row['id']?.toString(),
              )?['active'] ==
              true)
            return false;
          if (needle.isEmpty) return true;
          return [
            row['name'],
            row['scope'],
          ].whereType<Object>().join(' ').toLowerCase().contains(needle);
        })
        .toList(growable: false);
    if (candidates.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(SkoLanguageController.tr("該当する書類種類がありません"))),
      );
      return;
    }

    var requirementId =
        initialRequirementId ?? candidates.first['id']?.toString();
    DateTime? expiresAt;
    final notes = TextEditingController();
    var attachPhoto = false;
    final photoEditingAvailable =
        repository is! OwnDocumentPhotoGateway ||
        repository.photoEditingAvailable;

    Future<dynamic>? dialogCompleted;
    final draft = await showTaskPage<Map<String, dynamic>>(
      context: context,
      builder: (dialogContext) {
        dialogCompleted ??= ModalRoute.of(dialogContext)?.completed;
        return Theme(
          data: _registrationTheme(dialogContext),
          child: StatefulBuilder(
            builder: (context, setDialogState) {
              SkoLanguageController.watch(context);
              return TaskPage(
                title: Text(SkoLanguageController.tr("自分の書類を登録")),
                content: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          SkoLanguageController.trParams("登録者：{value0}", {
                            "value0":
                                _worker?['name'] ??
                                SkoLanguageController.tr("本人"),
                          }),
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      _documentRegistrationStep(
                        '①',
                        '書類種類',
                        requirementId == null ? '必須' : '選択済み',
                        DropdownButtonFormField<String>(
                          isExpanded: true,
                          itemHeight: null,
                          initialValue: requirementId,
                          decoration: InputDecoration(
                            labelText: SkoLanguageController.tr("書類種類"),
                          ),
                          items: [
                            for (final row in candidates)
                              DropdownMenuItem<String>(
                                value: row['id']?.toString(),
                                child: Text(
                                  requiredDocumentName(
                                    row['name']?.toString() ?? '書類',
                                  ),
                                ),
                              ),
                          ],
                          onChanged: (value) => setDialogState(() {
                            requirementId = value;
                            attachPhoto = false;
                          }),
                        ),
                      ),
                      const SizedBox(height: 8),
                      _documentRegistrationStep(
                        '②',
                        '有効期限',
                        expiresAt == null
                            ? (candidates.any(
                                    (r) =>
                                        r['id']?.toString() == requirementId &&
                                        r['expiry_required'] == true,
                                  )
                                  ? '準備完了に必要'
                                  : '任意')
                            : '設定済み',
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(
                            candidates.any(
                                  (r) =>
                                      r['id']?.toString() == requirementId &&
                                      r['expiry_required'] == true,
                                )
                                ? SkoLanguageController.tr("有効期限（準備完了に必要）")
                                : SkoLanguageController.tr("有効期限"),
                          ),
                          subtitle: Text(
                            expiresAt == null
                                ? SkoLanguageController.tr("未設定")
                                : '${expiresAt!.year}/${expiresAt!.month.toString().padLeft(2, '0')}/${expiresAt!.day.toString().padLeft(2, '0')}',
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
                      ),
                      const SizedBox(height: 8),
                      _documentRegistrationStep(
                        '③',
                        '備考',
                        '任意',
                        TextField(
                          controller: notes,
                          decoration: InputDecoration(
                            labelText: SkoLanguageController.tr("備考"),
                          ),
                          maxLines: 2,
                        ),
                      ),
                      const SizedBox(height: 8),
                      if (!photoEditingAvailable)
                        Text(
                          SkoLanguageController.tr(
                            "複数写真は準備中です。会社で写真の送信が許可された書類のみ、写真未登録なら1枚を初回登録できます。保存済みの写真は保持します。",
                          ),
                        ),
                      _documentRegistrationStep(
                        '④',
                        '添付',
                        attachPhoto ? '次に選択' : '任意',
                        CheckboxListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(SkoLanguageController.tr("写真を添付する")),
                          value: attachPhoto,
                          onChanged:
                              !photoEditingAvailable &&
                                  workerDocumentPaths(
                                    _statusFor(requirementId ?? ''),
                                  ).isNotEmpty
                              ? null
                              : (value) => setDialogState(
                                  () => attachPhoto = value ?? false,
                                ),
                        ),
                      ),
                    ],
                  ),
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(dialogContext),
                    child: Text(SkoLanguageController.tr("キャンセル")),
                  ),
                  FilledButton(
                    onPressed: requirementId == null
                        ? null
                        : () => Navigator.pop(dialogContext, {
                            'requirementId': requirementId,
                            'expiresAt': expiresAt,
                            'notes': notes.text.trim(),
                            'attachPhoto': attachPhoto,
                          }),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text('⑤ '),
                        Text(SkoLanguageController.tr("登録")),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
        );
      },
    );
    // The route future resolves before its reverse animation unmounts fields.
    await dialogCompleted;
    notes.dispose();
    if (draft == null || !mounted) return;

    final requirement = draft['requirementId'] as String;
    if (await _changeRegistered(_statusFor(requirement))) return;
    if (!mounted) return;
    setState(() => _saving = true);
    try {
      if (repository is OwnDocumentPhotoGateway &&
          repository.photoEditingAvailable &&
          widget.pickPhoto == null &&
          draft['attachPhoto'] == true) {
        final photos = await editWorkerDocumentPhotos(
          context,
          paths: workerDocumentPaths(_statusFor(requirement)),
          signedUrl: repository.signedUrl,
          thumbnail: repository is _OwnDocumentRepositoryGateway
              ? repository.downloadThumbnail
              : null,
          download: repository is _OwnDocumentRepositoryGateway
              ? repository.downloadAttachment
              : null,
        );
        if (photos == null || !mounted) return;
        await repository.savePhotos(
          requirementId: requirement,
          expiresAt: draft['expiresAt'] as DateTime?,
          notes: draft['notes'] as String,
          photos: photos,
          expectedPaths: workerDocumentPaths(_statusFor(requirement)),
        );
        if (!mounted) return;
        await _load();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(SkoLanguageController.tr("自分の書類を登録しました"))),
          );
        }
        return;
      }
      Uint8List? attachmentBytes;
      String? originalFilename;
      if (draft['attachPhoto'] == true) {
        final source = await showModalBottomSheet<String>(
          context: context,
          builder: (sheetContext) => Theme(
            data: _registrationTheme(sheetContext),
            child: SafeArea(
              child: Wrap(
                children: [
                  ListTile(
                    leading: const Icon(Icons.photo_camera_outlined),
                    title: Text(SkoLanguageController.tr("カメラで撮影")),
                    onTap: () => Navigator.pop(sheetContext, 'camera'),
                  ),
                  ListTile(
                    leading: const Icon(Icons.photo_library_outlined),
                    title: Text(SkoLanguageController.tr("写真から選ぶ")),
                    onTap: () => Navigator.pop(sheetContext, 'gallery'),
                  ),
                  ListTile(
                    leading: const Icon(Icons.picture_as_pdf_outlined),
                    title: Text(SkoLanguageController.tr("PDFを選ぶ")),
                    onTap: () => Navigator.pop(sheetContext, 'pdf'),
                  ),
                ],
              ),
            ),
          ),
        );
        if (source == null || !mounted) return;
        if (source == 'pdf') {
          final file = await FilePicker.pickFile(
            type: FileType.custom,
            allowedExtensions: const ['pdf'],
          );
          if (file == null || !mounted) return;
          final bytes = await file.readAsBytes();
          if (bytes.length < 5 ||
              String.fromCharCodes(bytes.take(5)) != '%PDF-') {
            throw const FormatException('PDFファイルを選択してください。');
          }
          attachmentBytes = bytes;
          originalFilename = file.name;
        } else {
          final picked = widget.pickPhoto != null
              ? await widget.pickPhoto!(
                  source == 'camera' ? ImageSource.camera : ImageSource.gallery,
                )
              : await _picker.pickImage(
                  source: source == 'camera'
                      ? ImageSource.camera
                      : ImageSource.gallery,
                  imageQuality: 88,
                  maxWidth: 2400,
                );
          if (picked == null || !mounted) return;
          attachmentBytes = await picked.readAsBytes();
          originalFilename = picked.name;
        }
        if (!mounted) return;
      }

      await repository.saveOwnDocument(
        requirementId: requirement,
        expiresAt: draft['expiresAt'] as DateTime?,
        notes: draft['notes'] as String,
        attachmentBytes: attachmentBytes,
        originalFilename: originalFilename,
        requireEmptyAttachment:
            repository is OwnDocumentPhotoGateway &&
            !repository.photoEditingAvailable &&
            attachmentBytes != null,
      );
      if (!mounted) return;
      await _load();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(SkoLanguageController.tr("自分の書類を登録しました"))),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            SkoLanguageController.trParams("書類を登録できませんでした: {value0}", {
              "value0": error,
            }),
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _editPhotos(Map<String, dynamic> row, {bool append = false}) async {
    final gateway = _repository;
    if (!append && gateway is OwnDocumentChangeGateway && await _changeRegistered(row)) return;
    if (!mounted) return;
    if (gateway is! OwnDocumentPhotoGateway || _saving) return;
    final photos = await editWorkerDocumentPhotos(
      context,
      paths: workerDocumentPaths(row),
      signedUrl: gateway.signedUrl,
      thumbnail: gateway is _OwnDocumentRepositoryGateway
          ? gateway.downloadThumbnail
          : null,
      download: gateway is _OwnDocumentRepositoryGateway
          ? gateway.downloadAttachment
          : null,
      canEdit: gateway.photoEditingAvailable && (append || !workerDocumentHasRegisteredContent(row)),
      allowNewPhotos: append || !workerDocumentHasRegisteredContent(row),
      appendOnly: true,
      uploadNotice: [
        resourceDocumentReviewLabel(row['status']),
        if ((row['expires_at']?.toString() ?? '').isNotEmpty)
          '期限 ${row['expires_at']}',
      ].join('\n'),
    );
    if (photos == null || !mounted) return;
    requireWorkerDocumentAppendOnly(workerDocumentPaths(row), photos);
    if (photos.length == workerDocumentPaths(row).length) return;
    setState(() => _saving = true);
    try {
      await gateway.editPhotos(row, photos);
      if (mounted) await _load();
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              SkoLanguageController.trParams("写真を保存できませんでした: {value0}", {
                "value0": error,
              }),
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  ThemeData _registrationTheme(BuildContext context) {
    final theme = Theme.of(context);
    final text = theme.textTheme;
    return theme.copyWith(
      textTheme: text.copyWith(
        titleLarge: text.titleLarge?.copyWith(fontSize: 18),
        titleMedium: text.titleMedium?.copyWith(fontSize: 14),
        titleSmall: text.titleSmall?.copyWith(fontSize: 13),
        bodyLarge: text.bodyLarge?.copyWith(fontSize: 14),
        bodyMedium: text.bodyMedium?.copyWith(fontSize: 14),
        bodySmall: text.bodySmall?.copyWith(fontSize: 12),
        labelLarge: text.labelLarge?.copyWith(fontSize: 14),
        labelMedium: text.labelMedium?.copyWith(fontSize: 12),
        labelSmall: text.labelSmall?.copyWith(fontSize: 11),
      ),
      textButtonTheme: TextButtonThemeData(
        style: (theme.textButtonTheme.style ?? const ButtonStyle()).copyWith(
          minimumSize: const WidgetStatePropertyAll(Size(44, 44)),
          textStyle: const WidgetStatePropertyAll(TextStyle(fontSize: 14)),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: (theme.filledButtonTheme.style ?? const ButtonStyle()).copyWith(
          minimumSize: const WidgetStatePropertyAll(Size(44, 44)),
          textStyle: const WidgetStatePropertyAll(TextStyle(fontSize: 14)),
        ),
      ),
    );
  }

  ResourceAttachment _ownAttachment({
    required OwnDocumentRegistrationGateway? gateway,
    required String label,
    required String path,
    required String key,
    required String title,
    bool Function()? current,
  }) {
    Future<T> checked<T>(Future<T> Function() operation) async {
      if (current?.call() == false)
        throw StateError('Attachment scope changed');
      final result = await operation();
      if (current?.call() == false)
        throw StateError('Attachment scope changed');
      return result;
    }

    if (gateway is _OwnDocumentRepositoryGateway) {
      return ResourceAttachment(
        label: label,
        path: path,
        previewKey: key,
        recordTitle: title,
        loadThumbnail: () => checked(() => gateway.downloadThumbnail(path)),
        loadBytes: () => checked(() => gateway.downloadAttachment(path)),
        validateAccess: () =>
            checked(() => gateway.validateAttachmentAccess(path)),
      );
    }
    return signedResourceAttachment(
      label: label,
      path: path,
      previewKey: key,
      recordTitle: title,
      signedUrl: (value) => checked(() async {
        if (gateway is! OwnDocumentPhotoGateway)
          throw StateError('Attachment unavailable');
        return gateway.signedUrl(value);
      }),
    );
  }

  ResourceAttachmentGallery? _gallery() {
    final gateway = _repository, rows = _statuses, requirements = _requirements;
    final lease = _galleryLease, generation = _galleryGeneration;
    final worker = _worker?['id']?.toString(),
        company = _worker?['company_id']?.toString();
    if (gateway is! OwnDocumentGalleryGateway ||
        lease == null ||
        !lease() ||
        worker == null ||
        company == null ||
        company.isEmpty) {
      return null;
    }
    bool current() =>
        mounted &&
        !_loading &&
        generation == _galleryGeneration &&
        lease() &&
        identical(rows, _statuses) &&
        identical(requirements, _requirements) &&
        _worker?['id'] == worker &&
        _worker?['company_id'] == company &&
        (gateway is! OwnDocumentChangeGateway ||
            (gateway as OwnDocumentChangeGateway).isCurrentActor);
    if (requirements.any((row) => row['company_id'] != company) ||
        rows.any(
          (row) => row['worker_id'] == worker && row['company_id'] != company,
        )) {
      return null;
    }
    final entries = <ResourceAttachment>[];
    for (final requirement in requirements.where(
      (row) => row['company_id'] == company && row['is_active'] != false,
    )) {
      final id = requirement['id']?.toString();
      if (id == null || id.isEmpty) {
        continue;
      }
      final matches = rows
          .where(
            (row) =>
                row['company_id'] == company &&
                row['worker_id'] == worker &&
                row['requirement_id'] == id,
          )
          .toList();
      if (matches.length != 1) {
        continue;
      }
      final paths = workerDocumentPaths(matches.single);
      for (var i = 0; i < paths.length; i++) {
        entries.add(
          _ownAttachment(
            gateway: gateway,
            label: '${i + 1}',
            path: paths[i],
            key: 'document:$id:$i',
            title: requirement['name']?.toString() ?? '書類',
            current: current,
          ),
        );
      }
    }
    return ResourceAttachmentGallery(
      source: rows,
      workerId: worker,
      companyId: company,
      isCurrent: current,
      signal: _galleryChanges,
      changes: gateway.attachmentAuthChanges,
      entries: entries,
    );
  }

  void _showRegistrationHelp() {
    showTaskPage<void>(
      context: context,
      builder: (context) => Theme(
        data: _registrationTheme(context),
        child: TaskPage(
          title: Text(SkoLanguageController.tr("自分の書類を登録")),
          content: Text(
            SkoLanguageController.tr(
              "見出し・一覧・登録フォームの文字を小さめに揃えています。iPhoneの文字サイズ設定による拡大は利用できます。\n\n写真は表面・裏面・追加写真をまとめて保存できます。写真をタップすると拡大表示できます。自社・取引会社で共用の書類は、一度の登録を両方で使います。再撮影は不要です。保存済み書類は一覧から変更申請に進み、期限・備考と保存済み写真の並べ替え・一覧からの除外を申請できます。承認されるまで正式な書類は変わりません。保存済み書類への新しい写真の追加・差し替えは準備中です。小さい画像・PDFを押すと、その場で拡大できます。下の「書類を登録」から既存の書類を登録します。写真の選択や撮影をキャンセルした場合は保存しません。\n\n写真の送信や登録に失敗した場合は、登録成功として扱いません。送信結果が不明な場合は、書類一覧を再読み込みして確認してください。すでに保存した写真は、この画面の差し替えで削除しません。\n\n会社が表示した必要書類の写真・PDFを登録できます。免許証は「持っていない」の申告でも完了できます。本人確認書類はマイナンバーカードまたは住民票のどちらか1点です。銀行口座情報は入力済みの内容を確認します。失敗表示が出た場合は登録完了ではありません。",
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
    );
  }

  int? _warehouseCheckGeneration87;
  bool _sameWarehouseHint87(String company, int generation) =>
      mounted &&
      generation == _galleryGeneration &&
      widget.companyId == company;
  Future<void> _checkWarehouseManagement87(int generation) async {
    final company = widget.companyId;
    if (company == null || _warehouseCheckGeneration87 == generation) return;
    _warehouseCheckGeneration87 = generation;
    final worker = _worker?['id']?.toString() ?? '';
    final custom = widget.warehouseCapabilitiesLoader;
    if (custom == null && !SupabaseBackend.isInitialized) return;
    DocumentWarehouseTransport87? repository;
    try {
      late final Set<String> caps;
      if (custom != null) {
        caps = await custom(company, worker);
      } else {
        repository = DocumentWarehouseTransport87(
          SupabaseBackend.client,
          companyId: company,
          currentCompany: () => widget.companyId,
        );
        caps = await repository.loadCapabilities();
      }
      if (_sameWarehouseHint87(company, generation))
        setState(
          () => _warehouseManage87 = caps.any(
            {
              'read',
              'template_create',
              'template_edit',
              'template_trash',
              'draft_create',
              'draft_edit',
              'share',
              'manage_permissions',
            }.contains,
          ),
        );
    } catch (_) {
      if (_sameWarehouseHint87(company, generation))
        setState(() => _warehouseManage87 = false);
    } finally {
      repository?.dispose();
    }
  }

  Future<void> _openWarehouseManagement87() async {
    final company = widget.companyId, worker = _worker?['id']?.toString() ?? '';
    if (company == null || !_warehouseManage87) return;
    final custom = widget.warehouseManagementBuilder;
    if (custom != null) {
      await Navigator.of(
        context,
      ).push(MaterialPageRoute<void>(builder: (_) => custom(company, worker)));
      return;
    }
    if (!SupabaseBackend.isInitialized) return;
    final repository = DocumentWarehouseTransport87(
      SupabaseBackend.client,
      companyId: company,
      currentCompany: () => widget.companyId,
    );
    try {
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => DocumentWarehousePage87(
            repository: repository,
            companyId: company,
          ),
        ),
      );
    } finally {
      repository.dispose();
    }
  }

  Widget _warehouseManagementTile87() => ListTile(
    key: const Key('own-company-warehouse-manage87'),
    leading: const Icon(Icons.folder_copy_outlined),
    title: Text(
      SkoLanguageController.isEnglish
          ? 'Manage company document warehouse'
          : '会社の書類倉庫を管理',
    ),
    subtitle: Text(
      SkoLanguageController.isEnglish
          ? 'Only your explicitly granted warehouse permissions'
          : '許可された書類倉庫の操作だけを表示',
    ),
    onTap: _loading || _saving ? null : _openWarehouseManagement87,
  );

  Future<void> _openSharedCompanyDocuments87() async {
    final company = _worker?['company_id']?.toString(),
        worker = _worker?['id']?.toString();
    if (company == null || worker == null || _loading || _saving) return;
    final custom = widget.sharedDocumentBuilder;
    if (custom != null) {
      await Navigator.of(
        context,
      ).push(MaterialPageRoute<void>(builder: (_) => custom(company, worker)));
      return;
    }
    if (!SupabaseBackend.isInitialized) return;
    final repository = DocumentWarehouseTransport87(
      SupabaseBackend.client,
      companyId: company,
      currentCompany: () => (_worker?['id'] == worker)
          ? (_worker?['company_id']?.toString())
          : null,
    );
    try {
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => DocumentWarehousePage87(
            repository: repository,
            employeeOnly: true,
            employeeWorkerId: worker,
          ),
        ),
      );
    } finally {
      repository.dispose();
    }
  }

  Future<void> _openForm105(String requirement) async {
    final gateway = _repository;
    final company = _worker?['company_id'] as String?;
    final worker = _worker?['id'] as String?;
    if (gateway is! OwnFormGateway105 ||
        company == null ||
        worker == null ||
        _loading ||
        _saving)
      return;
    final task = _formTasks105
        .where((t) => t['requirement_id'] == requirement)
        .firstOrNull;
    if (task?['handoff_id'] is String &&
        {
          'awaiting_company_ipad',
          'awaiting_trusted_render',
        }.contains(task?['stage'])) {
      await Navigator.of(context).push<void>(
        MaterialPageRoute(
          builder: (_) => TabletHandoff107Page(
            gateway: gateway as OwnFormGateway105,
            companyId: company,
            workerId: worker,
            tasks: [task!],
            handoffId: task['handoff_id'] as String,
          ),
        ),
      );
      if (mounted) await _load();
      return;
    }
    if (task?['handoff_id'] is String && task?['receipt_id'] is String) {
      final formGateway = gateway as OwnFormGateway105;
      await Navigator.of(context).push<void>(
        MaterialPageRoute(
          builder: (_) => TabletReceipt107Page(
            companyId: company,
            workerId: worker,
            load: () => formGateway.formRequest105('tablet_own_read_receipt', {
              'handoff_id': task!['handoff_id'],
            }),
            captureScope: formGateway.captureFormScope105,
            authChanges: formGateway.formAuthChanges105,
          ),
        ),
      );
      if (mounted) await _load();
      return;
    }
    if (!_companySelection105) return;
    try {
      await Navigator.of(context).push<bool>(
        MaterialPageRoute(
          builder: (_) => OwnFormPage105(
            gateway: gateway as OwnFormGateway105,
            companyId: company,
            workerId: worker,
            requirementId: requirement,
          ),
        ),
      );
    } finally {
      if (mounted) await _load();
    }
  }

  Future<void> _handoff107() async {
    final gateway = _repository;
    final company = _worker?['company_id'] as String?;
    final worker = _worker?['id'] as String?;
    final tasks = _formTasks105
        .where(
          (t) =>
              t['stage'] == 'provisionally_signed' && t['version_id'] is String,
        )
        .toList();
    if (gateway is! OwnFormGateway105 ||
        company == null ||
        worker == null ||
        tasks.isEmpty ||
        !_companySelection105 ||
        _loading ||
        _saving)
      return;
    try {
      await Navigator.of(context).push<void>(
        MaterialPageRoute(
          builder: (_) => TabletHandoff107Page(
            gateway: gateway as OwnFormGateway105,
            companyId: company,
            workerId: worker,
            tasks: tasks,
          ),
        ),
      );
    } finally {
      if (mounted) await _load();
    }
  }

  Future<void> _openBirthProfile105() async {
    final open = widget.onOpenProfile;
    if (open == null || _loading || _saving) return;
    setState(() => _saving = true);
    try {
      await open();
    } finally {
      if (mounted) {
        setState(() => _saving = false);
        await _load();
      }
    }
  }

  List<Widget> _retainedUploads105() {
    final result = <Widget>[];
    for (final requirement in _requirements) {
      final id = requirement['id']?.toString();
      if (!_formIds105.contains(id) ||
          requirement['company_id'] != _worker?['company_id']) {
        continue;
      }
      final matches = _statuses.where(
        (row) =>
            row['requirement_id'] == id &&
            row['worker_id'] == _worker?['id'] &&
            row['company_id'] == _worker?['company_id'],
      );
      for (final row in matches) {
        final paths = workerDocumentPaths(row);
        if (paths.isEmpty) continue;
        final name = requiredDocumentName(
          requirement['name']?.toString() ?? '書類',
        );
        result.add(
          ResourceRegistrationCard(
            key: ValueKey('retained-upload105:$id'),
            title: name,
            translateTitle: false,
            icon: Icons.folder_copy_outlined,
            registered: true,
            statusLabel: '以前のアップロード（保管）',
            detailLabel: '新しい署名書類とは別に保管しています。',
            attachments: [
              for (var i = 0; i < paths.length; i++)
                _ownAttachment(
                  gateway: _repository,
                  label: '${i + 1}',
                  path: paths[i],
                  key: 'document:$id:$i',
                  title: name,
                ),
            ],
            gallery: _gallery(),
            requireGalleryScope: true,
            onAction: null,
          ),
        );
      }
    }
    return result;
  }

  Widget _formsCard105() => Card(
    margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const ListTile(
          leading: Icon(Icons.draw_outlined),
          title: Text('会社が指定した入力・署名書類'),
          subtitle: Text('登録情報の確認 → 仮サイン → 会社のiPadで本サイン。署名書類は追加保存します。'),
        ),
        if (_formsError105 != null)
          Padding(
            padding: const EdgeInsets.all(12),
            child: Text(_formsError105!),
          )
        else if (!_companySelection105)
          const Padding(
            padding: EdgeInsets.all(12),
            child: Text('会社の必要書類の確定待ちです。管理者に確認してください。'),
          )
        else if (_formTasks105.isEmpty)
          const Padding(
            padding: EdgeInsets.all(12),
            child: Text('会社が指定した入力・署名書類はありません。'),
          ),
        if (_companySelection105 &&
            _formTasks105.any(
              (t) =>
                  t['stage'] == 'provisionally_signed' &&
                  t['version_id'] is String,
            ))
          Padding(
            padding: const EdgeInsets.all(12),
            child: FilledButton.icon(
              onPressed: _loading || _saving ? null : _handoff107,
              icon: const Icon(Icons.tablet_mac),
              label: const Text('仮登録した書類を会社のiPadへ引き継ぐ'),
            ),
          ),
        for (final task in _formTasks105.where(
          (task) =>
              _query.trim().isEmpty ||
              (task['name'] as String).toLowerCase().contains(
                _query.trim().toLowerCase(),
              ),
        ))
          ListTile(
            key: ValueKey('own-form105:${task['requirement_id']}'),
            title: Text(task['name'] as String),
            subtitle: Text(
              task['stage'] == 'needs_age_confirmation'
                  ? 'プロフィールの生年月日を確認してください（登録日時点の18〜19歳対象）'
                  : task['available'] != true && task['receipt_id'] is! String
                  ? '会社の書式準備待ち'
                  : ownFormStageLabel105(task['stage'] as String?),
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: task['stage'] == 'needs_age_confirmation'
                ? (_saving || _loading || widget.onOpenProfile == null
                      ? null
                      : _openBirthProfile105)
                : _saving ||
                      _loading ||
                      ((!_companySelection105 || task['available'] != true) &&
                          task['receipt_id'] is! String)
                ? null
                : () => _openForm105(task['requirement_id'] as String),
          ),
        if (_retainedUploads105().isNotEmpty)
          ExpansionTile(
            key: const ValueKey('retained-uploads105'),
            title: const Text('以前アップロードした書類（保管）'),
            children: _retainedUploads105(),
          ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    SkoLanguageController.watch(context);
    final needle = _query.trim().toLowerCase();
    final requirements = _requirements
        .where((row) {
          if (_formIds105.contains(row['id'])) return false;
          if (needle.isEmpty) return true;
          return [
            row['name'],
            row['scope'],
          ].whereType<Object>().join(' ').toLowerCase().contains(needle);
        })
        .toList(growable: false);

    return Theme(
      data: _registrationTheme(context),
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            SkoLanguageController.tr("書類登録"),
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
          ),
          actions: [
            if (_repository is OwnDocumentAdminCorrectionGateway)
              IconButton(
                tooltip: SkoLanguageController.tr("書類訂正の結果を確認"),
                onPressed: _loading || _saving
                    ? null
                    : _recoverAdminCorrections,
                icon: const Icon(Icons.history_outlined),
              ),
            IconButton(
              tooltip: SkoLanguageController.tr("書類登録のヘルプ"),
              onPressed: _showRegistrationHelp,
              icon: const Icon(Icons.help_outline),
            ),
            IconButton(
              tooltip: SkoLanguageController.tr("再読み込み"),
              onPressed: _loading || _saving ? null : _load,
              icon: const Icon(Icons.refresh),
            ),
          ],
        ),
        bottomNavigationBar: ResourceRegistrationFooter(
          label: '書類を登録',
          onPressed:
              _loading ||
                  _saving ||
                  _formsError105 != null ||
                  _requirements
                      .where((r) => !_formIds105.contains(r['id']))
                      .isEmpty ||
                  _worker == null
              ? null
              : _registerDocument,
        ),
        body: SafeArea(
          child: Column(
            children: [
              if (_warehouseManage87) _warehouseManagementTile87(),
              Expanded(
                child: _loading
                    ? const Center(child: CircularProgressIndicator())
                    : _error != null
                    ? Center(
                        child: Text(
                          SkoLanguageController.trError(_error!),
                          textAlign: TextAlign.center,
                        ),
                      )
                    : Column(
                        children: [
                          CollapsibleControls133(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                ExpansionTile(
                                  key: const ValueKey('own-document-guide113'),
                                  initiallyExpanded: false,
                                  title: Text(
                                    SkoLanguageController.isEnglish
                                        ? 'Document registration guide'
                                        : '書類登録のご案内',
                                  ),
                                  children: [
                                    ListTile(
                                      key: const Key(
                                        'own-company-shared-documents87',
                                      ),
                                      leading: const Icon(
                                        Icons.folder_shared_outlined,
                                      ),
                                      title: Text(
                                        SkoLanguageController.isEnglish
                                            ? 'Documents shared by your company'
                                            : '会社から共有された書類',
                                      ),
                                      subtitle: Text(
                                        SkoLanguageController.isEnglish
                                            ? 'Only completed PDFs explicitly shared with you'
                                            : '本人へ明示的に共有された完成PDFだけを確認・印刷',
                                      ),
                                      onTap:
                                          _worker == null ||
                                              _loading ||
                                              _saving ||
                                              (widget.sharedDocumentBuilder ==
                                                      null &&
                                                  !SupabaseBackend
                                                      .isInitialized)
                                          ? null
                                          : _openSharedCompanyDocuments87,
                                    ),
                                    Card(
                                      margin: const EdgeInsets.fromLTRB(
                                        12,
                                        10,
                                        12,
                                        6,
                                      ),
                                      child: ListTile(
                                        leading: const CircleAvatar(
                                          child: Icon(Icons.person_outline),
                                        ),
                                        title: Text(
                                          _worker?['name']?.toString() ??
                                              SkoLanguageController.tr("本人"),
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w900,
                                          ),
                                        ),
                                        subtitle: Text(
                                          SkoLanguageController.tr(
                                            "ログイン中の本人の書類だけを表示します",
                                          ),
                                          style: TextStyle(fontSize: 12),
                                        ),
                                      ),
                                    ),
                                    if (_repository
                                            is OwnDocumentPhotoGateway &&
                                        !(_repository
                                                as OwnDocumentPhotoGateway)
                                            .photoEditingAvailable)
                                      Padding(
                                        padding: EdgeInsets.symmetric(
                                          horizontal: 16,
                                          vertical: 8,
                                        ),
                                        child: Text(
                                          SkoLanguageController.tr(
                                            "会社が表示した必要書類に写真・PDFを添付します。免許証は「持っていない」の申告でも完了できます。",
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                                Padding(
                                  padding: const EdgeInsets.fromLTRB(
                                    12,
                                    6,
                                    12,
                                    8,
                                  ),
                                  child: TextField(
                                    decoration: InputDecoration(
                                      prefixIcon: Icon(Icons.search),
                                      hintText: SkoLanguageController.tr(
                                        "書類種類で検索",
                                      ),
                                    ),
                                    onChanged: (value) =>
                                        setState(() => _query = value),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Expanded(
                            child: ListView.separated(
                              key: const ValueKey('own-document-list113'),
                              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                              itemCount:
                                  requirements.length +
                                  (_repository is OwnFormGateway105 ? 1 : 0),
                              separatorBuilder: (_, __) =>
                                  const SizedBox(height: 8),
                              itemBuilder: (context, index) {
                                final hasForms =
                                    _repository is OwnFormGateway105;
                                if (hasForms && index == 0)
                                  return _formsCard105();
                                final requirement =
                                    requirements[index - (hasForms ? 1 : 0)];
                                final id = requirement['id']?.toString() ?? '';
                                final status = _statusFor(id);
                                final exemption = documentExemptionFor(
                                  _exemptions,
                                  _worker?['id']?.toString(),
                                  id,
                                );
                                final exempt = exemption?['active'] == true;
                                final notHeld = isOwnDriverLicenseNotHeld(
                                  requirement,
                                  exemption,
                                );
                                final paths = workerDocumentPaths(status);
                                final needsRegistration =
                                    status == null ||
                                    (paths.isEmpty &&
                                        _repository
                                            is OwnDocumentPhotoGateway &&
                                        !(_repository
                                                as OwnDocumentPhotoGateway)
                                            .photoEditingAvailable);
                                final isBank =
                                    requirement['name']?.toString() == '銀行口座情報';
                                final attachmentMissing =
                                    status != null &&
                                    requirement['is_required'] == true &&
                                    !isBank &&
                                    paths.isEmpty;
                                final display = workerDocumentDisplayStatus(
                                  requirement,
                                  status,
                                  bankRegistered: _bankState?.registered,
                                );
                                final incomplete = isBank
                                    ? !display.complete
                                    : needsRegistration || !display.complete;
                                final label = display.label;
                                final gateway = _repository;
                                final attachments = [
                                  for (var i = 0; i < paths.length; i++)
                                    _ownAttachment(
                                      gateway: gateway,
                                      label: '${i + 1}',
                                      path: paths[i],
                                      key: 'document:$id:$i',
                                      title:
                                          requirement['name']?.toString() ??
                                          '書類',
                                    ),
                                ];
                                final action = _saving || _formsError105 != null
                                    ? null
                                    : isBank
                                    ? _openBank
                                    : attachmentMissing &&
                                          workerDocumentHasRegisteredContent(
                                            status,
                                          )
                                    ? () => _changeRegistered(status)
                                    : needsRegistration
                                    ? () => _registerDocument(
                                        initialRequirementId: id,
                                      )
                                    : gateway is OwnDocumentPhotoGateway
                                    ? () => _editPhotos(status)
                                    : () => _registerDocument(
                                        initialRequirementId: id,
                                      );
                                final dates = DataDateLabels.labels(
                                  createdAt: status?['created_at'],
                                  updatedAt: status?['updated_at'],
                                );
                                final card = ResourceRegistrationCard(
                                  key: ValueKey(
                                    'own-document:${gateway is _OwnDocumentRepositoryGateway ? gateway.actorId : ''}:${_worker?['id']}:$id',
                                  ),
                                  title: requiredDocumentName(
                                    requirement['name']?.toString() ?? '書類',
                                  ),
                                  translateTitle: false,
                                  icon: Icons.description_outlined,
                                  registered: exempt || !incomplete,
                                  statusLabel: notHeld
                                      ? '未所持'
                                      : (exempt ? '提出免除' : label),
                                  dateLabel: dates.isEmpty
                                      ? ''
                                      : requiredDocumentDateLabel(dates.first),
                                  detailLabel: [
                                    if (notHeld)
                                      SkoLanguageController.tr('本人申告：未所持'),
                                    if (exempt && !notHeld)
                                      SkoLanguageController.trParams(
                                        '管理者設定：{value0}',
                                        {'value0': exemption!['reason']},
                                      ),
                                    if (!exempt && status != null)
                                      SkoLanguageController.tr(
                                        resourceDocumentReviewLabel(
                                          status['status'],
                                        ),
                                      ),
                                    SkoLanguageController.tr(
                                      workerDocumentScopeLabel(
                                        requirement['scope'],
                                      ),
                                    ),
                                    if ((status?['expires_at']?.toString() ??
                                            '')
                                        .isNotEmpty)
                                      SkoLanguageController.trParams(
                                        '期限 {value0}',
                                        {'value0': status?['expires_at']},
                                      ),
                                    if (paths.length > 2)
                                      SkoLanguageController.trParams(
                                        '添付 {value0}件（詳細で確認）',
                                        {'value0': paths.length},
                                      ),
                                  ].join(' / '),
                                  attachments: attachments,
                                  gallery: _gallery(),
                                  requireGalleryScope: true,
                                  onAction: exempt ? null : action,
                                  onOpenDetail: exempt ? null : action,
                                );
                                final canDeclare =
                                    gateway
                                        is OwnDriverLicensePossessionGateway &&
                                    _worker?['affiliation'] == 'employee' &&
                                    _worker?['status'] == 'active' &&
                                    requirement['name'] == '運転免許証' &&
                                    requirement['scope'] == 'internal' &&
                                    requirement['company_id'] ==
                                        _worker?['company_id'] &&
                                    paths.isEmpty &&
                                    (!exempt || notHeld);
                                final canAppend = status != null && !isBank && !exempt && gateway is OwnDocumentPhotoGateway && gateway.photoEditingAvailable;
                                final addPhotos = canAppend ? Align(
                                  alignment: Alignment.centerRight,
                                  child: TextButton.icon(
                                    key: ValueKey('own-document-add-photos:$id'),
                                    onPressed: _saving ? null : () => _editPhotos(status, append: true),
                                    icon: const Icon(Icons.add_photo_alternate_outlined),
                                    label: Text(SkoLanguageController.tr('写真を追加')),
                                  ),
                                ) : const SizedBox.shrink();
                                if (!canDeclare) return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [card, addPhotos]);
                                return Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    card,
                                    addPhotos,
                                    Align(
                                      alignment: Alignment.centerRight,
                                      child: TextButton.icon(
                                        key: ValueKey(
                                          'own-license-possession:$id',
                                        ),
                                        icon: Icon(
                                          notHeld
                                              ? Icons.add_card
                                              : Icons.no_accounts_outlined,
                                        ),
                                        label: Text(
                                          SkoLanguageController.tr(
                                            notHeld ? '免許証を登録する' : '持っていない',
                                          ),
                                        ),
                                        onPressed: _saving
                                            ? null
                                            : () => _setLicensePossession(
                                                requirement,
                                                exemption,
                                                hasLicense: notHeld,
                                              ),
                                      ),
                                    ),
                                  ],
                                );
                              },
                            ),
                          ),
                        ],
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

Widget _documentRegistrationStep(
  String number,
  String label,
  String status,
  Widget child,
) {
  return Container(
    width: double.infinity,
    padding: const EdgeInsets.all(10),
    decoration: BoxDecoration(
      border: Border.all(color: const Color(0xFF1976D2), width: 1),
      borderRadius: BorderRadius.circular(10),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              number,
              style: const TextStyle(
                color: Color(0xFF1976D2),
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Wrap(
                spacing: 8,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    SkoLanguageController.tr(label),
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  Text(
                    SkoLanguageController.tr(status),
                    style: TextStyle(
                      color: status == '選択済み' || status == '設定済み'
                          ? Colors.green.shade700
                          : Colors.black54,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        child,
      ],
    ),
  );
}
