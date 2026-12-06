import 'dart:convert';

import 'package:crypto/crypto.dart';

import '../profile/profile_image_upload_scope141.dart';
import '../profile/avatar_upload_format.dart';

import 'dart:typed_data';
import 'dart:math';

import 'package:supabase_flutter/supabase_flutter.dart';

String _resourceOperationId() {
  final random = Random.secure();
  final bytes = List.generate(16, (_) => random.nextInt(256));
  bytes[6] = (bytes[6] & 15) | 64;
  bytes[8] = (bytes[8] & 63) | 128;
  final hex = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
  return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
}

/// Resource data has an explicit projection. Never reuse the private personnel
/// or bank/onboarding snapshots as a delegated card response.
class EmployeeResourceCardSnapshot {
  EmployeeResourceCardSnapshot._(
    this.companyId,
    this.actorId,
    this.access,
    this.administrator,
    this.workers,
    this.qualificationMasters,
    this.qualifications,
    this.requirements,
    this.documents,
    this.selfWorkerId,
  );
  final String companyId, actorId, access;
  final bool administrator;
  final String? selfWorkerId;
  final List<Map<String, dynamic>> workers,
      qualificationMasters,
      qualifications,
      requirements,
      documents;
  bool get canEdit => access == 'edit';

  static bool uuid(Object? value) =>
      value is String &&
      RegExp(
        r'^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$',
        caseSensitive: false,
      ).hasMatch(value);

  static List<Map<String, dynamic>> _rows(Object? value, Set<String> keys) {
    if (value is! List) throw const FormatException('Invalid resource rows');
    final ids = <String>{};
    return List.unmodifiable(
      value.map((row) {
        if (row is! Map ||
            !uuid(row['id']) ||
            row.keys.any((key) => !keys.contains(key)) ||
            !ids.add(row['id'])) {
          throw const FormatException('Invalid resource projection');
        }
        if (keys.any((key) => !row.containsKey(key))) {
          throw const FormatException('Missing resource fields');
        }
        for (final entry in row.entries) {
          final key = entry.key, value = entry.value;
          if (value == null) continue;
          if (key == '_snapshot') {
            if (value is! Map) {
              throw const FormatException('Invalid resource snapshot');
            }
          } else if (const {
            'original_verified',
            'license_not_held',
            'is_active',
            'expiry_required',
            'can_edit',
          }.contains(key)) {
            if (value is! bool) {
              throw const FormatException('Invalid resource boolean');
            }
          } else if (const {
            'attachment_paths',
            'attachment_extra_paths',
          }.contains(key)) {
            if (value is! List || value.any((v) => v is! String)) {
              throw const FormatException('Invalid resource files');
            }
          } else if (value is! String) {
            throw const FormatException('Invalid resource text');
          }
        }
        if ((keys.contains('name') && row['name'] is! String) ||
            (keys.contains('original_verified') &&
                (row['original_verified'] is! bool ||
                    row['license_not_held'] is! bool)) ||
            (keys.contains('is_active') && row['is_active'] is! bool) ||
            (keys.contains('expiry_required') &&
                row['expiry_required'] is! bool)) {
          throw const FormatException('Invalid required resource field');
        }
        for (final key in [
          'worker_id',
          'qualification_master_id',
          'requirement_id',
        ]) {
          if (keys.contains(key) && !uuid(row[key])) {
            throw const FormatException('Invalid resource relationship');
          }
        }
        if (keys.contains('requirement_id') &&
            keys.contains('status') &&
            !const {
              'not_submitted',
              'submitted',
              'missing',
              'expired',
              'verified',
            }.contains(row['status'])) {
          throw const FormatException('Invalid resource status');
        }
        if (keys.contains('updated_at') &&
            (row['updated_at'] is! String ||
                DateTime.tryParse(row['updated_at']) == null)) {
          throw const FormatException('Invalid resource version');
        }
        return Map<String, dynamic>.unmodifiable(
          Map<String, dynamic>.from(row),
        );
      }),
    );
  }

