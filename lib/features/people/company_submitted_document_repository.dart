import '../../domain/company_document_contact.dart';
// ignore_for_file: prefer_interpolation_to_compose_strings

import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../data/authenticated_storage_download.dart';
import '../../data/supabase_backend.dart';

class CompanySubmittedDocumentRepository {
  CompanySubmittedDocumentRepository._(
    this._client,
    this.companyId,
    this.rlsContract61,
  );

  CompanySubmittedDocumentRepository.forTesting(
    this._client, {
    this.companyId,
    this.rlsContract61 = false,
  });

  final SupabaseClient _client;
  final String? companyId;
  final bool rlsContract61;
  bool _rlsCanEdit = false;
  final Map<String, Map<String, dynamic>> _snapshots = {};
  String? _workspaceSession;
  static const bucket = 'company-required-documents';
  bool _supportsPhotoSets = true;
  bool get supportsPhotoSets => _supportsPhotoSets;
  static const _allFields =
      'id, name, scope, upstream_name, is_active, expiry_required, expires_at, attachment_path, attachment_paths, notes, status, original_verified, created_at, updated_at';
  String get _fields => _supportsPhotoSets
      ? _allFields
      : _allFields.replaceAll('attachment_paths, ', '');

  static CompanySubmittedDocumentRepository? maybeCreate({
    String? companyId,
    bool rlsContract61 = false,
  }) {
    if (!SupabaseBackend.isInitialized) return null;
    final client = SupabaseBackend.client;
    if (client.auth.currentUser == null) return null;
    return CompanySubmittedDocumentRepository._(
      client,
      companyId,
      rlsContract61,
    );
  }

  String _session() {
    final value = _client.auth.currentSession;
    if (value == null) throw StateError('SKOへのログインが必要です。');
    return '${value.user.id}:${value.accessToken}';
  }

  Future<Map<String, dynamic>> loadWorkspace() async {
    if (rlsContract61) return _loadRlsWorkspace61();
    final cid = companyId;
    if (cid == null) throw StateError('会社情報が見つかりません。');
    final session = _session();
    final token = _client.auth.currentSession!.accessToken;
    final raw = await _client
        .rpc('company_document_card_workspace', params: {'p_company_id': cid})
        .setHeader('Authorization', 'Bearer $token');
    if (_session() != session) {
      _snapshots.clear();
      throw StateError('ログイン状態が変わりました。画面を開き直してください。');
    }
    if (raw is! Map ||
        raw['contract_version'] != 2 ||
        raw['company_id'] != cid ||
        raw['actor_id'] != _client.auth.currentUser?.id ||
        !['owner', 'admin', 'manager', 'viewer'].contains(raw['role']) ||
        !['read', 'edit'].contains(raw['access']) ||
        raw['can_edit_documents'] != (raw['access'] == 'edit') ||
        raw['company'] is! Map ||
        raw['documents'] is! List) {
      throw StateError('会社データの権限を確認できません。');
    }
    final admin = ['owner', 'admin'].contains(raw['role']);
    if (raw['can_edit_company'] != admin ||
        raw['bank_visible'] != admin ||
        raw['can_send'] != admin) {
      throw StateError('会社データの権限を確認できません。');
    }
    final documents = <String, Map<String, dynamic>>{};
    for (final row in raw['documents'] as List) {
      if (row is! Map ||
          row['id'] is! String ||
          row['updated_at'] is! String ||
          documents.containsKey(row['id'])) {
        throw StateError('書類情報を確認できません。');
      }
      documents[row['id'] as String] = Map<String, dynamic>.from(row);
    }
    _snapshots
      ..clear()
      ..addAll(documents);
    _workspaceSession = session;
    _supportsPhotoSets = true;
    return Map<String, dynamic>.from(raw);
  }

  Future<Map<String, dynamic>> _writeScoped(
    String operation, {
    String? id,
    required Map<String, dynamic> values,
  }) async {
    if (rlsContract61) return _writeRls61(operation, id: id, values: values);
    final session = _session();
    if (_workspaceSession != session ||
        (id != null && !_snapshots.containsKey(id))) {
      throw StateError('会社データを再読み込みしてください。');
    }
    final expected = id == null ? null : _snapshots[id]!['updated_at'];
    // An unknown save outcome must be reconciled by a read before another save.
    _workspaceSession = null;
    final raw = await _client
        .rpc(
          'write_company_document_card',
          params: {
            'p_company_id': companyId,
            'p_document_id': id,
            'p_operation': operation,
            'p_expected_updated_at': expected,
            'p_values': values,
          },
        )
        .setHeader(
          'Authorization',
          'Bearer ${_client.auth.currentSession!.accessToken}',
        );
    if (_session() != session) throw StateError('ログイン状態が変わりました。画面を開き直してください。');
    if (raw is! Map ||
        raw['contract_version'] != 2 ||
        raw['company_id'] != companyId ||
        raw['document'] is! Map) {
      throw StateError('保存結果を確認できません。再読み込みしてください。');
    }
    final document = Map<String, dynamic>.from(raw['document'] as Map);
    if (document['id'] is! String ||
        document['updated_at'] is! String ||
        (id != null && document['id'] != id)) {
      throw StateError('保存結果を確認できません。再読み込みしてください。');
    }
    _snapshots[document['id'] as String] = document;
    _workspaceSession = session;
    return document;
  }

