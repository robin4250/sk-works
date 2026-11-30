import 'dart:ui' show Size;
import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:flutter/foundation.dart'
    show setEquals, visibleForTesting, VoidCallback;
import 'package:crypto/crypto.dart';
import 'package:printing/printing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../data/supabase_backend.dart';
import '../auth/secondary_reset_session_guard.dart';
import '../shared/trade_document_form_session.dart';
import 'document_layout87.dart';
import 'document_warehouse_repository87.dart';

class DocumentWarehouseTransport87 extends DocumentWarehouseRepository87 {
  DocumentWarehouseTransport87(
    this.client, {
    required this.companyId,
    required this.currentCompany,
    http.Client? assetClient,
  }) : _session = TradeDocumentFormSession(
         client,
         target: companyId,
         currentTarget: currentCompany,
       ),
       _identity = SecondaryResetSessionGuard.identityOf(
         client.auth.currentSession,
       ),
       _token = client.auth.currentSession!.accessToken,
       _http = assetClient ?? http.Client() {
    _session.addListener(_changed);
  }
  final SupabaseClient client;
  final String companyId;
  final String? Function() currentCompany;
  final TradeDocumentFormSession _session;
  final String? _identity;
  final String _token;
  final http.Client _http;
  bool _closed = false, _invalid = false;
  Timer? _refresh;
  WarehouseSnapshot87? _snapshot;
  @override
  WarehouseSnapshot87? get snapshot => _snapshot;
  void _changed() {
    try {
      requireCurrent();
    } catch (_) {
      _invalidate();
    }
  }

  void _invalidate() {
    if (_invalid || _closed) return;
    _invalid = true;
    _snapshot = null;
    _refresh?.cancel();
    _clearDocumentWatches();
    _assetGeometry.clear();
    notifyListeners();
  }

  @override
  void requireCurrent() {
    if (_closed ||
        _invalid ||
        _identity == null ||
        currentCompany() != companyId ||
        SecondaryResetSessionGuard.identityOf(client.auth.currentSession) !=
            _identity) {
      _invalidate();
      throw StateError('Document access changed');
    }
    _session.requireScope();
  }

  Map<String, dynamic> _receipt(Object? raw) {
    requireCurrent();
    if (raw is! Map) {
      throw const FormatException('Document contract unavailable');
    }
    final v = Map<String, dynamic>.from(raw);
    if (v['contract_version'] != 1 ||
        v['company_id'] != companyId ||
        '${v['actor_id']}/${v['session_id']}' != _identity) {
      throw const FormatException('Document context mismatch');
    }
    return v;
  }

  Future<Map<String, dynamic>> _rpc(
    String name,
    Map<String, dynamic> args,
  ) async {
    try {
      await _session.ready();
      requireCurrent();
      return _receipt(
        await _session.rpc(name, {'p_company_id': companyId, ...args}),
      );
    } catch (error) {
      if (error is FormatException ||
          error is StateError ||
          error is PostgrestException &&
              {'42501', '28000', 'PGRST301'}.contains(error.code)) {
        _invalidate();
      }
      rethrow;
    }
  }