  factory EmployeeResourceCardSnapshot.parse(
    Object? raw, {
    required String companyId,
    required String actorId,
  }) {
    if (raw is! Map ||
        raw['contract_version'] != 1 ||
        raw['company_id'] != companyId ||
        raw['actor_id'] != actorId ||
        !['read', 'edit'].contains(raw['access']) ||
        raw['administrator'] is! bool ||
        (raw['administrator'] == true && raw['access'] != 'edit')) {
      throw const FormatException('Invalid resource capability');
    }
    final workers = _rows(raw['workers'], {
      'id',
      'name',
      'kana',
      'phone',
      'employee_number',
      'department',
      'hire_date',
      'updated_at',
      '_snapshot',
      'status',
    });
    final masters = _rows(raw['qualification_masters'], {
      'id',
      'name',
      'issuer',
      'is_active',
    });
    final qualifications = _rows(raw['qualifications'], {
      'id',
      'worker_id',
      'qualification_master_id',
      'certificate_number',
      'issued_at',
      'expires_at',
      'issuer',
      'attachment_path',
      'attachment_back_path',
      'attachment_extra_paths',
      'updated_at',
      '_snapshot',
      'can_edit',
    });
    final requirements = _rows(raw['document_requirements'], {
      'id',
      'name',
      'expiry_required',
    });
    final documents = _rows(raw['documents'], {
      'id',
      'worker_id',
      'requirement_id',
      'status',
      'expires_at',
      'original_verified',
      'attachment_path',
      'attachment_paths',
      'updated_at',
      'license_not_held',
      '_snapshot',
      'can_edit',
    });
    if (raw['self_worker_id'] != null && !uuid(raw['self_worker_id'])) {
      throw const FormatException('Invalid self worker');
    }
    for (final row in [...workers, ...qualifications, ...documents]) {
      final version = row['_snapshot'];
      final keys = row.containsKey('qualification_master_id')
          ? {
              'id',
              'company_id',
              'worker_id',
              'qualification_master_id',
              'certificate_number',
              'issued_at',
              'expires_at',
              'issuer',
              'attachment_path',
              'attachment_back_path',
              'attachment_extra_paths',
              'updated_at',
            }
          : row.containsKey('requirement_id')
          ? {
              'id',
              'company_id',
              'worker_id',
              'requirement_id',
              'status',
              'expires_at',
              'original_verified',
              'attachment_path',
              'attachment_paths',
              'template_version_id',
              'updated_at',
            }
          : {
              'id',
              'company_id',
              'name',
              'employee_number',
              'department',
              'hire_date',
              'updated_at',
            };
      if (version is! Map ||
          version.length != keys.length ||
          version.keys.any((k) => !keys.contains(k)) ||
          version['company_id'] != companyId ||
          version.entries.any(
            (e) =>
                row.containsKey(e.key) &&
                !EmployeeResourceCardRepository.same(row[e.key], e.value),
          )) {
        throw const FormatException('Invalid resource version binding');
      }
    }
    final workerIds = workers.map((w) => w['id']).toSet();
    final masterIds = masters.map((m) => m['id']).toSet();
    final requirementIds = requirements.map((r) => r['id']).toSet();
    for (final row in [...qualifications, ...documents]) {
      if (!workerIds.contains(row['worker_id']) ||
          (row.containsKey('qualification_master_id') &&
              !masterIds.contains(row['qualification_master_id'])) ||
          (row.containsKey('requirement_id') &&
              !requirementIds.contains(row['requirement_id']))) {
        throw const FormatException('Resource relationship changed');
      }
      for (final key in ['attachment_path', 'attachment_back_path']) {
        final path = row[key];
        if (path != null && !_path(path, companyId, row['worker_id'])) {
          throw const FormatException('Resource attachment scope changed');
        }
      }
      for (final key in ['attachment_paths', 'attachment_extra_paths']) {
        final paths = row[key];
        if (paths != null &&
            (paths is! List ||
                paths.any((p) => !_path(p, companyId, row['worker_id'])))) {
          throw const FormatException('Resource attachment scope changed');
        }
      }
    }
    return EmployeeResourceCardSnapshot._(
      companyId,
      actorId,
      raw['access'] as String,
      raw['administrator'] as bool,
      workers,
      masters,
      qualifications,
      requirements,
      documents,
      raw['self_worker_id'] as String?,
    );
  }

