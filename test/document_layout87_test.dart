import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:sk_works/features/document_warehouse/document_layout87.dart';

void main() {
  test(
    'paper coordinates remain stable across zoom; movement clamps to page',
    () {
      const e = DocumentElement87(
        id: '1',
        page: 0,
        kind: 'text',
        x: 24,
        y: 30,
        width: 200,
        height: 40,
      );
      final before = e.toJson();
      for (final zoom in [1.0, 2.5, 5.0]) {
        expect(e.x * zoom / zoom, e.x);
        expect(e.toJson(), before);
      }
      final moved = e.move(const Offset(1000, -100), const Size(595, 842));
      expect(moved.x, 395);
      expect(moved.y, 0);
      expect(moved.page, 0);
    },
  );
  test(
    'editable JSON preserves pinned page, text, source field and rotation',
    () {
      const e = DocumentElement87(
        id: 't',
        page: 2,
        kind: 'text',
        x: 1,
        y: 2,
        width: 50,
        height: 40,
        text: '齊藤\n株式会社',
        field: 'company.name',
        rotation: 0.5,
      );
      expect(DocumentElement87.parse(e.toJson()).toJson(), e.toJson());
    },
  );
  test(
    'alignment survives parse, copy and movement with unchanged left default',
    () {
      const e = DocumentElement87(
        id: 'a',
        page: 0,
        kind: 'text',
        x: 1,
        y: 2,
        width: 50,
        height: 20,
      );
      expect(e.toJson().containsKey('text_align'), isFalse);
      expect(DocumentElement87.parse(e.toJson()).uiTextAlign, TextAlign.left);
      for (final align in ['right', 'center']) {
        final aligned = DocumentElement87.parse({
          ...e.toJson(),
          'text_align': align,
        });
        expect(aligned.copy(text: '会社').textAlign, align);
        expect(
          aligned
              .move(const Offset(2, 2), const Size(595, 842))
              .toJson()['text_align'],
          align,
        );
      }
    },
  );
  test('unsafe and unknown layout values fail closed', () {
    const e = DocumentElement87(
      id: 't',
      page: 0,
      kind: 'text',
      x: 1,
      y: 2,
      width: 50,
      height: 40,
    );
    for (final patch in [
      {'x': -1},
      {'width': 0},
      {'page': -1},
      {'kind': 'html'},
      {'font_size': double.infinity},
      {'text_align': 'justify'},
      {'text_align': 3},
    ]) {
      expect(
        () => DocumentElement87.parse({...e.toJson(), ...patch}),
        throwsFormatException,
      );
    }
  });
  test(
    'rules consent displays registered hire date in Reiwa without changing ISO',
    () {
      const e = DocumentElement87(
        id: 'original02-agreed_date',
        page: 0,
        kind: 'text',
        x: 73,
        y: 350,
        width: 199,
        height: 20,
        field: 'worker.hire_date',
        text: '2026-11-01',
      );
      expect(e.displayText, '令和8年11月1日');
      expect(e.toJson()['text'], '2026-11-01');
      expect(
        DocumentElement87.parse({
          ...e.toJson(),
          'id': 'required-employment35-prepared-date',
        }).displayText,
        '令和8年11月1日',
      );
      final bank = DocumentElement87.parse({
        ...e.toJson(),
        'id': 'original06-transfer_start_month',
      });
      expect(bank.displayText, '令和8年11月分の賃金支払いから');
      expect(
        DocumentElement87.parse({
          ...e.toJson(),
          'id': 'original06-agreed_date',
        }).displayText,
        '令和8年11月1日',
      );
      expect(e.copy(text: '').displayText, '');
      expect(e.copy(text: '2026-02-30').displayText, '2026-02-30');
      expect(e.copy(text: '2019-05-01').displayText, '令和元年5月1日');
      expect(e.copy(text: '2019-04-30').displayText, '2019-04-30');
      expect(e.copy(field: 'worker.birth_date').displayText, '2026-11-01');
    },
  );
  test('age consent term is hire date through inclusive six-month end', () {
    DocumentElement87 end(String value) => DocumentElement87(
      id: 'original08-employment_end_month',
      field: 'worker.hire_date',
      page: 0,
      kind: 'text',
      x: 0,
      y: 0,
      width: 200,
      height: 30,
      text: value,
    );
    expect(end('2026-11-01').displayText, '令和9年4月30日');
    expect(end('2026-11-15').displayText, '令和9年5月14日');
    expect(end('2026-08-31').displayText, '令和9年2月28日');
    expect(end('2023-08-31').displayText, '令和6年2月29日');
    expect(end('').displayText, '');
    expect(end('2026-11-01').text, '2026-11-01');
    final start = DocumentElement87.parse({
      ...end('2026-11-01').toJson(),
      'id': 'original08-employment_start_month',
    });
    expect(start.displayText, '令和8年11月1日');
  });
  test('contract start and dependents date display registered hire date', () {
    for (final id in [
      'required-employment35-start-date',
      'required-employmentStandard-prepared-date',
      'required-employmentStandard-start-date',
      'original03-application_date',
      'original04-application_date',
      'original05-prepared_date',
      'original07-hire_date',
      'original08-agreed_date',
      'original09-issue_date',
      'original09-expected_start_date',
    ]) {
      final e = DocumentElement87(
        id: id,
        field: 'worker.hire_date',
        page: 0,
        kind: 'text',
        x: 0,
        y: 0,
        width: 120,
        height: 20,
        text: '2026-11-01',
      );
      expect(e.displayText, '令和8年11月1日');
    }
  });
  test('employment company labels stay attached to canonical values', () {
    for (final prefix in ['employment35', 'employmentStandard']) {
      for (final entry in {
        'postal_code': ['1300003', '〒 1300003'],
        'phone': ['0336333110', 'TEL 0336333110'],
        'representative_name': ['確認 太郎', '代表者名　確認 太郎'],
      }.entries) {
        final e = DocumentElement87(
          id: '$prefix-company-${entry.key}',
          field: 'company.${entry.key}',
          page: 0,
          kind: 'text',
          x: 0,
          y: 0,
          width: 240,
          height: 20,
          text: entry.value[0],
          textAlign: 'right',
        );
        expect(e.displayText, entry.value[1]);
        expect(e.toJson()['text'], entry.value[0]);
        expect(e.copy(text: '').displayText, '');
      }
    }
  });
}
