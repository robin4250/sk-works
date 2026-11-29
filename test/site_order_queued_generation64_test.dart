import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:sk_works/features/sites/site_order_queued_generation64.dart';
import 'support/site_order_saved_fixture64.dart';

Map<String, dynamic> queuedPreviewFixture64() {
  final ctx = savedContextFixture64();
  final body = Map<String, dynamic>.from(ctx['body'] as Map)
    ..['kind'] = 'acceptance';
  return {
    'kind': 'queued_generation',
    'package_id': savedId64(20),
    'preview_id': savedId64(21),
    'expected_prior_job_id': savedId64(22),
    'body_hash': 'a' * 64,
    'source_hash': 'b' * 64,
    'render_hash': 'c' * 64,
    'seal_hash': 'd' * 64,
    'body': body,
    'own_seal': {'snapshot': <String, dynamic>{}, 'seal_hash': 'd' * 64},
  };
}

void main() {
  Map<String, dynamic> decode(Map<String, dynamic> p) =>
      siteOrderQueuedPreview64(
        p,
        packageId: savedId64(20),
        companyId: savedContextFixture64()['company_id'] as String,
      );
  test(
    'queued preview exact10 is a copied generation review, not approval',
    () {
      final p = queuedPreviewFixture64();
      final out = decode(p);
      (p['body'] as Map)['work_name'] = 'changed after decoding';
      expect(
        (out['body'] as Map)['work_name'],
        isNot('changed after decoding'),
      );
      expect(out.containsKey('decision_id'), false);
    },
  );
  for (final key in queuedPreviewFixture64().keys) {
    test('queued preview rejects missing $key', () {
      final p = queuedPreviewFixture64()..remove(key);
      expect(() => decode(p), throwsStateError);
    });
  }
  for (final key in ['package_id', 'preview_id', 'expected_prior_job_id']) {
    test('queued preview rejects foreign or invalid $key', () {
      final p = queuedPreviewFixture64();
      p[key] = key == 'package_id' ? savedId64(90) : 'bad';
      expect(() => decode(p), throwsStateError);
    });
  }
  test('queued preview rejects old recovery mode and unknown fields', () {
    expect(
      () => decode(queuedPreviewFixture64()..['kind'] = 'reply_recovery'),
      throwsStateError,
    );
    expect(
      () => decode(queuedPreviewFixture64()..['lease_id'] = savedId64(90)),
      throwsStateError,
    );
  });
  test('queued preview binds acceptance issuer and own seal hash', () {
    for (final mode in ['order', 'issuer', 'seal', 'body-extra']) {
      final p =
          jsonDecode(jsonEncode(queuedPreviewFixture64()))
              as Map<String, dynamic>;
      if (mode == 'order') (p['body'] as Map)['kind'] = 'order';
      if (mode == 'issuer') {
        (p['body'] as Map)['issuer_company_id'] = savedId64(90);
      }
      if (mode == 'seal') (p['own_seal'] as Map)['seal_hash'] = 'e' * 64;
      if (mode == 'body-extra') {
        (p['body'] as Map)['decision_id'] = savedId64(90);
      }
      expect(() => decode(p), throwsStateError, reason: mode);
    }
  });
  test('queued process validates terminal and pending exact envelopes', () {
    final id = savedId64(20);
    final terminal = {
      'result': {
        'package_id': id,
        'status': 'recipient_stored',
        'original_receipt_id': savedId64(50),
      },
    };
    final pending = {
      'result': {
        'package_id': id,
        'status': 'approved_reply_queued',
        'job_id': savedId64(51),
      },
      'reply_processing': 'result_unknown',
      'retry_automatically': false,
    };
    expect(siteOrderQueuedOutcome64(terminal, id), terminal);
    expect(siteOrderQueuedOutcome64(pending, id), pending);
    for (final bad in [
      {...terminal, 'retry_automatically': true},
      {...pending, 'retry_automatically': true},
      {
        'result': {
          'package_id': savedId64(90),
          'status': 'recipient_stored',
          'original_receipt_id': savedId64(50),
        },
      },
      {
        'result': {
          'package_id': id,
          'status': 'generation_reconsent_confirmed',
          'original_receipt_id': savedId64(50),
        },
      },
      {
        'result': {
          'package_id': id,
          'status': 'recipient_stored',
          'original_receipt_id': savedId64(50),
          'job_id': savedId64(51),
        },
      },
    ]) {
      expect(() => siteOrderQueuedOutcome64(bad, id), throwsStateError);
    }
  });
}