  static bool _path(Object? value, String company, Object worker) {
    if (value is! String ||
        !value.startsWith('$company/$worker/') ||
        value.contains('\\') ||
        value.contains('\u0000')) {
      return false;
    }
    final segments = value.split('/');
    return segments.length >= 4 &&
        !segments.any((p) => p.isEmpty || p == '.' || p == '..');
  }
}

class EmployeeResourceCardRepository {
  EmployeeResourceCardRepository(this.client, {required this.companyId}) {
    if (!EmployeeResourceCardSnapshot.uuid(companyId)) {
      throw ArgumentError('Invalid resource company');
    }
  }
  final SupabaseClient client;
  final String companyId;
  bool _needsReload = false;
  String? get actorId => client.auth.currentUser?.id;
  String get sessionKey =>
      '$actorId/${client.auth.currentSession?.accessToken}';
  Stream<AuthState> get authChanges => client.auth.onAuthStateChange;
  bool get needsReload => _needsReload;

  Future<Object?> _rpc(
    String name,
    Map<String, dynamic> body, {
    bool write = false,
    String? expectedSession,
  }) async {
    if (expectedSession != null) _requireSession(expectedSession);
    if (write && _needsReload) throw const EmployeeResourceOutcomeUnconfirmed();
    final session = client.auth.currentSession;
    final key = sessionKey;
    if (session == null ||
        session.isExpired ||
        !EmployeeResourceCardSnapshot.uuid(actorId)) {
      throw StateError('ログイン状態を確認してください。');
    }
    try {
      final result = await client
          .rpc(name, params: body)
          .setHeader('Authorization', 'Bearer ${session.accessToken}');
      if (sessionKey != key) {
        if (write) _needsReload = true;
        throw StateError('会社またはログイン情報が変更されました。');
      }
      return result;
    } on PostgrestException catch (error) {
      if (write &&
          !const {
            '42501',
            '40001',
            'PT409',
            '22023',
            '22007',
            '22008',
            '22001',
            '23505',
            '23514',
            'P0001',
          }.contains(error.code)) {
        _needsReload = true;
        throw const EmployeeResourceOutcomeUnconfirmed();
      }
      throw StateError(
        error.code == '42501'
            ? '社員資格書類の権限が変更されました。開き直してください。'
            : '保存済みの内容を再読み込みして確認してください。',
      );
    } catch (error) {
      if (write) {
        _needsReload = true;
        throw const EmployeeResourceOutcomeUnconfirmed();
      }
      rethrow;
    }
  }

  Future<EmployeeResourceCardSnapshot> read() async {
    final actor = actorId;
    if (actor == null) throw StateError('ログイン状態を確認してください。');
    final snapshot = EmployeeResourceCardSnapshot.parse(
      await _rpc('employee_resource_card_snapshot61', {
        'p_company_id': companyId,
      }),
      companyId: companyId,
      actorId: actor,
    );
    _needsReload = false;
    return snapshot;
  }

  void _requireSession(String expected) {
    if (sessionKey != expected) throw StateError('会社またはログイン情報が変更されました。');
  }

  static Object? _normalized(Object? value) {
    if (value is String) return value.trim().isEmpty ? null : value.trim();
    return value;
  }

  static bool _matchesChanges(Map row, Map<String, dynamic> changes) => changes
      .entries
      .every((e) => same(_normalized(row[e.key]), _normalized(e.value)));
  static bool _attachmentsKept(Map<String, dynamic>? before, Map after) {
    if (before == null) {
      return paths(Map<String, dynamic>.from(after)).isEmpty &&
          after['original_verified'] != true;
    }
    return const [
      'attachment_path',
      'attachment_back_path',
      'attachment_paths',
      'attachment_extra_paths',
      'original_verified',
      'license_not_held',
    ].every(
      (key) =>
          key == 'license_not_held' && !after.containsKey(key) ||
          same(before[key], after[key]),
    );
  }

  static bool same(Object? a, Object? b) {
    if (a is Map && b is Map) {
      return a.length == b.length &&
          a.keys.every((k) => b.containsKey(k) && same(a[k], b[k]));
    }
    if (a is List && b is List) {
      return a.length == b.length &&
          List.generate(a.length, (i) => same(a[i], b[i])).every((v) => v);
    }
    return a == b;
  }