  WarehouseEntry87 _entry(Map<String, dynamic> v) => WarehouseEntry87(
    id: v['id'] as String,
    name: v['name'] as String,
    revision: v['revision'] as int,
    version: v['version'] as int,
    assetId: v['asset_id'] as String? ?? '',
    thumbnailId: v['thumbnail_id'] as String?,
    workerId: v['worker_id'] as String?,
    templateId: v['template_id'] as String?,
    templateVersion: v['template_version'] as int?,
    shared: v['shared'] == true,
    canEdit: v['can_edit'] == true,
    trashed: v['trashed'] == true,
    pageGeometry: [
      for (final g in v['page_geometry'] as List? ?? [])
        Size((g['width'] as num).toDouble(), (g['height'] as num).toDouble()),
    ],
    documentManagers: {
      for (final m in v['document_managers'] as List? ?? [])
        m['user_id'] as String: {
          if (m['can_read'] == true) 'read',
          if (m['can_edit'] == true) 'edit',
        },
    },
    elements: [
      for (final e in v['layout'] as List? ?? [])
        DocumentElement87.parse({
          ...Map<String, dynamic>.from(e as Map),
          'page': (e['page'] as int) - 1,
          'rotation': ((e['rotation'] as num?)?.toDouble() ?? 0) * pi / 180,
        }),
    ],
  );
  List<Map<String, dynamic>> _layout(List<DocumentElement87> elements) => [
    for (final e in elements)
      {...e.toJson(), 'page': e.page + 1, 'rotation': _degrees(e.rotation)},
  ];
  int _degrees(double radians) {
    final value = radians * 180 / pi;
    final n = value.round();
    if ((value - n).abs() > 0.000001 ||
        !{0, 90, 180, 270}.contains((n % 360 + 360) % 360)) {
      throw StateError('Unsupported rotation');
    }
    return (n % 360 + 360) % 360;
  }

  String _uuid() {
    final r = Random.secure();
    final b = List.generate(16, (_) => r.nextInt(256));
    b[6] = (b[6] & 15) | 64;
    b[8] = (b[8] & 63) | 128;
    final h = b.map((x) => x.toRadixString(16).padLeft(2, '0')).join();
    return '${h.substring(0, 8)}-${h.substring(8, 12)}-${h.substring(12, 16)}-${h.substring(16, 20)}-${h.substring(20)}';
  }

  String? _cursor;
  String? _firstSignature;
  final _cursors = <String>{};
  final _assetGeometry = <String, List<Map<String, dynamic>>>{};
  final _watched = <String, _ActiveDocumentWatch88>{};
  @visibleForTesting
  int get activeDocumentWatchCount => _watched.length;
  @visibleForTesting
  Future<void> verifyActiveDocumentsNow() => _verify();
  void _clearDocumentWatches() {
    final watches = _watched.values.toList();
    _watched.clear();
    for (final watch in watches) {
      watch.close();
    }
  }

  @override
  VoidCallback retainDocument({
    required String kind,
    required String id,
    required int version,
  }) {
    requireCurrent();
    if (!{'template', 'draft'}.contains(kind) || id.isEmpty || version < 1) {
      throw ArgumentError('Invalid document watch');
    }
    final key = '$kind/$id/$version';
    final watch = _watched.putIfAbsent(
      key,
      () => _ActiveDocumentWatch88(kind, id, version),
    );
    watch.references++;
    var released = false;
    return () {
      if (released) return;
      released = true;
      if (!identical(_watched[key], watch)) return;
      watch.references--;
      if (watch.references == 0) {
        _watched.remove(key);
        watch.close();
      }
    };
  }

  bool _watchActive(_ActiveDocumentWatch88 watch) =>
      !_closed &&
      !_invalid &&
      watch.references > 0 &&
      identical(_watched[watch.key], watch);
  Future<void> _verifyDocument(_ActiveDocumentWatch88 watch) async {
    if (!_watchActive(watch)) return;
    try {
      await _session.ready();
      if (!_watchActive(watch)) return;
      requireCurrent();
      // Per-route abort is distinct from session retirement. A closed route's
      // late denial must not retire a different, newly opened document.
      final response = await client
          .rpc(
            'document_warehouse_read87',
            params: {
              'p_company_id': companyId,
              'p_kind': watch.kind,
              'p_id': watch.id,
              'p_version': watch.version,
            },
          )
          .setHeader('Authorization', 'Bearer $_token')
          .abortSignal(watch.closed.future)
          .timeout(const Duration(seconds: 15));
      if (!_watchActive(watch)) return;
      final value = _receipt(response);
      if (value['id'] != watch.id || value['version'] != watch.version) {
        throw const FormatException('Document watch mismatch');
      }
    } catch (_) {
      if (_watchActive(watch)) _invalidate();
    }
  }

