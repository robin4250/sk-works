import 'support/source_contract_matchers.dart' as source_match;
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('production qualification route uses the cloud registration flow', () {
    final app = File('lib/app_v2.dart').readAsStringSync();
    final cloud =
        File('lib/features/qualifications/qualification_cloud_page.dart')
            .readAsStringSync();

    expect(app, source_match.code('SupabaseBackend.isInitialized'));
    expect(app, source_match.code('const OwnQualificationRegistrationPage()'));
    expect(app, source_match.code('const QualificationCloudPage()'));
    expect(cloud, source_match.code('Future<void> _addQualification({String? initialMasterId})'));
    expect(cloud, matches(RegExp(
      r"initialMasterId\s*:\s*row\['qualification_master_id'\]\s*\?\.toString\(\)\s*,?\s*\)",
    )));
    expect(cloud, source_match.code('insertWorkerQualification('));
    expect(cloud, source_match.code('title: CompanyLogoText113(SkoLanguageController.tr("従業員資格"))'));
    expect(cloud, source_match.code('hintText: SkoLanguageController.tr("従業員名で検索")'));
    expect(cloud, source_match.code('hintText: SkoLanguageController.tr("資格種類・証明書番号で検索")'));
  });

  test('registered certificate photos are readable while manager changes await approval', () {
    final source =
        File('lib/features/qualifications/qualification_certificate_page.dart')
            .readAsStringSync();

    // New photo uploads would directly PATCH an already registered row.
    expect(source, isNot(source_match.code('ImageSource.camera')));
    expect(source, isNot(source_match.code('ImageSource.gallery')));
    expect(source, source_match.code('registeredQualificationChangeNotice'));
    expect(source, source_match.code('repository.downloadAttachment(path)'));
  });
}