  Future<EmployeeResourceCardSnapshot> _edit(String workerId) async {
    if (_needsReload || hasPendingQualificationPhoto142) {
      throw const EmployeeResourceOutcomeUnconfirmed();
    }
    final value = await read();
    if (!value.canEdit || !value.workers.any((w) => w['id'] == workerId)) {
      throw StateError('社員資格書類の編集権限を確認してください。');
    }
    return value;
  }

  void _changes(Map<String, dynamic> value, Set<String> keys) {
    if (value.keys.any((k) => !keys.contains(k))) {
      throw const FormatException('Invalid resource changes');
    }
  }

  void _receipt(Object? value, {String? workerId, String? operationId}) {
    if (value is! Map ||
        value['contract_version'] != 1 ||
        value['company_id'] != companyId ||
        value['user_id'] != actorId ||
        (workerId != null && value['worker_id'] != workerId) ||
        (operationId != null && value['operation_id'] != operationId)) {
      _needsReload = true;
      throw const EmployeeResourceOutcomeUnconfirmed();
    }
  }

  Future<String> saveBasic(
    Map<String, dynamic> expected,
    Map<String, dynamic> changes,
  ) async {
    final operationSession = sessionKey;
    _changes(changes, {'name', 'employee_number', 'department', 'hire_date'});
    final before = await _edit(expected['id'] as String);
    if (!same(
      before.workers.singleWhere((w) => w['id'] == expected['id']),
      expected,
    )) {
      throw StateError('保存済みの内容を再読み込みして確認してください。');
    }
    final operation = _resourceOperationId();
    final raw = await _rpc(
      'request_employee_resource_basic_change61',
      {
        'p_company_id': companyId,
        'p_worker_id': expected['id'],
        'p_expected_snapshot': expected['_snapshot'],
        'p_values': changes,
        'p_operation_id': operation,
      },
      write: true,
      expectedSession: operationSession,
    );
    _receipt(raw, workerId: expected['id'] as String, operationId: operation);
    final result = (raw as Map)['result'];
    if (result is! Map ||
        !const {'saved', 'pending', 'unchanged'}.contains(result['status']) ||
        (result['status'] == 'pending' &&
            (result['requires_approval'] != true ||
                result['saved_directly'] != false ||
                !EmployeeResourceCardSnapshot.uuid(result['request_id'])))) {
      _needsReload = true;
      throw const EmployeeResourceOutcomeUnconfirmed();
    }
    return result['status'] as String;
  }

  Future<void> _saveRecord({
    required String kind,
    required String workerId,
    required String id,
    required String referenceId,
    required Map<String, dynamic>? expected,
    required Map<String, dynamic> changes,
    String? leaseId,
  }) async {
    final operationSession = sessionKey;
    final before = await _edit(workerId);
    if (before.selfWorkerId == workerId ||
        !before.workers.any(
          (w) => w['id'] == workerId && w['status'] == 'active',
        ) ||
        (expected != null && expected['can_edit'] != true)) {
      throw StateError('本人用の申請・訂正手続きから登録してください。');
    }
    final references = kind == 'qualification'
        ? before.qualificationMasters
        : before.requirements;
    if (!references.any((r) => r['id'] == referenceId)) {
      throw StateError('書類を再読み込みしてください。');
    }
    final rows = kind == 'qualification'
        ? before.qualifications
        : before.documents;
    final current = rows.where((r) => r['id'] == id).toList();
    if ((expected == null && current.isNotEmpty) ||
        (expected != null &&
            (current.length != 1 || !same(current.single, expected)))) {
      throw StateError('保存済みの内容を再読み込みして確認してください。');
    }
    final operation = _resourceOperationId();
    final raw = await _rpc(
      'save_employee_resource_record61',
      {
        'p_company_id': companyId,
        'p_worker_id': workerId,
        'p_kind': kind,
        'p_reference_id': referenceId,
        'p_target_id': id,
        'p_expected_snapshot': expected?['_snapshot'],
        'p_values': changes,
        'p_operation_id': operation,
        'p_lease_id': leaseId,
      },
      write: true,
      expectedSession: operationSession,
    );
    _receipt(raw, workerId: workerId, operationId: operation);
    final record = (raw as Map)['record'];
    if (raw['kind'] != kind ||
        record is! Map ||
        record['id'] != id ||
        record['company_id'] != companyId ||
        record['worker_id'] != workerId ||
        record[kind == 'qualification'
                ? 'qualification_master_id'
                : 'requirement_id'] !=
            referenceId ||
        !_matchesChanges(record, changes) ||
        (leaseId == null && !_attachmentsKept(expected, record))) {
      _needsReload = true;
      throw const EmployeeResourceOutcomeUnconfirmed();
    }
  }

