import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sk_works/features/people/personnel_resource_proposal.dart';
import 'package:sk_works/features/people/people_cloud_repository.dart';
import 'package:sk_works/features/people/worker_personnel_change_approvals_page.dart';
import 'app_auth_mutation_gateway_test.dart' as fixture;

const proposal = <String, dynamic>{
  'sko_resource_basic_operation': '60000000-0000-0000-0000-000000000090',
  'name': 'Safe employee',
  'kana': 'カナ',
  'employee_number': 'E012',
  'department': 'Safe department',
  'hire_date': '2020-01-01',
};
void main() {
  test(
    'resource proposal is exact safe projection, marker does not permit unknown fields',
    () {
      expect(PersonnelResourceProposal.valid(proposal), isTrue);
      for (final key in [
        'phone',
        'address',
        'family_members',
        'bank_account',
        'role',
        'employment_ended_at',
      ]) {
        expect(
          PersonnelResourceProposal.valid({...proposal, key: 'forbidden'}),
          isFalse,
        );
      }
      expect(
        PersonnelResourceProposal.valid({
          ...proposal,
          'sko_resource_basic_operation': 'invalid',
        }),
        isFalse,
      );
      expect(
        PersonnelResourceProposal.marked({'name': 'old profile'}),
        isFalse,
      );
    },
  );
  for (final invalid in [false, true]) {
    testWidgets(
      'resource review shows only safe fields, invalid=$invalid disables decisions',
      (t) async {
        await t.pumpWidget(
          MaterialApp(
            home: WorkerPersonnelChangeApprovalsPage(
              loadRequests: () async => [
                {
                  'id': '60000000-0000-0000-0000-000000000091',
                  'worker_name': 'Resource review',
                  'proposed': {...proposal, if (invalid) 'address': 'secret'},
                },
              ],
            ),
          ),
        );
        await t.pumpAndSettle();
        await t.tap(find.byType(ExpansionTile));
        await t.pumpAndSettle();
        for (final label in ['住所', '電話番号', '生年月日', '血液型', '緊急連絡先氏名']) {
          expect(find.text(label), findsNothing);
        }
        expect(
          find.textContaining('sko_resource_basic_operation'),
          findsNothing,
        );
        if (invalid) {
          expect(find.text('secret'), findsNothing);
          expect(
            t
                .widget<FilledButton>(find.widgetWithText(FilledButton, '承認'))
                .onPressed,
            isNull,
          );
        } else {
          expect(find.text('フリガナ'), findsOneWidget);
          expect(find.text('カナ'), findsOneWidget);
        }
        expect(t.takeException(), isNull);
        await t.pumpWidget(const SizedBox.shrink());
      },
    );
  }
  for (final resource in [false, true]) {
    test(
      'approval route preserves original requests and uses guarded resource producer=$resource',
      () async {
        final w = fixture.Wire();
        await w.seed();
        addTearDown(w.client.dispose);
        String? path;
        Map? body;
        w.respond = (r) async {
          path = r.url.path;
          body = jsonDecode(r.body) as Map;
          return fixture.Wire.json({'status': 'pending', 'approval_count': 1});
        };
        await PeopleCloudRepository.forClient(w.client).decidePersonnelChange(
          requestId: '60000000-0000-0000-0000-000000000091',
          approve: true,
          resourceBasic: resource,
        );
        expect(
          path,
          endsWith(
            resource
                ? '/decide_employee_resource_basic60'
                : '/decide_worker_personnel_change',
          ),
        );
        expect(body, {
          'p_request_id': '60000000-0000-0000-0000-000000000091',
          'p_approve': true,
        });
      },
    );
  }
  test(
    'approval errors provide state-specific explanation without raw SQL',
    () {
      expect(
        PeopleCloudRepository.personnelSaveError(
          StateError('employee_resource_changed_before_approval'),
        ),
        contains('再申請'),
      );
      expect(
        PeopleCloudRepository.personnelSaveError(
          StateError('employee_resource_request_already_decided'),
        ),
        contains('一覧を開き直して'),
      );
    },
  );
}
