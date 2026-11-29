import 'dart:convert';
import 'dart:typed_data';
import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sk_works/features/people/own_form105.dart';
import 'package:sk_works/features/people/tablet_receipt107_page.dart';

void main() {
  final original = Uint8List.fromList(utf8.encode('%PDF-test-only-original'));
  Map<String, dynamic> begin() => {
    'contract_version': 1,
    'company_id': 'company',
    'worker_id': 'worker',
    'requirement_id': 'requirement',
    'revision': 0,
    'binding_revision': 2,
    'template_version': 3,
    'template_id': 'template',
    'source_asset_id': 'asset',
    'source_sha256': sha256.convert(original).toString(),
    'name': '動作確認書式',
    'layout': [
      for (final id in ['company', 'name', 'optional', 'fixed'])
        {
          'id': id,
          'page': 1,
          'kind': 'text',
          'x': 10,
          'y': 10,
          'width': 80,
          'height': 20,
          'font_size': 10,
          'text': id == 'fixed' ? '固定の条文' : '古い既定値',
        },
    ],
    'page_geometry': [
      {'width': 595, 'height': 842},
    ],
    'field_policy': {
      'reviewed': true,
      'signer_roles': ['employee'],
      'guarantor_id_required': false,
      'fields': [
        {
          'key': 'company',
          'label': '会社名',
          'owner': 'company',
          'kind': 'text',
          'required': true,
          'autofill_source': 'company.name',
        },
        {
          'key': 'name',
          'label': '氏名',
          'owner': 'employee',
          'kind': 'text',
          'required': true,
          'autofill_source': 'worker.name',
        },
        {
          'key': 'optional',
          'label': '任意欄',
          'owner': 'employee',
          'kind': 'text',
          'required': false,
        },
      ],
    },
    'autofill': {'company.name': '検証会社', 'worker.name': '検証本人'},
    'values': <String, String>{},
  };
  OwnForm105 parse(Map<String, dynamic> row) => OwnForm105.parse(
    row,
    companyId: 'company',
    workerId: 'worker',
    requirementId: 'requirement',
  );
  test(
    'approved own mapping autofills, missing is blank, fixed clause is immutable',
    () {
      final form = parse(begin());
      expect(form.initialValues, {
        'company': '検証会社',
        'name': '検証本人',
        'optional': '',
      });
      final filled = form.filled(form.initialValues);
      expect(filled.firstWhere((e) => e.id == 'fixed').text, '固定の条文');
      expect(filled.firstWhere((e) => e.id == 'optional').text, '');
      expect(form.fields.first.editable, isFalse);
    },
  );
  test(
    'company value cannot be altered and employee input remains editable',
    () {
      final form = parse(begin());
      expect(
        () => form.validated({...form.initialValues, 'company': '別会社'}),
        throwsFormatException,
      );
      expect(
        form.validated({...form.initialValues, 'name': '本人が補足'})['name'],
        '本人が補足',
      );
    },
  );
  test('wrong company or worker cannot become an input form', () {
    expect(
      () => parse({...begin(), 'company_id': 'other'}),
      throwsFormatException,
    );
    expect(
      () => parse({...begin(), 'worker_id': 'other'}),
      throwsFormatException,
    );
  });
  test('original exact bytes are pinned before preview', () {
    final form = parse(begin());
    form.verifyOriginal(original);
    expect(
      () => form.verifyOriginal(Uint8List.fromList([...original, 32])),
      throwsFormatException,
    );
  });
  test('unreviewed unknown duplicated field configuration is blocked', () {
    final row = begin();
    (row['field_policy'] as Map)['reviewed'] = false;
    expect(() => parse(row), throwsFormatException);
    final unknown = begin();
    (((unknown['field_policy'] as Map)['fields']) as List).add({
      'key': 'unknown',
      'label': '不明',
      'owner': 'employee',
      'kind': 'text',
      'required': false,
    });
    expect(() => parse(unknown), throwsFormatException);
    final duplicate = begin();
    final fields = ((duplicate['field_policy'] as Map)['fields']) as List;
    fields.add(fields.first);
    expect(() => parse(duplicate), throwsFormatException);
  });
  test('company stamps do not broaden employee asset access', () {
    final row = begin();
    (row['layout'] as List).add({
      'id': 'stamp',
      'kind': 'stamp',
      'asset_id': 'company-seal',
      'page': 1,
      'x': 10,
      'y': 50,
      'width': 20,
      'height': 20,
      'font_size': 10,
    });
    expect(() => parse(row), throwsFormatException);
  });
  test('dates and money reject malformed values', () {
    OwnFormField105 f(String kind) => OwnFormField105({
      'key': 'f',
      'label': '項目',
      'owner': 'employee',
      'kind': kind,
      'required': true,
    });
    expect(f('date').validate('2026-02-30'), isNotNull);
    expect(f('date').validate('2026-02-28'), isNull);
    expect(f('money').validate('4,500'), isNotNull);
    expect(f('money').validate('4500'), isNull);
  });
  test('provisional stage requires fresh company iPad signature', () {
    expect(ownFormStageLabel105('provisionally_signed'), '仮登録済み・会社で本サイン待ち');
    expect(ownFormStageLabel105('needs_reconfirmation'), contains('再確認'));
    expect(ownFormStageLabel105('unknown'), '登録状況を確認');
  });
  test(
    'tablet stages merge only exact current immutable version and remain pending for other signers',
    () {
      final forms = [
        {
          'requirement_id': 'r',
          'version_id': 'v2',
          'name': '書類',
          'stage': 'provisionally_signed',
        },
      ];
      final old = mergeTabletWorkspace107(forms, [
        {
          'requirement_id': 'r',
          'version_id': 'v1',
          'handoff_id': 'h1',
          'receipt_id': 'old',
          'stage': 'finally_registered',
        },
      ]);
      expect(old.single['stage'], 'provisionally_signed');
      final current = mergeTabletWorkspace107(forms, [
        {
          'requirement_id': 'r',
          'version_id': 'v2',
          'handoff_id': 'h2',
          'receipt_id': 'current',
          'stage': 'employee_signed_waiting_other_signers',
        },
      ]);
      expect(current.single['stage'], 'employee_signed_waiting_other_signers');
      expect(current.single['handoff_id'], 'h2');
      expect(
        () => mergeTabletWorkspace107(forms, [
          {
            'requirement_id': 'r',
            'version_id': 'v2',
            'handoff_id': 'h',
            'stage': 'unknown',
          },
        ]),
        throwsFormatException,
      );
    },
  );
  test(
    'saved receipt PDF requires exact company worker and byte hash including MIME base64',
    () {
      final row = <String, dynamic>{
        'contract_version': 1,
        'company_id': 'company',
        'worker_id': 'worker',
        'receipt_id': 'receipt',
        'pdf_base64': base64Encode(original).replaceAllMapped(
          RegExp(r'.{10}'),
          (m) => m[0]! + String.fromCharCode(10),
        ),
        'pdf_sha256': sha256.convert(original).toString(),
        'manifest': <String, dynamic>{},
        'manifest_sha256': 'a' * 64,
        'stage': 'employee_signed_waiting_other_signers',
      };
      expect(
        verifiedTabletReceipt107(row, companyId: 'company', workerId: 'worker'),
        original,
      );
      expect(
        () => verifiedTabletReceipt107(
          {...row, 'pdf_sha256': 'b' * 64},
          companyId: 'company',
          workerId: 'worker',
        ),
        throwsFormatException,
      );
      expect(
        () => verifiedTabletReceipt107(
          row,
          companyId: 'other',
          workerId: 'worker',
        ),
        throwsFormatException,
      );
    },
  );
  test(
    'trusted-render pending is supported and old handoff cannot override unknown age',
    () {
      final tasks = [
        {
          'requirement_id': 'r',
          'version_id': 'v',
          'stage': 'needs_age_confirmation',
          'available': false,
        },
      ];
      final old = [
        {
          'requirement_id': 'r',
          'version_id': 'v',
          'handoff_id': 'h',
          'stage': 'finally_registered',
        },
      ];
      expect(
        mergeTabletWorkspace107(tasks, old).single['stage'],
        'needs_age_confirmation',
      );
      final pending = mergeTabletWorkspace107(
        [
          {...tasks.single, 'stage': 'provisionally_signed'},
        ],
        [
          {...old.single, 'stage': 'awaiting_trusted_render'},
        ],
      );
      expect(pending.single['stage'], 'awaiting_trusted_render');
      expect(
        ownFormStageLabel105('awaiting_trusted_render'),
        '本サイン済み・保存結果の確認待ち',
      );
    },
  );
  test(
    'editable choice starts from approved template default and preserves changes',
    () {
      final field = OwnFormField105({
        'key': 'sex',
        'label': '性別',
        'owner': 'employee',
        'kind': 'choice',
        'required': false,
        'options': ['男', '女'],
      });
      expect(field.initial({}, {}, layoutText: '男'), '男');
      expect(field.initial({'sex': '女'}, {}, layoutText: '男'), '女');
      expect(field.initial({'sex': ''}, {}, layoutText: '男'), '');
      expect(field.initial({}, {}, layoutText: '不正な値'), '');
      expect(field.editable, true);
      expect(field.validate('女'), isNull);
    },
  );
}