  Future<void> saveQualification({
    required String workerId,
    required String id,
    required String masterId,
    required Map<String, dynamic>? expected,
    required Map<String, dynamic> changes,
  }) async {
    _changes(changes, {
      'certificate_number',
      'issued_at',
      'expires_at',
      'issuer',
    });
    await _saveRecord(
      kind: 'qualification',
      workerId: workerId,
      id: id,
      referenceId: masterId,
      expected: expected,
      changes: changes,
    );
  }

  Future<void> saveDocument({
    required String workerId,
    required String id,
    required String requirementId,
    required Map<String, dynamic>? expected,
    required Map<String, dynamic> changes,
  }) async {
    _changes(changes, {'status', 'expires_at'});
    if (expected?['original_verified'] == true ||
        expected?['status'] == 'verified' ||
        expected?['license_not_held'] == true) {
      throw StateError('確認済み書類の変更は、既存の訂正手続きから申請してください。');
    }
    await _saveRecord(
      kind: 'document',
      workerId: workerId,
      id: id,
      referenceId: requirementId,
      expected: expected,
      changes: changes,
    );
  }

  Future<List<Map<String, dynamic>>> publicationOptions() async {
    if (!(await read()).administrator) throw StateError('管理者のみ設定できます。');
    final raw = await _rpc('employee_resource_publication_options61', {
      'p_company_id': companyId,
    });
    _receipt(raw);
    if (raw is! Map || raw['options'] is! List) {
      throw const FormatException('Invalid publication options');
    }
    return (raw['options'] as List).map((r) {
      if (r is! Map ||
          !EmployeeResourceCardSnapshot.uuid(r['id']) ||
          r['name'] is! String ||
          !const {'qualification', 'document'}.contains(r['kind']) ||
          r['effective_published'] is! bool ||
          (r['_visibility_snapshot'] != null &&
              r['_visibility_snapshot'] is! Map)) {
        throw const FormatException('Invalid publication option');
      }
      return Map<String, dynamic>.from(r);
    }).toList();
  }

  Future<void> publish(Map<String, dynamic> expected, bool published) async {
    final operationSession = sessionKey;
    if (!(await read()).administrator) throw StateError('管理者のみ設定できます。');
    final raw = await _rpc(
      'set_employee_resource_visibility61',
      {
        'p_company_id': companyId,
        'p_kind': expected['kind'],
        'p_reference_id': expected['id'],
        'p_visible': published,
        'p_expected_snapshot': expected['_visibility_snapshot'],
      },
      write: true,
      expectedSession: operationSession,
    );
    _receipt(raw);
    if (raw is! Map ||
        raw['settings'] is! List ||
        !(raw['settings'] as List).any(
          (r) =>
              r is Map &&
              r['company_id'] == companyId &&
              r['kind'] == expected['kind'] &&
              r['reference_id'] == expected['id'] &&
              r['delegate_visible'] == published,
        )) {
      _needsReload = true;
      throw const EmployeeResourceOutcomeUnconfirmed();
    }
  }

  static List<String> paths(Map<String, dynamic> row) {
    final result = <String>{};
    for (final key in ['attachment_path', 'attachment_back_path']) {
      if (row[key] is String && (row[key] as String).isNotEmpty) {
        result.add(row[key]);
      }
    }
    for (final key in ['attachment_paths', 'attachment_extra_paths']) {
      if (row[key] is List) result.addAll((row[key] as List).cast<String>());
    }
    return result.toList();
  }

  Future<void> verifyFile(
    String kind,
    Map<String, dynamic> expected,
    String path,
  ) async {
    final fresh = await read();
    final rows = kind == 'qualification'
        ? fresh.qualifications
        : fresh.documents;
    final matches = rows.where((r) => r['id'] == expected['id']).toList();
    if (matches.length != 1 ||
        !same(matches.single, expected) ||
        !paths(matches.single).contains(path)) {
      throw StateError('書類が変更されました。再読み込みしてください。');
    }
  }

