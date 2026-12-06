import 'dart:async';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sk_works/international/language_controller.dart';
import 'package:sk_works/international/language_pack_registry.dart';
import 'package:sk_works/features/people/own_document_registration_page.dart';
import 'package:sk_works/features/people/worker_document_exemption.dart';
import 'package:sk_works/features/shared/resource_registration_card.dart';
import 'package:sk_works/features/tutorial/tutorial_evidence_repository.dart';
import 'required_document_evidence_test.dart' as canonical;

class Fixture
    implements
        OwnDocumentRegistrationGateway,
        OwnDriverLicensePossessionGateway {
  String name = '運転免許証', scope = 'internal';
  String workerAffiliation = 'employee', workerStatus = 'active';
  final requirement = <String, dynamic>{
    'id': 'license',
    'company_id': 'company',
    'name': '運転免許証',
    'scope': 'internal',
    'is_active': true,
    'is_required': true,
  };
  Map<String, dynamic>? exemption;
  List<Map<String, dynamic>> statuses = [];
  final writes = <bool>[];
  bool fail = false;
  bool commitThenTimeout = false;
  Completer<void>? wait;
  @override
  Future<Map<String, List<Map<String, dynamic>>>> loadAll() async => {
    'workers': [
      {
        'id': 'worker',
        'company_id': 'company',
        'name': '本人',
        'affiliation': workerAffiliation,
        'status': workerStatus,
      },
    ],
    'requirements': [
      {...requirement, 'name': name, 'scope': scope},
    ],
    'statuses': statuses,
    'exemptions': [
      if (exemption != null) {...exemption!},
    ],
  };
  @override
  Future<void> saveOwnDocument({
    required String requirementId,
    DateTime? expiresAt,
    required String notes,
    Uint8List? attachmentBytes,
    String? originalFilename,
    bool requireEmptyAttachment = false,
  }) async => throw StateError('No document should be written by declaration');
  @override
  Future<void> setOwnDriverLicensePossession({
    required String companyId,
    required String workerId,
    required String requirementId,
    required bool hasLicense,
    required int expectedVersion,
  }) async {
    expect(companyId, 'company');
    expect(workerId, 'worker');
    expect(requirementId, 'license');
    expect(expectedVersion, exemption?['version'] ?? 0);
    writes.add(hasLicense);
    if (wait != null) await wait!.future;
    if (fail) throw TimeoutException('unknown');
    exemption = {
      'company_id': companyId,
      'worker_id': workerId,
      'requirement_id': requirementId,
      'version': expectedVersion + 1,
      'active': !hasLicense,
      'reason': ownDriverLicenseNotHeldReason,
    };
    if (commitThenTimeout) {
      throw TimeoutException('committed but response lost');
    }
  }
}

Future<void> open(WidgetTester t, Fixture f) async {
  await t.pumpWidget(
    MaterialApp(home: OwnDocumentRegistrationPage(gateway: f)),
  );
  await t.pumpAndSettle();
}