  Future<Map<String, dynamic>> _loadRlsWorkspace61() async {
    final cid = companyId;
    if (cid == null) throw StateError('会社情報が見つかりません。');
    final session = _session();
    final actor = _client.auth.currentUser!.id;
    final token = _client.auth.currentSession!.accessToken;
    _workspaceSession = null;
    _rlsCanEdit = false;
    _snapshots.clear();
    void current() {
      if (_session() != session) {
        throw StateError('ログイン状態が変わりました。画面を開き直してください。');
      }
    }

    Future<Map<String, dynamic>> profile() async {
      final raw = await _client
          .rpc(
            'company_document_public_profile61',
            params: {'p_company_id': cid},
          )
          .setHeader('Authorization', 'Bearer $token');
      current();
      if (raw is! List || raw.length != 1 || raw.single is! Map) {
        throw StateError('会社データの権限を確認できません。');
      }
      final value = Map<String, dynamic>.from(raw.single as Map);
      if (value['company_id'] != cid ||
          value['actor_id'] != actor ||
          !['read', 'edit'].contains(value['access'])) {
        throw StateError('会社データの権限を確認できません。');
      }
      return value;
    }

    await profile();
    final members = await _client
        .from('company_members')
        .select('company_id,role')
        .eq('company_id', cid)
        .eq('user_id', actor)
        .isFilter('employment_ended_at', null)
        .limit(2)
        .setHeader('Authorization', 'Bearer $token');
    current();
    if (members.length != 1 ||
        members.single['company_id'] != cid ||
        !['manager', 'viewer'].contains(members.single['role'])) {
      throw StateError('会社データの権限を確認できません。');
    }
    final rows = await _client
        .from('company_required_documents')
        .select('company_id,$_allFields')
        .eq('company_id', cid)
        .eq('is_active', true)
        .order('name')
        .order('id')
        .setHeader('Authorization', 'Bearer $token');
    current();
    // A revoked read must not populate the editor after its rows arrive.
    final p = await profile();
    final documents = <String, Map<String, dynamic>>{};
    for (final row in rows) {
      final id = row['id'];
      if (row['company_id'] != cid ||
          row['is_active'] != true ||
          id is! String ||
          documents.containsKey(id) ||
          row['updated_at'] is! String ||
          DateTime.tryParse(row['updated_at'] as String) == null) {
        throw StateError('書類情報を確認できません。');
      }
      documents[id] = Map<String, dynamic>.from(row)..remove('company_id');
    }
    current();
    _snapshots.addAll(documents);
    _workspaceSession = session;
    _rlsCanEdit = p['access'] == 'edit';
    _supportsPhotoSets = true;
    return {
      'contract_version': 2,
      'company_id': cid,
      'actor_id': actor,
      'role': members.single['role'],
      'access': p['access'],
      'can_edit_documents': _rlsCanEdit,
      'can_edit_company': false,
      'bank_visible': false,
      'can_send': false,
      'company': {
        'name': p['company_name'] ?? '',
        'address': p['address'] ?? '',
        'postal_code': p['postal_code'] ?? '',
        'phone': p['phone'] ?? '',
        'fax': p['fax'] ?? '',
        'email': p['email'] ?? '',
        'corporate_number': p['corporate_number'] ?? '',
        'invoice_registration_number': p['invoice_registration_number'] ?? '',
        'bank_name': '',
        'bank_branch': '',
        'bank_account_number': '',
        'bank_account_holder': '',
      },
      'documents': documents.values.toList(growable: false),
    };
  }