  Future<Uint8List> download(
    String kind,
    Map<String, dynamic> expected,
    String path,
  ) async {
    final key = sessionKey;
    await verifyFile(kind, expected, path);
    final bytes = await client.storage
        .from(
          kind == 'qualification'
              ? 'qualification-certificates'
              : 'worker-documents',
        )
        .download(
          path,
          cacheNonce: DateTime.now().microsecondsSinceEpoch.toString(),
        );
    if (sessionKey != key) throw StateError('会社またはログイン情報が変更されました。');
    await verifyFile(kind, expected, path);
    _requireSession(key);
    return bytes;
  }

  bool _qualificationAppendBusy142 = false;
  _QualificationPhotoAppend142? _qualificationPending142;
  bool get hasPendingQualificationPhoto142 => _qualificationPending142 != null;

  Future<void> closeQualificationAppend142() async {
    final pending = _qualificationPending142;
    if (pending != null) await pending.scope.close();
  }

  /// Add one immutable photo through the existing resource61 lease/CAS contract.
  /// Never delegates to the legacy direct certificate UPDATE methods.
  Future<void> uploadQualificationPhoto142(
    Map<String, dynamic> expected,
    Uint8List bytes,
    String mime, {
    bool Function()? isCurrent,
  }) async {
    if (_qualificationAppendBusy142 ||
        hasPendingQualificationPhoto142 ||
        _needsReload) {
      throw const EmployeeResourceOutcomeUnconfirmed();
    }
    final extension = _qualificationPhotoExtension142(bytes, mime);
    final frozen = Map<String, dynamic>.from(
      jsonDecode(jsonEncode(expected)) as Map,
    );
    final immutableBytes = Uint8List.fromList(bytes);
    final scope = ProfileImageUploadScope141(client, isCurrent: isCurrent);
    _qualificationAppendBusy142 = true;
    try {
      await scope.ready();
      final before = await _edit(frozen['worker_id'] as String);
      await scope.check();
      final current = before.qualifications
          .where((q) => q['id'] == frozen['id'])
          .toList();
      if (before.selfWorkerId == frozen['worker_id'] ||
          frozen['can_edit'] != true ||
          !before.workers.any(
            (w) => w['id'] == frozen['worker_id'] && w['status'] == 'active',
          ) ||
          current.length != 1 ||
          !same(current.single, frozen) ||
          !before.qualificationMasters.any(
            (m) =>
                m['id'] == frozen['qualification_master_id'] &&
                m['is_active'] == true,
          )) {
        throw StateError('資格の対象・権限・保存済みの内容を再確認してください。');
      }
      final raw = await _qualificationRpc142(
        scope,
        'prepare_employee_resource_upload61',
        {
          'p_company_id': companyId,
          'p_worker_id': frozen['worker_id'],
          'p_kind': 'qualification',
          'p_reference_id': frozen['qualification_master_id'],
          'p_target_id': frozen['id'],
          'p_extension': extension,
        },
      );
      _receipt(raw, workerId: frozen['worker_id'] as String);
      final lease = raw as Map;
      final path = lease['path'];
      final expiry = DateTime.tryParse(lease['expires_at']?.toString() ?? '');
      final prefix =
          '$companyId/${frozen['worker_id']}/${frozen['id']}/${lease['lease_id']}/';
      if (!EmployeeResourceCardSnapshot.uuid(lease['lease_id']) ||
          lease['kind'] != 'qualification' ||
          lease['target_id'] != frozen['id'] ||
          lease['reference_id'] != frozen['qualification_master_id'] ||
          lease['bucket'] != 'qualification-certificates' ||
          path is! String ||
          !RegExp(
            '^${RegExp.escape(prefix)}[0-9a-fA-F-]{36}\\.${RegExp.escape(extension)}\$',
          ).hasMatch(path) ||
          !EmployeeResourceCardSnapshot._path(
            path,
            companyId,
            frozen['worker_id'],
          ) ||
          expiry == null ||
          !expiry.isAfter(DateTime.now())) {
        _needsReload = true;
        throw const EmployeeResourceOutcomeUnconfirmed();
      }
      final pending = _QualificationPhotoAppend142(
        scope: scope,
        expected: frozen,
        leaseId: lease['lease_id'] as String,
        path: path,
        operationId: _resourceOperationId(),
        digest: sha256.convert(immutableBytes).toString(),
        length: immutableBytes.length,
      );
      _qualificationPending142 = pending;
      await scope.check();
      await scope
          .bucket('qualification-certificates')
          .uploadBinary(
            path,
            immutableBytes,
            fileOptions: FileOptions(contentType: mime, upsert: false),
          );
      await scope.check();
      pending.uploadConfirmed = true;
      await _commitQualificationPhoto142(pending);
    } catch (_) {
      if (_qualificationPending142 != null) {
        _needsReload = true;
        throw const EmployeeResourceOutcomeUnconfirmed();
      }
      rethrow;
    } finally {
      _qualificationAppendBusy142 = false;
      if (_qualificationPending142 == null) await scope.close();
    }
  }