  bool _checking = false;
  @override
  bool get hasMore => _cursor != null;
  WarehouseSnapshot87 _parseWorkspace(Map<String, dynamic> v) {
    return WarehouseSnapshot87(
      templates: [
        for (final e in v['templates'] as List)
          _entry(Map<String, dynamic>.from(e as Map)),
      ],
      drafts: [
        for (final e in v['drafts'] as List)
          _entry(Map<String, dynamic>.from(e as Map)),
      ],
      workers: [
        for (final w in v['employees'] as List)
          WarehouseWorker87(w['id'] as String, w['name'] as String),
      ],
      stamps: {
        for (final s in v['stamps'] as List? ?? [])
          s['id'] as String: s['name'] as String,
      },
      managers: [
        for (final m in v['managers'] as List? ?? [])
          WarehouseManager87(
            m['user_id'] as String,
            m['display_name'] as String,
            m['revision'] as int,
            {
              for (final c in (m['capabilities'] as Map).entries)
                if (c.value == true) c.key as String,
            },
            m['role'] as String? ?? '',
          ),
      ],
      permissions: {
        for (final e in (v['capabilities'] as Map).entries)
          if (e.value == true) e.key as String,
      },
    );
  }

  String _signature(Map<String, dynamic> v) => jsonEncode({
    'capabilities': v['capabilities'],
    'templates': v['templates'],
    'drafts': v['drafts'],
    'next_cursor': v['next_cursor'],
  });
  Future<Set<String>> loadCapabilities() async {
    final v = await _rpc('document_warehouse_workspace87', {
      'p_limit': 1,
      'p_cursor': null,
    });
    return {
      for (final e in (v['capabilities'] as Map).entries)
        if (e.value == true) e.key as String,
    };
  }

  @override
  Future<WarehouseSnapshot87> load() async {
    final v = await _rpc('document_warehouse_workspace87', {
      'p_limit': 30,
      'p_cursor': null,
    });
    final snapshot = _parseWorkspace(v);
    _cursor = v['next_cursor'] as String?;
    _cursors.clear();
    if (_cursor != null) _cursors.add(_cursor!);
    _firstSignature = _signature(v);
    _snapshot = snapshot;
    _refresh ??= Timer.periodic(
      const Duration(seconds: 15),
      (_) => unawaited(_verify()),
    );
    return snapshot;
  }

  @override
  Future<WarehouseSnapshot87> loadMore() async {
    requireCurrent();
    final prior = _snapshot;
    final cursor = _cursor;
    if (prior == null || cursor == null) throw StateError('No next page');
    final v = await _rpc('document_warehouse_workspace87', {
      'p_limit': 30,
      'p_cursor': cursor,
    });
    final next = _parseWorkspace(v);
    if (!setEquals(prior.permissions, next.permissions)) {
      _invalidate();
      throw StateError('Permissions changed');
    }
    List<WarehouseEntry87> merge(
      List<WarehouseEntry87> a,
      List<WarehouseEntry87> b,
    ) {
      final m = {for (final e in a) e.id: e};
      for (final e in b) {
        final old = m[e.id];
        if (old != null &&
            (old.revision != e.revision || old.version != e.version)) {
          _invalidate();
          throw StateError('Document versions changed; reload');
        }
        m[e.id] = e;
      }
      return m.values.toList();
    }

    final result = WarehouseSnapshot87(
      templates: merge(prior.templates, next.templates),
      drafts: merge(prior.drafts, next.drafts),
      workers: prior.workers,
      permissions: prior.permissions,
      stamps: prior.stamps,
      managers: prior.managers,
    );
    final following = v['next_cursor'] as String?;
    if (following != null && !_cursors.add(following)) {
      _invalidate();
      throw StateError('Pagination changed');
    }
    _cursor = following;
    _snapshot = result;
    return result;
  }

