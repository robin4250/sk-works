import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:sk_works/features/companies/company_registration_progress76.dart';
import 'package:sk_works/features/companies/company_registration_progress_section76.dart';

Map<String, Object?> row({
  String path = 'prepared',
  String state = 'awaiting_owner',
  bool issued = true,
  bool received = false,
  bool linked = true,
  bool? complete,
  String reason = 'recipient_not_received',
}) => {
  'id': '10000000-0000-4000-8000-000000000001',
  'trade_company_id': '20000000-0000-4000-8000-000000000001',
  'company_name': '架空会社',
  'path': path,
  'relationship_role': 'subcontractor',
  'state': state,
  'issued': issued,
  'received': received,
  'linked': linked,
  'initial_setup': {'complete': complete, 'reason': reason},
};
const company = '30000000-0000-4000-8000-000000000001',
    actor = '40000000-0000-4000-8000-000000000001';
Map<String, Object?> workspace(List<Object?> rows) => {
  'contract_version': 1,
  'company_id': company,
  'actor_id': actor,
  'items': rows,
  'truncated': false,
};
void main() {
  test(
    'actual SQL synthetic wire strictly roundtrips without private details',
    () {
      final raw =
          jsonDecode(
                File(
                  'test/fixtures/company_progress76.synthetic.json',
                ).readAsStringSync(),
              )
              as Map;
      final data = CompanyRegistrationWorkspace76.fromJson(
        raw,
        expectedCompany: raw['company_id'] as String,
        expectedActor: raw['actor_id'] as String,
      );
      expect(data.rows.where((r) => r.path == 'prepared').length, 3);
      expect(data.rows.where((r) => r.isComplete).length, 1);
    },
  );
  test(
    'prepared awaiting owner is not received or complete despite already prepared target',
    () {
      final r = CompanyRegistrationProgress76.fromJson(row());
      expect(r.received, false);
      expect(r.isComplete, false);
    },
  );
  test('genuine accepted linked company and canonical setup complete', () {
    expect(
      CompanyRegistrationProgress76.fromJson(
        row(
          path: 'ordinary',
          state: 'accepted',
          received: true,
          complete: true,
          reason: '',
        ),
      ).isComplete,
      true,
    );
  });
  test('unknown setup cannot turn green', () {
    expect(
      CompanyRegistrationProgress76.fromJson(
        row(received: true, state: 'claimed', reason: 'guide_unavailable'),
      ).isComplete,
      false,
    );
  });
  test('incomplete registered company remains in progress', () {
    expect(
      CompanyRegistrationProgress76.fromJson(
        row(
          received: true,
          state: 'claimed',
          complete: false,
          reason: 'guide_incomplete',
        ),
      ).isComplete,
      false,
    );
  });
  test('cancelled and expired remain visible unfinished records', () {
    for (final state in ['cancelled', 'expired']) {
      expect(
        CompanyRegistrationProgress76.fromJson(row(state: state)).isComplete,
        false,
      );
    }
  });
  test('owner awaited cannot claim received', () {
    expect(
      () => CompanyRegistrationProgress76.fromJson(row(received: true)),
      throwsFormatException,
    );
  });
  test('complete requires exact received and linked source', () {
    expect(
      () => CompanyRegistrationProgress76.fromJson(
        row(state: 'claimed', complete: true, reason: ''),
      ),
      throwsFormatException,
    );
    expect(
      () => CompanyRegistrationProgress76.fromJson(
        row(
          state: 'claimed',
          received: true,
          linked: false,
          complete: true,
          reason: '',
        ),
      ),
      throwsFormatException,
    );
  });
  test('financial personal or secret keys rejected', () {
    for (final key in [
      'phone',
      'digest',
      'invitation_code',
      'social_yen',
      'owner_user_id',
    ]) {
      expect(
        () => CompanyRegistrationProgress76.fromJson({
          ...row(),
          key: 'forbidden',
        }),
        throwsFormatException,
      );
    }
  });
  test('strict company actor receipt', () {
    expect(
      () => CompanyRegistrationWorkspace76.fromJson(
        {
          ...workspace([row()]),
          'company_id': actor,
        },
        expectedCompany: company,
        expectedActor: actor,
      ),
      throwsFormatException,
    );
    expect(
      () => CompanyRegistrationWorkspace76.fromJson(
        {
          ...workspace([row()]),
          'actor_id': company,
        },
        expectedCompany: company,
        expectedActor: actor,
      ),
      throwsFormatException,
    );
  });
  test('one row per actual local contact; no source duplication', () {
    expect(
      () => CompanyRegistrationWorkspace76.fromJson(
        workspace([row(), row()]),
        expectedCompany: company,
        expectedActor: actor,
      ),
      throwsFormatException,
    );
  });
  test('empty legitimate receipt is not treated as initial setup complete', () {
    expect(
      CompanyRegistrationWorkspace76.fromJson(
        workspace([]),
        expectedCompany: company,
        expectedActor: actor,
      ).rows,
      isEmpty,
    );
  });
  testWidgets('inline Japanese gauge groups waiting company as 社, never 人', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: CompanyRegistrationProgressSection76(
              rows: [CompanyRegistrationProgress76.fromJson(row())],
              english: false,
              loading: false,
              onReload: () {},
            ),
          ),
        ),
      ),
    );
    expect(find.text('進行中 1社'), findsOneWidget);
    expect(find.textContaining('本人の受領待ち'), findsOneWidget);
    expect(find.text('完了済み 1社'), findsNothing);
    expect(find.textContaining('1人'), findsNothing);
    expect(tester.takeException(), isNull);
  });
  testWidgets('complete and pending are separate inline groups', (
    tester,
  ) async {
    final completed = {
      ...row(
        path: 'ordinary',
        state: 'accepted',
        received: true,
        complete: true,
        reason: '',
      ),
      'id': '10000000-0000-4000-8000-000000000002',
      'trade_company_id': '20000000-0000-4000-8000-000000000002',
    };
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: CompanyRegistrationProgressSection76(
              rows: [
                CompanyRegistrationProgress76.fromJson(row()),
                CompanyRegistrationProgress76.fromJson(completed),
              ],
              english: false,
              loading: false,
              onReload: () {},
            ),
          ),
        ),
      ),
    );
    expect(find.text('進行中 1社'), findsOneWidget);
    expect(find.text('完了済み 1社'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets('progress failure hides stale rows and provides retry', (
    tester,
  ) async {
    var retries = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CompanyRegistrationProgressSection76(
            rows: [CompanyRegistrationProgress76.fromJson(row())],
            english: false,
            loading: false,
            error: 'unavailable',
            onReload: () => retries++,
          ),
        ),
      ),
    );
    expect(find.text('架空会社'), findsNothing);
    expect(
      find.byKey(const ValueKey('company-progress-unavailable')),
      findsOneWidget,
    );
    await tester.tap(find.byIcon(Icons.refresh));
    expect(retries, 1);
  });
  testWidgets('narrow display and large text fit without overflow', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 780);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(textScaler: TextScaler.linear(1.6)),
          child: Scaffold(
            body: SingleChildScrollView(
              child: CompanyRegistrationProgressSection76(
                rows: [CompanyRegistrationProgress76.fromJson(row())],
                english: false,
                loading: false,
                onReload: () {},
              ),
            ),
          ),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
  });
  testWidgets(
    'prepared owner entry opens only its own row without changing registration',
    (tester) async {
      final original = CompanyRegistrationProgress76.fromJson(row());
      CompanyRegistrationProgress76? selected;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: CompanyRegistrationProgressSection76(
                rows: [original],
                english: false,
                loading: false,
                onReload: () {},
                onOpenRegistration: (value) => selected = value,
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('本人登録の案内'));
      expect(identical(selected, original), isTrue);
      expect(original.received, isFalse);
      expect(original.linked, isTrue);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CompanyRegistrationProgressSection76(
              rows: [original],
              english: false,
              loading: false,
              onReload: () {},
            ),
          ),
        ),
      );
      expect(find.text('本人登録の案内'), findsNothing);
    },
  );
}
