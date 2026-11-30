import 'dart:ui' show Size;

import 'package:flutter/foundation.dart';

import 'document_layout87.dart';

class WarehouseEntry87 {
  const WarehouseEntry87({
    required this.id,
    required this.name,
    required this.version,
    this.revision = 0,
    required this.assetId,
    this.thumbnailId,
    this.workerId,
    this.templateId,
    this.templateVersion,
    this.shared = false,
    this.trashed = false,
    this.canEdit = false,
    this.elements = const [],
    this.documentManagers = const {},
    this.pageGeometry = const [],
  });
  final String id, name, assetId;
  final int version, revision;
  final String? thumbnailId, workerId, templateId;
  final int? templateVersion;
  final bool shared, trashed, canEdit;
  final List<DocumentElement87> elements;
  final Map<String, Set<String>> documentManagers;
  final List<Size> pageGeometry;
}

class WarehouseWorker87 {
  const WarehouseWorker87(this.id, this.name);
  final String id, name;
}

class WarehouseManager87 {
  const WarehouseManager87(
    this.id,
    this.name,
    this.revision,
    this.capabilities, [
    this.role = '',
  ]);
  final String id, name;
  final String role;
  final int revision;
  final Set<String> capabilities;
}

class WarehouseSnapshot87 {
  const WarehouseSnapshot87({
    required this.templates,
    required this.drafts,
    required this.workers,
    required this.permissions,
    this.stamps = const {},
    this.managers = const [],
  });
  final List<WarehouseEntry87> templates, drafts;
  final List<WarehouseWorker87> workers;
  final Set<String> permissions;
  final Map<String, String> stamps;
  final List<WarehouseManager87> managers;
  bool permits(String action) => permissions.contains(action);
}

class WarehouseStampRecord119 {
  const WarehouseStampRecord119(this.id, this.name, this.revision, this.hidden);
  final String id, name;
  final int revision;
  final bool hidden;
}

/// Concrete transport must obtain fresh server authorization for every asset and
/// mutation. No public URL, browser persistence or cross-company fallback exists.
abstract class DocumentWarehouseRepository87 extends ChangeNotifier {
  void requireCurrent();
  Future<List<WarehouseStampRecord119>> stampCatalog119() async => const [];
  Future<void> updateStamp119(String id, {String? name, bool? hidden}) async =>
      throw StateError('Stamp management unavailable');
  Future<String> uploadNamedStamp119(Uint8List bytes, String name) async {
    final id = await uploadStamp(bytes);
    await updateStamp119(id, name: name);
    return id;
  }

  /// Retains reauthorization only while a route owns the returned release.
  VoidCallback retainDocument({
    required String kind,
    required String id,
    required int version,
  });
  WarehouseSnapshot87? get snapshot;
  Future<WarehouseEntry87> saveTemplateLayout(
    WarehouseEntry87 prior,
    List<DocumentElement87> elements,
  );
  Future<void> importCompanyStamp();
  Future<void> grantManager(
    WarehouseManager87 manager,
    Set<String> capabilities,
  );
  Future<void> grantDraft(
    WarehouseEntry87 draft,
    String userId, {
    required bool canRead,
    required bool canEdit,
  });
  Future<WarehouseSnapshot87> load();
  bool get hasMore;
  Future<WarehouseSnapshot87> loadMore();
  Future<Uint8List> asset(String id);
  Future<WarehouseEntry87> templateVersion(String id, int version);
  Future<WarehouseEntry87> readDraft(String id, int version);
  Future<WarehouseEntry87> saveTemplate({
    WarehouseEntry87? prior,
    required String name,
    Uint8List? pdf,
  });
  Future<void> rename(WarehouseEntry87 entry, String name);
  Future<void> trash(WarehouseEntry87 entry, bool trashed);
  Future<Map<String, String>> autofill(String? workerId);
  Future<WarehouseEntry87> saveDraft({
    WarehouseEntry87? prior,
    required WarehouseEntry87 template,
    required String? workerId,
    required String name,
    required List<DocumentElement87> elements,
    required Uint8List? flattened,
    required Uint8List? thumbnail,
  });
  Future<void> share(WarehouseEntry87 draft, bool enabled);
  Future<String> uploadStamp(Uint8List bytes);
}
