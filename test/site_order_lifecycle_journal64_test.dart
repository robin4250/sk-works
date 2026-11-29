import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sk_works/features/sites/site_order_lifecycle_journal64.dart';
import 'package:sk_works/features/sites/site_order_outgoing_journal.dart';

String id(int n) => '64000000-0000-4000-8000-${n.toString().padLeft(12, '0')}';
SiteOrderPendingPrepare entry(int n) => SiteOrderPendingPrepare(
  siteId: id(3),
  tradeId: id(4),
  documentId: id(n),
  localId: id(n + 1),
  requestId: id(n + 2),
  sessionId: id(5),
);
Map<String, dynamic> pending({String kind = 'revise'}) => {
  'order_id': id(6),
  'request_id': id(7),
  'kind': kind,
  'expected_revision': 1,
  'session_id': id(5),
  'prepare': kind == 'revise' ? entry(30).toJson() : null,
  'connection_fingerprint': kind == 'revise' ? 'a' * 64 : null,
  'old_reference': {
    'site_id': id(3),
    'document_id': id(10),
    'operation_id': id(11),
    'shared': false,
  },
};
void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));
  test(
    'pending change survives a new instance and stores only identifiers',
    () async {
      await SiteOrderLifecycleJournal64().begin(id(1), id(2), pending());
      final value = await SiteOrderLifecycleJournal64().read(
        id(1),
        id(2),
        id(6),
      );
      expect(value, pending());
      expect(jsonEncode(value), isNot(contains('body')));
      expect(
        await SiteOrderLifecycleJournal64().read(id(8), id(2), id(6)),
        isNull,
      );
    },
  );
  test(
    'unknown change cannot be overwritten by another request or delete',
    () async {
      final a = SiteOrderLifecycleJournal64(),
          b = SiteOrderLifecycleJournal64();
      await a.begin(id(1), id(2), pending());
      await expectLater(
        b.begin(id(1), id(2), pending(kind: 'delete')),
        throwsStateError,
      );
      await expectLater(
        b.resolve(id(1), id(2), id(6), id(99)),
        throwsStateError,
      );
      expect(await a.read(id(1), id(2), id(6)), isNotNull);
    },
  );
  test('concurrent begin persists exactly one pending change', () async {
    final j = SiteOrderLifecycleJournal64();
    final outcomes = await Future.wait([
      j.begin(id(1), id(2), pending()).then((_) => true, onError: (_) => false),
      j.begin(id(1), id(2), pending()).then((_) => true, onError: (_) => false),
    ]);
    expect(outcomes.where((x) => x).length, 1);
  });
  test('different request cannot clear retained pending state', () async {
    final j = SiteOrderLifecycleJournal64();
    await j.begin(id(1), id(2), pending());
    await expectLater(j.resolve(id(1), id(2), id(6), id(99)), throwsStateError);
    await j.resolve(id(1), id(2), id(6), id(7));
    expect(await j.read(id(1), id(2), id(6)), isNull);
  });
  test('malformed or sensitive extra persisted fields fail closed', () async {
    final value = pending()..['body'] = {'secret': 'not permitted'};
    await expectLater(
      SiteOrderLifecycleJournal64().begin(id(1), id(2), value),
      throwsStateError,
    );
  });
  test(
    'legacy seven-field journal stays readable but new writes require old identity',
    () async {
      final legacy = pending()..remove('old_reference');
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        'sko.site_order.lifecycle_pending.v1.${id(1)}.${id(2)}.${id(6)}',
        jsonEncode(legacy),
      );
      expect(
        await SiteOrderLifecycleJournal64().read(id(1), id(2), id(6)),
        legacy,
      );
      await expectLater(
        SiteOrderLifecycleJournal64().begin(id(9), id(2), legacy),
        throwsStateError,
      );
    },
  );
  test(
    'captured old reference rejects finance, scope replacement and successor alias',
    () async {
      for (final old in [
        {
          ...pending()['old_reference'] as Map,
          'body': {'amount': 1},
        },
        {...pending()['old_reference'] as Map, 'site_id': id(90)},
        {
          ...pending()['old_reference'] as Map,
          'document_id': entry(30).documentId,
        },
        {...pending()['old_reference'] as Map, 'shared': 'false'},
      ]) {
        await expectLater(
          SiteOrderLifecycleJournal64().begin(id(1), id(2), {
            ...pending(),
            'old_reference': old,
          }),
          throwsStateError,
        );
      }
    },
  );
  test(
    'retirement marker is separate from delivery and retains original journal',
    () async {
      final outgoing = SiteOrderOutgoingJournal();
      final old = entry(10), next = entry(30);
      await outgoing.begin(id(1), id(2), old);
      await expectLater(outgoing.begin(id(1), id(2), next), throwsStateError);
      await SiteOrderLifecycleJournal64().observeRetiredReference(
        actor: id(1),
        company: id(2),
        site: id(3),
        document: old.documentId,
        order: id(6),
        request: id(7),
        newRevision: 2,
        operationState: 'revision_prepared',
      );
      expect(await outgoing.read(id(1), id(2), id(3)), isEmpty);
      await outgoing.begin(id(1), id(2), next);
      expect(
        (await outgoing.read(id(1), id(2), id(3))).single.documentId,
        next.documentId,
      );
      final prefs = await SharedPreferences.getInstance();
      expect(
        prefs
            .getKeys()
            .where((k) => k.startsWith('sko.site_order.outgoing.'))
            .length,
        2,
      );
      expect(
        prefs.getKeys().any(
          (k) => k.startsWith('sko.site_order.delivery_recorded.'),
        ),
        isFalse,
      );
      await expectLater(outgoing.begin(id(1), id(2), old), throwsStateError);
    },
  );
  test('retirement markers never affect another company or actor', () async {
    final j = SiteOrderLifecycleJournal64();
    await j.observeRetiredReference(
      actor: id(1),
      company: id(2),
      site: id(3),
      document: id(10),
      order: id(6),
      request: id(7),
      newRevision: 2,
      operationState: 'issuer_listing_hidden',
    );
    final p = await SharedPreferences.getInstance();
    expect(siteOrderRetiredDocuments64(p, id(1), id(2), id(3)), {id(10)});
    expect(siteOrderRetiredDocuments64(p, id(9), id(2), id(3)), isEmpty);
    expect(siteOrderRetiredDocuments64(p, id(1), id(9), id(3)), isEmpty);
  });
  test(
    'conflicting marker cannot overwrite prior confirmed cancellation',
    () async {
      final j = SiteOrderLifecycleJournal64();
      Future<void> save(String request) => j.observeRetiredReference(
        actor: id(1),
        company: id(2),
        site: id(3),
        document: id(10),
        order: id(6),
        request: request,
        newRevision: 2,
        operationState: 'revision_prepared',
      );
      await save(id(7));
      await save(id(7));
      await expectLater(save(id(8)), throwsStateError);
    },
  );
  test(
    'confirmed shared correction filters stale local draft without retiring server original',
    () async {
      final outgoing = SiteOrderOutgoingJournal(),
          j = SiteOrderLifecycleJournal64();
      final old = entry(10);
      await outgoing.begin(id(1), id(2), old);
      await j.observeSharedChange(
        actor: id(1),
        company: id(2),
        site: id(3),
        document: old.documentId,
        order: id(6),
        request: id(7),
        newRevision: 2,
        operationState: 'revision_prepared',
      );
      final prefs = await SharedPreferences.getInstance();
      expect(siteOrderRetiredDocuments64(prefs, id(1), id(2), id(3)), isEmpty);
      expect(siteOrderSharedLifecycleDocuments64(prefs, id(1), id(2), id(3)), {
        old.documentId,
      });
      expect(await outgoing.read(id(1), id(2), id(3)), isEmpty);
      await outgoing.begin(id(1), id(2), entry(30));
      expect(
        prefs.getKeys().any(
          (k) => k.startsWith('sko.site_order.delivery_recorded.'),
        ),
        isFalse,
      );
    },
  );
}