  Future<Map<String, dynamic>> _writeRls61(
    String operation, {
    String? id,
    required Map<String, dynamic> values,
  }) async {
    final session = _session();
    if (!_rlsCanEdit ||
        _workspaceSession != session ||
        companyId == null ||
        (id != null && !_snapshots.containsKey(id))) {
      throw StateError('会社データを再読み込みしてください。');
    }
    final token = _client.auth.currentSession!.accessToken;
    final expected = id == null ? null : _snapshots[id]!['updated_at'];
    final Map<String, dynamic> data;
    switch (operation) {
      case 'create':
      case 'metadata':
        data = {
          'name': values['name'],
          'notes': values['notes'],
          'expires_at': values['expires_at'],
          'expiry_required': values['expires_at'] != null,
          if (operation == 'create') ...{
            'company_id': companyId,
            'scope': 'upstream',
            'upstream_name': '',
            'is_active': true,
            'status': 'missing',
            'original_verified': false,
            'attachment_path': null,
            'attachment_paths': <String>[],
          },
        };
        break;
      case 'photos':
        final paths = List<String>.from(values['attachment_paths'] as List);
        data = {
          'attachment_paths': paths,
          'attachment_path': paths.isEmpty ? null : paths.first,
        };
        break;
      case 'archive':
        data = {'is_active': false};
        break;
      default:
        throw StateError('書類情報を確認できません。');
    }
    if ((operation == 'create') != (id == null)) {
      throw StateError('会社データを再読み込みしてください。');
    }
    // Never retry a write after an unknown response or switch transports.
    _workspaceSession = null;
    final List<Map<String, dynamic>> rows;
    if (operation == 'create') {
      rows = await _client
          .from('company_required_documents')
          .insert(data)
          .select('company_id,$_allFields')
          .setHeader('Authorization', 'Bearer $token');
    } else {
      rows = await _client
          .from('company_required_documents')
          .update(data)
          .eq('company_id', companyId!)
          .eq('id', id!)
          .eq('updated_at', expected)
          .select('company_id,$_allFields')
          .setHeader('X-SKO-Document-Version', expected as String)
          .setHeader('Authorization', 'Bearer $token');
    }
    if (_session() != session) {
      throw StateError('ログイン状態が変わりました。画面を開き直してください。');
    }
    if (rows.length != 1 ||
        rows.single['company_id'] != companyId ||
        rows.single['id'] is! String ||
        (id != null && rows.single['id'] != id) ||
        rows.single['updated_at'] is! String ||
        DateTime.tryParse(rows.single['updated_at'] as String) == null) {
      throw StateError('保存結果を確認できません。再読み込みしてください。');
    }
    final document = Map<String, dynamic>.from(rows.single)
      ..remove('company_id');
    _snapshots[document['id'] as String] = document;
    _workspaceSession = session;
    return document;
  }

  Future<({String companyId, String role})> membership() async {
    final user = _client.auth.currentUser;
    if (user == null) throw StateError('SKOへのログインが必要です。');
    final rows = await _client
        .from('company_members')
        .select('company_id, role')
        .eq('user_id', user.id)
        .limit(1);
    if (rows.isEmpty) throw StateError('会社情報が見つかりません。');
    return (
      companyId: rows.first['company_id'] as String,
      role: rows.first['role']?.toString() ?? 'viewer',
    );
  }

  Future<void> requireAdmin() async {
    final value = await membership();
    if (value.role != 'owner' && value.role != 'admin') {
      throw StateError('会社提出書類は管理者のみ操作できます。');
    }
  }

  Future<Map<String, dynamic>> loadCompanyData() async {
    await requireAdmin();
    final value = await _client.rpc('company_data_state');
    if (value is! Map) {
      throw StateError('会社データを読み込めませんでした。');
    }
    return Map<String, dynamic>.from(value);
  }

  Future<bool> loadCompanySealEnabled() async {
    await requireAdmin();
    final value = await _client.rpc('company_seal_settings');
    if (value is! Map || value['company_seal_enabled'] is! bool) {
      throw StateError('会社角印の設定を読み込めませんでした。');
    }
    return value['company_seal_enabled'] as bool;
  }

  Future<bool> saveCompanySealEnabled(bool enabled) async {
    await requireAdmin();
    final value = await _client.rpc(
      'save_company_seal_settings',
      params: {'p_enabled': enabled},
    );
    if (value is! Map || value['company_seal_enabled'] is! bool) {
      throw StateError('会社角印の設定を保存できませんでした。');
    }
    return value['company_seal_enabled'] as bool;
  }