  /// Explicit recovery never uploads again or invents another operation UUID.
  /// A lost upload ACK is verified by reading the same immutable object first.
  Future<void> resumeQualificationPhoto142() async {
    final pending = _qualificationPending142;
    if (pending == null || _qualificationAppendBusy142) {
      throw const EmployeeResourceOutcomeUnconfirmed();
    }
    _qualificationAppendBusy142 = true;
    try {
      await pending.scope.check();
      if (!pending.uploadConfirmed) {
        final stored = await pending.scope
            .bucket('qualification-certificates')
            .download(pending.path);
        await pending.scope.check();
        if (stored.length != pending.length ||
            sha256.convert(stored).toString() != pending.digest) {
          throw const EmployeeResourceOutcomeUnconfirmed();
        }
        pending.uploadConfirmed = true;
      }
      await _commitQualificationPhoto142(pending);
    } catch (_) {
      _needsReload = true;
      throw const EmployeeResourceOutcomeUnconfirmed();
    } finally {
      _qualificationAppendBusy142 = false;
    }
  }

  Future<Object?> _qualificationRpc142(
    ProfileImageUploadScope141 scope,
    String name,
    Map<String, dynamic> body,
  ) async {
    await scope.check();
    final raw = await client
        .rpc(name, params: body)
        .setHeader('Authorization', scope.authorization);
    await scope.check();
    return raw;
  }

  Future<void> _commitQualificationPhoto142(
    _QualificationPhotoAppend142 pending,
  ) async {
    final old = pending.expected;
    final raw = await _qualificationRpc142(
      pending.scope,
      'save_employee_resource_record61',
      {
        'p_company_id': companyId,
        'p_worker_id': old['worker_id'],
        'p_kind': 'qualification',
        'p_reference_id': old['qualification_master_id'],
        'p_target_id': old['id'],
        'p_expected_snapshot': old['_snapshot'],
        'p_values': <String, dynamic>{},
        'p_operation_id': pending.operationId,
        'p_lease_id': pending.leaseId,
      },
    );
    _receipt(
      raw,
      workerId: old['worker_id'] as String,
      operationId: pending.operationId,
    );
    final record = (raw as Map)['record'];
    final snapshot = old['_snapshot'];
    if (raw['kind'] != 'qualification' ||
        record is! Map ||
        snapshot is! Map ||
        record.length != snapshot.length ||
        !snapshot.keys.every(record.containsKey) ||
        snapshot.keys
            .where(
              (k) => !const {
                'attachment_path',
                'attachment_extra_paths',
                'updated_at',
              }.contains(k),
            )
            .any((k) => !same(snapshot[k], record[k])) ||
        DateTime.tryParse(record['updated_at']?.toString() ?? '') == null ||
        record['attachment_path'] !=
            (snapshot['attachment_path'] ?? pending.path) ||
        !same(record['attachment_extra_paths'], [
          ...(snapshot['attachment_extra_paths'] as List),
          if (snapshot['attachment_path'] != null) pending.path,
        ])) {
      _needsReload = true;
      throw const EmployeeResourceOutcomeUnconfirmed();
    }
    _qualificationPending142 = null;
    _needsReload = false;
    await pending.scope.close();
  }