void main() {
  final originalPack = SkoLanguageController.pack.value;
  tearDown(() => SkoLanguageController.pack.value = originalPack);
  testWidgets('English possession controls and self-report are translated', (
    t,
  ) async {
    SkoLanguageController.pack.value = LanguagePackRegistry.resolve('en');
    t.view.physicalSize = const Size(320, 800);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    final f = Fixture();
    await open(t, f);
    await t.tap(find.text("I don't have a driver's license"));
    await t.pumpAndSettle();
    expect(find.text('Not held'), findsOneWidget);
    expect(find.text("Register a driver's license"), findsOneWidget);
    expect(find.textContaining('Self-reported: not held'), findsOneWidget);
    expect(find.textContaining('本人申告'), findsNothing);
    expect(t.takeException(), isNull);
  });
  testWidgets(
    'not held is saved evidence rather than a fabricated submission and survives reload',
    (t) async {
      final f = Fixture();
      await open(t, f);
      await t.tap(find.text('持っていない'));
      await t.pumpAndSettle();
      expect(f.writes, [false]);
      expect(f.statuses, isEmpty);
      expect(find.text('未所持'), findsOneWidget);
      expect(find.text('免許証を登録する'), findsOneWidget);
      final card = t.widget<ResourceRegistrationCard>(
        find.byType(ResourceRegistrationCard),
      );
      expect(card.detailLabel, contains('本人申告'));
      expect(card.detailLabel, isNot(contains('提出済み')));
      await t.tap(find.byIcon(Icons.refresh));
      await t.pumpAndSettle();
      expect(find.text('未所持'), findsOneWidget);
      expect(f.writes, hasLength(1));
    },
  );
  testWidgets(
    'register later revokes own declaration before showing registration form',
    (t) async {
      final f = Fixture();
      await open(t, f);
      await t.tap(find.text('持っていない'));
      await t.pumpAndSettle();
      await t.tap(find.text('免許証を登録する'));
      await t.pumpAndSettle();
      expect(f.writes, [false, true]);
      expect(f.exemption!['active'], false);
      expect(find.text('自分の書類を登録'), findsOneWidget);
      expect(f.statuses, isEmpty);
    },
  );
  testWidgets('failed declaration stays incomplete and does not auto retry', (
    t,
  ) async {
    final f = Fixture()..fail = true;
    await open(t, f);
    await t.tap(find.text('持っていない'));
    await t.pumpAndSettle();
    expect(f.writes, [false]);
    expect(find.text('未所持'), findsNothing);
    expect(
      t
          .widget<ResourceRegistrationCard>(
            find.byType(ResourceRegistrationCard),
          )
          .registered,
      false,
    );
  });
  testWidgets(
    'administrator exemption cannot be revoked from possession controls',
    (t) async {
      final f = Fixture()
        ..exemption = {
          'worker_id': 'worker',
          'requirement_id': 'license',
          'active': true,
          'version': 2,
          'reason': '管理者の判断',
        };
      await open(t, f);
      expect(find.text('持っていない'), findsNothing);
      expect(find.text('免許証を登録する'), findsNothing);
      expect(find.text('提出免除'), findsOneWidget);
    },
  );
  testWidgets('saved license does not offer non-possession and is retained', (
    t,
  ) async {
    final f = Fixture()
      ..statuses = [
        {
          'id': 'saved',
          'requirement_id': 'license',
          'status': 'submitted',
          'attachment_path': 'retained/license.pdf',
        },
      ];
    await open(t, f);
    expect(find.text('持っていない'), findsNothing);
    expect(f.statuses.single['attachment_path'], 'retained/license.pdf');
  });
  testWidgets(
    'saved multi-photo license retains every photo and cannot be declared not held',
    (t) async {
      final f = Fixture()
        ..statuses = [
          {
            'id': 'saved',
            'requirement_id': 'license',
            'status': 'submitted',
            'attachment_paths': ['retained/front.jpg', 'retained/back.jpg'],
          },
        ];
      await open(t, f);
      expect(find.text('持っていない'), findsNothing);
      expect(f.statuses.single['attachment_paths'], [
        'retained/front.jpg',
        'retained/back.jpg',
      ]);
      expect(f.writes, isEmpty);
    },
  );
  testWidgets(
    'unknown committed result is re-read and not automatically replayed',
    (t) async {
      final f = Fixture()..commitThenTimeout = true;
      await open(t, f);
      await t.tap(find.text('持っていない'));
      await t.pumpAndSettle();
      expect(f.writes, [false]);
      expect(find.text('未所持'), findsOneWidget);
      expect(f.statuses, isEmpty);
      await t.tap(find.byIcon(Icons.refresh));
      await t.pumpAndSettle();
      expect(f.writes, [false]);
      expect(find.text('未所持'), findsOneWidget);
    },
  );
  testWidgets(
    'unknown revoke result reloads evidence without opening a registration form',
    (t) async {
      final f = Fixture();
      await open(t, f);
      await t.tap(find.text('持っていない'));
      await t.pumpAndSettle();
      f.commitThenTimeout = true;
      await t.tap(find.text('免許証を登録する'));
      await t.pumpAndSettle();
      expect(f.writes, [false, true]);
      expect(f.exemption!['active'], false);
      expect(find.text('未所持'), findsNothing);
      expect(find.text('自分の書類を登録'), findsNothing);
      expect(f.statuses, isEmpty);
    },
  );
  testWidgets(
    'other documents and upstream licenses have no declaration control',
    (t) async {
      final f = Fixture()..name = '資格証';
      await open(t, f);
      expect(find.text('持っていない'), findsNothing);
      await t.pumpWidget(const SizedBox());
      await t.pumpAndSettle();
      f.name = '運転免許証';
      f.scope = 'upstream';
      await open(t, f);
      expect(find.text('持っていない'), findsNothing);
    },
  );
  testWidgets(
    'inactive and non-employee workers have no own declaration action',
    (t) async {
      for (final f in [
        Fixture()..workerStatus = 'retired',
        Fixture()..workerAffiliation = 'subcontractor',
      ]) {
        await open(t, f);
        expect(find.text('持っていない'), findsNothing);
        expect(f.writes, isEmpty);
        await t.pumpWidget(const SizedBox());
        await t.pumpAndSettle();
      }
    },
  );
  testWidgets('repeated taps while saving issue one versioned command', (
    t,
  ) async {
    final f = Fixture()..wait = Completer<void>();
    await open(t, f);
    await t.tap(find.text('持っていない'));
    await t.pump();
    await t.tap(find.text('持っていない'));
    await t.pump();
    expect(f.writes, [false]);
    f.wait!.complete();
    await t.pumpAndSettle();
    expect(f.writes, [false]);
  });
  test(
    'setup not held is not applicable and returns to missing when revoked',
    () {
      final docs = <String, dynamic>{
        'worker_id': 'worker',
        'requirements': [
          {
            'id': 'license',
            'name': '運転免許証',
            'scope': 'internal',
            'is_required': true,
            'is_active': true,
          },
        ],
        'statuses': <Map<String, dynamic>>[],
        'exemptions': [
          {
            'worker_id': 'worker',
            'requirement_id': 'license',
            'active': true,
            'version': 1,
            'reason': ownDriverLicenseNotHeldReason,
          },
        ],
      };
      var checkpoints = TutorialEvidenceRepository.documentCheckpoints(
        docs,
        today: DateTime(2026, 11, 20),
      );
      expect(checkpoints.single.state, TutorialEvidenceState.notApplicable);
      expect(checkpoints.single.statusLabel, '未所持');
      (docs['exemptions'] as List).single['active'] = false;
      checkpoints = TutorialEvidenceRepository.documentCheckpoints(
        docs,
        today: DateTime(2026, 11, 20),
      );
      expect(checkpoints.single.state, TutorialEvidenceState.missing);
      expect(docs['statuses'], isEmpty);
    },
  );
  test(
    'canonical production receipt exempts without fabricating saved evidence, and revoke restores missing',
    () {
      final item = canonical.item(10, 'exempt', name: '運転免許証');
      final exempt = canonical.receipt([item]);
      final checks = TutorialEvidenceRepository.documentCheckpoints({
        'canonical_evidence': exempt,
      }, today: DateTime(2026, 11, 21));
      expect(checks.single.state, TutorialEvidenceState.notApplicable);
      expect(exempt['saved_count'], 0);
      expect(exempt['required_count'], 0);
      final missing = canonical.receipt([
        {...item, 'state': 'missing', 'status_label': '未登録'},
      ]);
      final restored = TutorialEvidenceRepository.documentCheckpoints({
        'canonical_evidence': missing,
      }, today: DateTime(2026, 11, 21));
      expect(restored.single.state, TutorialEvidenceState.missing);
      expect(missing['required_count'], 1);
      expect(missing['saved_count'], 0);
    },
  );
}