  Future<void> _verify() async {
    if (_checking) return;
    _checking = true;
    try {
      final baseline = _firstSignature;
      final v = await _rpc('document_warehouse_workspace87', {
        'p_limit': 30,
        'p_cursor': null,
      });
      if (baseline != _firstSignature) return;
      if (_signature(v) != _firstSignature) {
        _invalidate();
        return;
      }
      for (final watch in _watched.values.toList()) {
        await _verifyDocument(watch);
        if (_invalid || _closed) return;
      }
    } catch (_) {
      _invalidate();
    } finally {
      _checking = false;
    }
  }

  Future<WarehouseEntry87> _mutate(
    String op,
    Map<String, dynamic> payload, [
    int revision = 0,
  ]) async {
    final v = await _rpc('document_warehouse_mutate87', {
      'p_operation': op,
      'p_payload': payload,
      'p_expected_revision': revision,
      'p_operation_id': _uuid(),
    });
    final entry = _entry(v);
    await load();
    return entry;
  }

  Future<WarehouseEntry87> _read(String kind, String id, int version) async {
    final value = _entry(
      await _rpc('document_warehouse_read87', {
        'p_kind': kind,
        'p_id': id,
        'p_version': version,
      }),
    );
    if (value.id != id || value.version != version) {
      throw const FormatException('Document version mismatch');
    }
    return value;
  }

  @override
  Future<WarehouseEntry87> templateVersion(String id, int version) =>
      _read('template', id, version);
  @override
  Future<WarehouseEntry87> readDraft(String id, int version) =>
      _read('draft', id, version);
  @override
  Future<Uint8List> asset(String id) async {
    requireCurrent();
    await _session.ready();
    final response = await _http
        .get(
          Uri.parse(
            '${SupabaseBackendConfig.url}/functions/v1/document-warehouse-asset87',
          ),
          headers: {
            'Authorization': 'Bearer $_token',
            'apikey': SupabaseBackendConfig.publishableKey,
            'x-company-id': companyId,
            'x-asset-id': id,
          },
        )
        .timeout(const Duration(seconds: 30));
    requireCurrent();
    if (response.statusCode != 200) {
      _invalidate();
      throw StateError('Document asset unavailable');
    }
    return response.bodyBytes;
  }

  Future<String> _upload(
    Uint8List bytes,
    String purpose,
    String parentKind,
    String? parentId,
    String mime,
  ) async {
    if (bytes.isEmpty || bytes.length > 20971520) {
      throw StateError('Asset size unsupported');
    }
    final p = await _rpc('document_warehouse_asset_prepare87', {
      'p_purpose': purpose,
      'p_parent_kind': parentKind,
      'p_parent_id': parentId,
      'p_mime': mime,
      'p_size': bytes.length,
    });
    final id = p['asset_id'] as String;
    requireCurrent();
    final response = await _http
        .post(
          Uri.parse(
            '${SupabaseBackendConfig.url}/functions/v1/document-warehouse-asset87',
          ),
          headers: {
            'Authorization': 'Bearer $_token',
            'apikey': SupabaseBackendConfig.publishableKey,
            'x-company-id': companyId,
            'x-asset-id': id,
            'content-type': mime,
          },
          body: bytes,
        )
        .timeout(const Duration(seconds: 60));
    requireCurrent();
    if (response.statusCode != 200) {
      throw StateError('Document upload unavailable');
    }
    final upload = jsonDecode(response.body);
    if (upload is! Map ||
        upload['asset_id'] != id ||
        upload['size'] != bytes.length ||
        upload['sha256'] != sha256.convert(bytes).toString()) {
      throw StateError('Upload receipt mismatch');
    }
    final c = await _rpc('document_warehouse_asset_commit87', {
      'p_asset_id': id,
    });
    if (c['asset_id'] != id ||
        c['size'] != bytes.length ||
        c['mime'] != mime ||
        c['sha256'] != upload['sha256']) {
      throw StateError('Asset receipt mismatch');
    }
    if (mime == 'application/pdf') {
      final raw = c['page_geometry'];
      if (raw is! List || raw.isEmpty || raw.length > 100) {
        throw StateError('PDF geometry unavailable');
      }
      _assetGeometry[id] = [
        for (final p in raw) Map<String, dynamic>.from(p as Map),
      ];
    }
    return id;
  }

