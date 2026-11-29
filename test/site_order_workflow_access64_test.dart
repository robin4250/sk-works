import 'package:flutter_test/flutter_test.dart';
import 'package:sk_works/features/sites/site_order_workflow_access64.dart';

const actor = '00000000-0000-4000-8000-000000000001';
const session = '00000000-0000-4000-8000-000000000002';
const company = '00000000-0000-4000-8000-000000000003';
Map<String, Object> receipt({bool enabled = true}) => {
  'contract_version': 2,
  'workflow_contract_version': 2,
  'actor_id': actor,
  'session_id': session,
  'company_id': company,
  'role': 'owner',
  'complete_qualified': enabled,
  'can_create': enabled,
  'can_mutate': enabled,
  'can_edit_saved': enabled,
  'can_delete_saved': enabled,
};
SiteOrderWorkflowAccess64 decode(Object? value) =>
    SiteOrderWorkflowAccess64.decode(
      value,
      actorId: actor,
      sessionId: session,
      companyId: company,
      role: 'owner',
    );

void main() {
  test(
    'viewer may receive a closed write receipt without gaining any mutation',
    () {
      final raw = receipt(enabled: false)..['role'] = 'viewer';
      SiteOrderWorkflowAccess64 viewer(Object? value) =>
          SiteOrderWorkflowAccess64.decode(
            value,
            actorId: actor,
            sessionId: session,
            companyId: company,
            role: 'viewer',
          );
      expect(viewer(raw).canMutate, isFalse);
      expect(viewer(raw).canEditSaved, isFalse);
      for (final key in [
        'can_create',
        'can_mutate',
        'can_edit_saved',
        'can_delete_saved',
      ]) {
        expect(
          () => viewer({...raw, 'complete_qualified': true, key: true}),
          throwsStateError,
        );
      }
    },
  );
  group('package-bound recipient permission', () {
    const package = '00000000-0000-4000-8000-000000000004';
    Map<String, Object> recipient() => {
      'contract_version': 2,
      'workflow_contract_version': 2,
      'actor_id': actor,
      'session_id': session,
      'company_id': company,
      'role': 'owner',
      'package_id': package,
      'complete_qualified': true,
      'can_write': true,
    };
    bool permits(Object? raw) => siteOrderRecipientCanWrite64(
      raw,
      actorId: actor,
      sessionId: session,
      companyId: company,
      role: 'owner',
      packageId: package,
    );
    test('requires the same actor, session, company and actual package', () {
      expect(permits(recipient()), isTrue);
      for (final key in [
        'actor_id',
        'session_id',
        'company_id',
        'package_id',
      ]) {
        expect(
          permits(recipient()..[key] = '00000000-0000-4000-8000-000000000099'),
          isFalse,
        );
      }
      expect(permits(recipient()..['role'] = 'viewer'), isFalse);
    });
    test(
      'missing, old, unqualified or malformed receipts preserve reading only',
      () {
        expect(permits(null), isFalse);
        expect(permits(receipt()), isFalse);
        for (final key in recipient().keys) {
          expect(permits(recipient()..remove(key)), isFalse);
        }
        for (final change in <Map<String, Object>>[
          {'complete_qualified': false},
          {'can_write': false},
          {'can_write': 'true'},
          {'complete_qualified': 1},
          {'contract_version': 2.0},
          {'workflow_contract_version': 1},
          {'unknown': true},
        ]) {
          expect(permits({...recipient(), ...change}), isFalse);
        }
      },
    );
  });
  test(
    'complete qualified receipt permits dedicated workflow independently of standalone switch',
    () {
      final value = decode(receipt());
      expect(value.canCreate, isTrue);
      expect(value.canEditSaved, isTrue);
      expect(value.canDeleteSaved, isTrue);
    },
  );
  test('closed receipt preserves read-only workflow and grants no writes', () {
    final value = decode(receipt(enabled: false));
    expect(value.completeQualified, isFalse);
    expect(value.canCreate, isFalse);
    expect(value.canMutate, isFalse);
  });
  for (final key in ['actor_id', 'session_id', 'company_id', 'role']) {
    test('different $key cannot enable a stale account receipt', () {
      final raw = receipt()..[key] = key == 'role' ? 'manager' : company;
      if (key == 'company_id') raw[key] = actor;
      expect(() => decode(raw), throwsStateError);
    });
  }
  for (final key in receipt().keys) {
    test('missing $key fails closed', () {
      final raw = receipt()..remove(key);
      expect(() => decode(raw), throwsStateError);
    });
  }
  test('old read contract and unknown extra fields cannot enable writes', () {
    expect(
      () => decode({...receipt(), 'master_enabled': true}),
      throwsStateError,
    );
    expect(() => decode(receipt()..['contract_version'] = 1), throwsStateError);
    expect(
      () => decode(receipt()..['contract_version'] = 2.0),
      throwsStateError,
    );
  });
  test('unqualified or inconsistent flags never enable edit/delete/create', () {
    for (final key in ['can_create', 'can_edit_saved', 'can_delete_saved']) {
      expect(
        () => decode(receipt(enabled: false)..[key] = true),
        throwsStateError,
      );
      expect(() => decode(receipt()..['can_mutate'] = false), throwsStateError);
      expect(() => decode(receipt()..[key] = 'true'), throwsStateError);
    }
  });
  test('only the six qualified reads use the preserved read endpoint', () {
    for (final action in [
      'targets',
      'list',
      'site_history',
      'detail',
      'archive_payload',
      'archive',
    ]) {
      expect(
        siteOrderEndpoint64(action, outgoing: false),
        'site-order-workflow',
      );
    }
    for (final action in [
      'prepare',
      'original_status',
      'original_bytes',
      'share_confirmed',
      'preview_approval',
    ]) {
      expect(
        siteOrderEndpoint64(action, outgoing: true),
        'site-order-workflow-write64/outgoing',
      );
    }
  });
}
