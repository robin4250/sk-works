import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'support/source_contract_matchers.dart' as source_match;

void main() {
  test('self document registration and profile links are available', () {
    final app = File('lib/app_v2.dart').readAsStringSync();
    final profile = File(
      'lib/features/profile/profile_page.dart',
    ).readAsStringSync();
    final ownDocs = File(
      'lib/features/people/own_document_registration_page.dart',
    ).readAsStringSync();
    final repo = File(
      'lib/features/people/worker_document_repository.dart',
    ).readAsStringSync();
    final migration = File(
      'supabase/migrations/20261003121632_allow_self_document_registration.sql',
    ).readAsStringSync();

    expect(app, source_match.code("key: 'document_register'"));
    expect(app, source_match.code("SkoLanguageController.tr('書類登録')"));
    expect(app, source_match.code("case 'documents':"));
    expect(app, source_match.code("key: 'employee_resources'"));
    expect(
      File('lib/features/home/employee_resources_page.dart').readAsStringSync(),
      source_match.code("('documents', '必要書類'"),
    );
    expect(ownDocs, source_match.code("'ログイン中の本人の書類だけを表示します'"));
    expect(ownDocs, source_match.code('saveOwnDocument'));
    expect(ownDocs, source_match.code('repository.loadOwnDocuments()'));
    expect(repo, source_match.code('Future<void> saveOwnDocument'));
    expect(repo, source_match.code('Future<void> updateOwnStatus'));
    expect(
      repo,
      source_match.code('Future<Map<String, dynamic>> uploadOwnAttachment'),
    );
    expect(profile, source_match.code('OwnQualificationRegistrationPage'));
    expect(profile, source_match.code('OwnDocumentRegistrationPage'));
    expect(profile, source_match.code("'自分の資格一覧・資格登録'"));
    expect(profile, source_match.code("'自分の登録済み書類・書類登録'"));
    expect(
      migration,
      source_match.code('worker can insert own document status'),
    );
    expect(
      migration,
      source_match.code('worker can update own document status'),
    );
  });

  test('sub-admin required documents use searchable employee list', () {
    final page = File(
      'lib/features/people/worker_document_page.dart',
    ).readAsStringSync();
    final repo = File(
      'lib/features/people/worker_document_repository.dart',
    ).readAsStringSync();
    final migration = File(
      'supabase/migrations/20261003122027_allow_subadmin_document_management.sql',
    ).readAsStringSync();

    expect(page, source_match.code("'従業員を選択'"));
    expect(page, source_match.code('_selectGalleryWorker(selected)'));
    final selectionStart = page.indexOf(
      'void _selectGalleryWorker(String? worker)',
    );
    final selectionEnd = page.indexOf(
      'ResourceAttachmentGallery? _galleryForWorker',
      selectionStart,
    );
    expect(selectionStart, greaterThanOrEqualTo(0));
    expect(selectionEnd, greaterThan(selectionStart));
    final selection = page.substring(selectionStart, selectionEnd);
    expect(selection, source_match.code('if (_selectedWorkerId == worker)'));
    expect(selection, source_match.code('_selectedWorkerId = worker'));
    expect(selection, source_match.code('_galleryGeneration++'));
    expect(selection, source_match.code('_galleryChanges.value++'));
    expect(selection, source_match.code('setState(() {})'));
    expect(page, source_match.code('_editStatus(requirement, status)'));
    expect(repo, source_match.code("value.role == 'manager'"));
    expect(migration, source_match.code("'owner','admin','manager'"));
  });

  test('home header opacity applies only to the white band', () {
    final app = File('lib/app_v2.dart').readAsStringSync();
    expect(app, source_match.code('Stack('));
    expect(
      app,
      source_match.code('(_homeAppearance.headerOpacity * 255).round()'),
    );
    expect(app, source_match.code('Colors.white.withAlpha('));
    expect(app, source_match.code('backgroundColor: Colors.transparent'));
    expect(app, source_match.code('forceMaterialTransparency: true'));
  });
}