  Future<void> saveCompanyData({
    List<CompanyDocumentContact> documentContacts = const [],
    required String name,
    required String address,
    required String corporateNumber,
    required String phone,
    required String fax,
    required String email,
    required String bankName,
    required String bankBranch,
    required String bankAccountNumber,
    required String bankAccountHolder,
  }) async {
    await requireAdmin();
    await _client.rpc(
      'save_company_data76',
      params: {
        'p_document_contacts': documentContacts.map((e) => e.toJson()).toList(),
        'p_name': name.trim(),
        'p_address': address.trim(),
        'p_corporate_number': corporateNumber.trim(),
        'p_phone': phone.trim(),
        'p_fax': fax.trim(),
        'p_email': email.trim(),
        'p_bank_name': bankName.trim(),
        'p_bank_branch': bankBranch.trim(),
        'p_bank_account_number': bankAccountNumber.trim(),
        'p_bank_account_holder': bankAccountHolder.trim(),
      },
    );
  }

  Future<bool> companyChangeNoticeEnabled() async {
    final raw = await _client.rpc('company_profile_review_workspace');
    return raw is Map && raw['enabled'] == true;
  }

  Future<List<Map<String, dynamic>>> listDocuments() async {
    final value = await membership();
    try {
      final rows = await _client
          .from('company_required_documents')
          .select(_allFields)
          .eq('company_id', value.companyId)
          .eq('is_active', true)
          .order('name');
      _supportsPhotoSets = true;
      return List<Map<String, dynamic>>.from(rows);
    } on PostgrestException catch (error) {
      final missingPhotoColumn =
          (error.code == '42703' || error.code == 'PGRST204') &&
          '${error.message} ${error.details}'.contains('attachment_paths');
      if (!missingPhotoColumn) rethrow;
      _supportsPhotoSets = false;
      final rows = await _client
          .from('company_required_documents')
          .select(_fields)
          .eq('company_id', value.companyId)
          .eq('is_active', true)
          .order('name');
      return List<Map<String, dynamic>>.from(rows);
    }
  }

  Future<Map<String, dynamic>> createDocument({
    required String name,
    DateTime? expiresAt,
    String notes = '',
  }) async {
    if (companyId != null) {
      return _writeScoped(
        'create',
        values: {
          'name': name.trim(),
          'notes': notes.trim(),
          'expires_at': _date(expiresAt),
        },
      );
    }
    await requireAdmin();
    final value = await membership();
    final inserted = await _client
        .from('company_required_documents')
        .insert({
          'company_id': value.companyId,
          'name': name.trim(),
          'scope': 'upstream',
          'upstream_name': '',
          'is_active': true,
          'expiry_required': expiresAt != null,
          'expires_at': _date(expiresAt),
          'notes': notes.trim(),
          'status': 'missing',
          'original_verified': false,
        })
        .select(_fields)
        .single();
    return Map<String, dynamic>.from(inserted);
  }

  Future<Map<String, dynamic>> updateMetadata({
    required String id,
    required String name,
    DateTime? expiresAt,
    String notes = '',
  }) async {
    if (companyId != null) {
      return _writeScoped(
        'metadata',
        id: id,
        values: {
          'name': name.trim(),
          'notes': notes.trim(),
          'expires_at': _date(expiresAt),
        },
      );
    }
    await requireAdmin();
    final value = await membership();
    final updated = await _client
        .from('company_required_documents')
        .update({
          'name': name.trim(),
          'expiry_required': expiresAt != null,
          'expires_at': _date(expiresAt),
          'notes': notes.trim(),
        })
        .eq('company_id', value.companyId)
        .eq('id', id)
        .select(_fields)
        .single();
    return Map<String, dynamic>.from(updated);
  }

  Future<Map<String, dynamic>> upload({
    required String id,
    required Uint8List bytes,
    required String filename,
    required String contentType,
  }) async {
    return savePhotos(
      id: id,
      retainedPaths: const [],
      legacySingleReplacement: true,
      files: [(bytes: bytes, filename: filename, contentType: contentType)],
    );
  }

  static List<String> attachmentPaths(Map<String, dynamic> row) {
    final values = row['attachment_paths'];
    if (values is List && values.isNotEmpty) {
      return values
          .map((v) => v.toString())
          .where((v) => v.isNotEmpty)
          .toList();
    }
    final legacy = row['attachment_path']?.toString() ?? '';
    return legacy.isEmpty ? [] : [legacy];
  }