  @override
  Future<WarehouseEntry87> saveTemplate({
    WarehouseEntry87? prior,
    required String name,
    Uint8List? pdf,
  }) async {
    if (pdf == null) throw StateError('PDF required');
    final id = await _upload(
      pdf,
      'template_pdf',
      prior == null ? 'new_template' : 'template',
      prior?.id,
      'application/pdf',
    );
    final raw = _assetGeometry.remove(id);
    if (raw == null) throw StateError('PDF geometry unavailable');
    final geometry = [
      for (final g in raw)
        {
          'page': g['page'],
          'width': {90, 270}.contains(g['rotation']) ? g['height'] : g['width'],
          'height': {90, 270}.contains(g['rotation'])
              ? g['width']
              : g['height'],
          'rotation': 0,
        },
    ];
    final small = await Printing.raster(pdf, pages: [0], dpi: 36).first;
    final thumbnail = await small.toPng();
    final thumb = await _upload(
      thumbnail,
      'thumbnail',
      prior == null ? 'new_template' : 'template',
      prior?.id,
      'image/png',
    );
    return _mutate(prior == null ? 'template_create' : 'template_replace', {
      if (prior == null) 'name': name,
      if (prior != null) 'id': prior.id,
      'asset_id': id,
      'thumbnail_id': thumb,
      'page_geometry': geometry,
      'layout': [],
      if (prior != null) 'positions_confirmed': true,
    }, prior?.revision ?? 0);
  }

  @override
  Future<WarehouseEntry87> saveTemplateLayout(
    WarehouseEntry87 prior,
    List<DocumentElement87> elements,
  ) => _mutate('template_layout', {
    'id': prior.id,
    'layout': _layout(elements),
  }, prior.revision);
  @override
  Future<void> importCompanyStamp() async {
    await _rpc('document_warehouse_import_company_stamp87', {});
    await load();
  }

  @override
  Future<void> grantManager(
    WarehouseManager87 manager,
    Set<String> capabilities,
  ) async {
    await _rpc('document_warehouse_mutate87', {
      'p_operation': 'grant_subadmin',
      'p_payload': {
        'user_id': manager.id,
        'capabilities': {
          for (final key in [
            'read',
            'template_create',
            'template_edit',
            'template_trash',
            'draft_create',
            'draft_edit',
            'draft_trash',
            'share',
            'stamp_use',
          ])
            key: capabilities.contains(key),
        },
      },
      'p_expected_revision': manager.revision,
      'p_operation_id': _uuid(),
    });
    await load();
  }

  @override
  Future<void> grantDraft(
    WarehouseEntry87 draft,
    String userId, {
    required bool canRead,
    required bool canEdit,
  }) async {
    await _rpc('document_warehouse_mutate87', {
      'p_operation': 'grant_draft',
      'p_payload': {
        'id': draft.id,
        'user_id': userId,
        'can_read': canRead,
        'can_edit': canEdit,
      },
      'p_expected_revision': draft.revision,
      'p_operation_id': _uuid(),
    });
    await load();
  }

  @override
  Future<void> rename(WarehouseEntry87 e, String name) async {
    await _mutate('template_rename', {'id': e.id, 'name': name}, e.revision);
  }

  @override
  Future<void> trash(WarehouseEntry87 e, bool trashed) async {
    await _mutate(
      '${e.templateId == null ? 'template' : 'draft'}_${trashed ? 'trash' : 'restore'}',
      {'id': e.id},
      e.revision,
    );
  }