  static String _qualificationPhotoExtension142(Uint8List bytes, String mime) {
    if (bytes.isEmpty || bytes.length > 10485760) {
      throw StateError('10MB以内の写真またはPDFを選択してください。');
    }
    const formats = {
      'image/jpeg': 'jpg',
      'image/png': 'png',
      'application/pdf': 'pdf',
      'image/heic': 'heic',
      'image/heif': 'heif',
    };
    final extension = formats[mime];
    if (extension == null) throw StateError('写真またはPDFを選択してください。');
    if (mime == 'application/pdf') {
      if (bytes.length < 5 || String.fromCharCodes(bytes.take(5)) != '%PDF-') {
        throw StateError('ファイル形式を確認してください。');
      }
    } else if (AvatarUploadFormat.inspect(bytes).mime != mime) {
      throw StateError('ファイル形式を確認してください。');
    }
    return extension;
  }

  Future<void> upload(
    Map<String, dynamic> expected,
    Uint8List bytes,
    String mime,
  ) async {
    final operationSession = sessionKey;
    await _edit(expected['worker_id'] as String);
    const extensions = {
      'image/jpeg': 'jpg',
      'image/png': 'png',
      'application/pdf': 'pdf',
      'image/heic': 'heic',
      'image/heif': 'heif',
    };
    if (expected['can_edit'] != true ||
        expected['original_verified'] == true ||
        expected['status'] == 'verified' ||
        expected['license_not_held'] == true ||
        bytes.isEmpty ||
        bytes.length > 10485760 ||
        !extensions.containsKey(mime)) {
      throw StateError('この書類へ写真を登録できません。');
    }
    final raw = await _rpc(
      'prepare_employee_resource_upload61',
      {
        'p_company_id': companyId,
        'p_worker_id': expected['worker_id'],
        'p_kind': 'document',
        'p_reference_id': expected['requirement_id'],
        'p_target_id': expected['id'],
        'p_extension': extensions[mime],
      },
      write: true,
      expectedSession: operationSession,
    );
    _receipt(raw, workerId: expected['worker_id'] as String);
    final lease = raw as Map;
    final path = lease['path'];
    final expiry = DateTime.tryParse(lease['expires_at']?.toString() ?? '');
    if (!EmployeeResourceCardSnapshot.uuid(lease['lease_id']) ||
        lease['kind'] != 'document' ||
        lease['target_id'] != expected['id'] ||
        lease['reference_id'] != expected['requirement_id'] ||
        lease['bucket'] != 'worker-documents' ||
        path is! String ||
        !path.startsWith(
          '$companyId/${expected['worker_id']}/${expected['requirement_id']}/${lease['lease_id']}/',
        ) ||
        !EmployeeResourceCardSnapshot._path(
          path,
          companyId,
          expected['worker_id'],
        ) ||
        expiry == null ||
        !expiry.isAfter(DateTime.now())) {
      _needsReload = true;
      throw const EmployeeResourceOutcomeUnconfirmed();
    }
    try {
      await client.storage
          .from('worker-documents')
          .uploadBinary(
            path,
            bytes,
            fileOptions: FileOptions(contentType: mime, upsert: false),
          );
      _requireSession(operationSession);
      await _saveRecord(
        kind: 'document',
        workerId: expected['worker_id'] as String,
        id: expected['id'] as String,
        referenceId: expected['requirement_id'] as String,
        expected: expected,
        changes: const {},
        leaseId: lease['lease_id'] as String,
      );
    } catch (_) {
      _needsReload = true;
      throw const EmployeeResourceOutcomeUnconfirmed();
    }
  }
}

/// An uncertain mutation must be reconciled by a fresh server read, never retried.
class EmployeeResourceOutcomeUnconfirmed implements Exception {
  const EmployeeResourceOutcomeUnconfirmed();
}

class _QualificationPhotoAppend142 {
  _QualificationPhotoAppend142({
    required this.scope,
    required this.expected,
    required this.leaseId,
    required this.path,
    required this.operationId,
    required this.digest,
    required this.length,
  });
  final ProfileImageUploadScope141 scope;
  final Map<String, dynamic> expected;
  final String leaseId, path, operationId, digest;
  final int length;
  bool uploadConfirmed = false;
}