  Future<Map<String, dynamic>> savePhotos({
    required String id,
    required List<String> retainedPaths,
    List<String>? expectedPaths,
    List<int>? insertionIndices,
    bool legacySingleReplacement = false,
    required List<({Uint8List bytes, String filename, String contentType})>
    files,
  }) async {
    if (!_supportsPhotoSets &&
        (!legacySingleReplacement ||
            files.length != 1 ||
            retainedPaths.isNotEmpty)) {
      throw StateError('複数写真の保存機能は準備中です。登録済み書類は引き続き確認できます。');
    }
    final scoped = companyId != null;
    final session = _session();
    if (scoped && rlsContract61 && !_rlsCanEdit) {
      throw StateError('会社データを再読み込みしてください。');
    }
    if (scoped &&
        (_workspaceSession != session || !_snapshots.containsKey(id))) {
      throw StateError('会社データを再読み込みしてください。');
    }
    if (!scoped) await requireAdmin();
    final cid = companyId ?? (await membership()).companyId;
    final current = scoped
        ? _snapshots[id]!
        : await _client
              .from('company_required_documents')
              .select(
                _supportsPhotoSets
                    ? 'attachment_path, attachment_paths, updated_at'
                    : 'attachment_path, updated_at',
              )
              .eq('company_id', cid)
              .eq('id', id)
              .single();
    final oldPaths = attachmentPaths(current);
    if (expectedPaths != null &&
        (expectedPaths.length != oldPaths.length ||
            List.generate(
              oldPaths.length,
              (i) => oldPaths[i] == expectedPaths[i],
            ).contains(false))) {
      throw StateError('他の操作で写真が変更されました。再読み込みしてください。');
    }
    if (retainedPaths.any((path) => !oldPaths.contains(path)) ||
        retainedPaths.toSet().length != retainedPaths.length) {
      throw StateError('登録済み写真を確認できません。再読み込みしてください。');
    }
    if (insertionIndices != null &&
        (insertionIndices.length != files.length ||
            List.generate(
              files.length,
              (i) =>
                  insertionIndices[i] >= 0 &&
                  insertionIndices[i] <= retainedPaths.length + i &&
                  (i == 0 || insertionIndices[i] > insertionIndices[i - 1]),
            ).contains(false))) {
      throw StateError('写真の順序を確認できません。');
    }
    final paths = [...retainedPaths];
    for (var i = 0; i < files.length; i++) {
      final file = files[i];
      if (file.bytes.isEmpty) throw StateError('空の写真は保存できません。');
      final safeName = file.filename.replaceAll(
        RegExp(r'[^A-Za-z0-9._-]'),
        '_',
      );
      final path =
          '$cid/$id/${DateTime.now().microsecondsSinceEpoch}_${i}_$safeName';
      if (_session() != session) {
        throw StateError('ログイン状態が変わりました。画面を開き直してください。');
      }
      await _client.storage
          .from(bucket)
          .uploadBinary(
            path,
            file.bytes,
            fileOptions: FileOptions(
              contentType: file.contentType,
              upsert: false,
            ),
          );
      paths.insert(insertionIndices?[i] ?? paths.length, path);
    }
    if (_session() != session) throw StateError('ログイン状態が変わりました。画面を開き直してください。');
    if (scoped) {
      return _writeScoped(
        'photos',
        id: id,
        values: {'attachment_paths': paths},
      );
    }
    // Compare-and-set prevents a stale editor from replacing another saved set.
    var query = _client
        .from('company_required_documents')
        .update({
          'attachment_path': paths.isEmpty ? null : paths.first,
          if (_supportsPhotoSets) 'attachment_paths': paths,
          'updated_at': DateTime.now().toUtc().toIso8601String(),
          'status': paths.isEmpty ? 'missing' : 'submitted',
        })
        .eq('company_id', cid)
        .eq('id', id);
    if (current['updated_at'] != null) {
      query = query.eq('updated_at', current['updated_at']);
    }
    final updated = await query.select().single();
    final saved = attachmentPaths(updated);
    if (saved.length != paths.length ||
        List.generate(
          paths.length,
          (i) => saved[i] == paths[i],
        ).contains(false)) {
      throw StateError('写真の保存結果を確認できません。再読み込みしてください。');
    }
    // Never remove uploaded objects after an ambiguous network response.
    // Historical / company-exchange snapshots can still reference old objects;
    // physical cleanup requires server-side reference checks and a backup.
    return Map<String, dynamic>.from(updated);
  }

  Future<Uint8List> downloadAttachment(String path) =>
      downloadAuthenticatedStorageObject(_client, bucket: bucket, path: path);

  Future<void> archive(String id) async {
    if (companyId != null) {
      await _writeScoped('archive', id: id, values: {});
      return;
    }
    await requireAdmin();
    final value = await membership();
    await _client
        .from('company_required_documents')
        .update({'is_active': false})
        .eq('company_id', value.companyId)
        .eq('id', id);
  }

  String? _date(DateTime? value) {
    if (value == null) return null;
    final month = value.month.toString().padLeft(2, '0');
    final day = value.day.toString().padLeft(2, '0');
    return value.year.toString() + '-' + month + '-' + day;
  }
}