  @override
  Future<Map<String, String>> autofill(String? wid) async {
    final v = await _rpc('document_warehouse_autofill87', {'p_worker_id': wid});
    if (v['worker_id'] != wid) throw StateError('Worker mismatch');
    return {
      for (final f in v['allowed_fields'] as List)
        if ((v['fields'] as Map)[f] is String)
          f as String: (v['fields'] as Map)[f] as String,
    };
  }

  @override
  Future<WarehouseEntry87> saveDraft({
    WarehouseEntry87? prior,
    required WarehouseEntry87 template,
    required String? workerId,
    required String name,
    required List<DocumentElement87> elements,
    required Uint8List? flattened,
    required Uint8List? thumbnail,
  }) async {
    final parent = prior == null ? 'new_draft' : 'draft';
    final output = flattened == null
        ? null
        : await _upload(
            flattened,
            'output_pdf',
            parent,
            prior?.id,
            'application/pdf',
          );
    final thumb = thumbnail == null
        ? null
        : await _upload(thumbnail, 'thumbnail', parent, prior?.id, 'image/png');
    return _mutate(prior == null ? 'draft_create' : 'draft_save', {
      if (prior != null) 'id': prior.id,
      if (prior != null) 'name': name,
      if (prior == null) ...{
        'name': name,
        'worker_id': workerId,
        'template_id': template.id,
        'template_version': template.version,
      },
      'asset_id': output,
      'thumbnail_id': thumb,
      'layout': _layout(elements),
    }, prior?.revision ?? 0);
  }

  @override
  Future<void> share(WarehouseEntry87 e, bool enabled) async {
    await _mutate(enabled ? 'draft_share' : 'draft_revoke', {
      'id': e.id,
      if (enabled) 'version': e.version,
    }, e.revision);
  }

  @override
  Future<List<WarehouseStampRecord119>> stampCatalog119() async {
    final reply = await _rpc('document_warehouse_stamp_catalog119', {
      'p_include_hidden': true,
    });
    final rows = reply['stamps'];
    if (rows is! List) throw const FormatException('Invalid stamp catalog');
    return List.unmodifiable(
      rows.map(
        (r) => WarehouseStampRecord119(
          r['id'] as String,
          r['name'] as String,
          (r['revision'] as num).toInt(),
          r['hidden'] == true,
        ),
      ),
    );
  }

  @override
  Future<void> updateStamp119(String id, {String? name, bool? hidden}) async {
    final catalog = await stampCatalog119();
    requireCurrent();
    final rows = catalog.where((s) => s.id == id);
    if (rows.length != 1) throw StateError('Stamp not available');
    final receipt = await _rpc('document_warehouse_stamp_update119', {
      'p_asset_id': id,
      'p_revision': rows.single.revision,
      'p_name': name,
      'p_hidden': hidden,
    });
    if (receipt['asset_id'] != id ||
        receipt['revision'] != rows.single.revision + 1) {
      throw const FormatException('Invalid stamp update receipt');
    }
    requireCurrent();
  }

  @override
  Future<String> uploadStamp(Uint8List b) => _upload(
    b,
    'stamp',
    'new_draft',
    null,
    b.length > 3 && b[0] == 137 ? 'image/png' : 'image/jpeg',
  );
  @override
  void dispose() {
    if (_closed) return;
    _closed = true;
    _refresh?.cancel();
    _snapshot = null;
    _assetGeometry.clear();
    _clearDocumentWatches();
    _cursors.clear();
    _http.close();
    _session.removeListener(_changed);
    _session.dispose();
    super.dispose();
  }
}

class _ActiveDocumentWatch88 {
  _ActiveDocumentWatch88(this.kind, this.id, this.version);
  final String kind, id;
  final int version;
  int references = 0;
  final closed = Completer<void>();
  String get key => '$kind/$id/$version';
  void close() {
    references = 0;
    if (!closed.isCompleted) closed.complete();
  }
}
