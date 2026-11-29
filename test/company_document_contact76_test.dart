import 'package:flutter_test/flutter_test.dart';
import 'package:sk_works/domain/company_document_contact.dart';

void main() {
  test(
    'canonical JSON contact section handles legal fullwidth separators and worst-case escaping',
    () {
      final values = [
        CompanyDocumentContact(label: '会社　ホームページ', value: 'v' * 160),
        CompanyDocumentContact(label: '"' * 24, value: '\\' * 160),
      ];
      final user = '工' * 600;
      final merged = CompanyDocumentContact.notesWithContacts(user, values);
      expect(CompanyDocumentContact.notesWithContacts(merged, values), merged);
      expect(CompanyDocumentContact.notesWithContacts(merged, const []), user);
      expect(
        CompanyDocumentContact.displayedNotes(merged),
        contains('会社　ホームページ　${'v' * 160}'),
      );
      expect(merged.runes.length, lessThanOrEqualTo(1600));
    },
  );
  test(
    'note markers inside contact values and hand-written notes cannot erase or duplicate content',
    () {
      const user = 'ユーザーの備考\n【発行会社の連絡先】\n任意の文章\n【連絡先ここまで】';
      final forged = '本文\n\n【発行会社の連絡先 #${'a' * 64}】\n元の文章\n【連絡先ここまで】';
      final generated = CompanyDocumentContact.notesWithContacts(forged, const [
        CompanyDocumentContact(label: 'HP', value: 'https://sumida.cc'),
      ]);
      expect(
        CompanyDocumentContact.notesWithContacts(generated, const [
          CompanyDocumentContact(label: 'HP', value: 'https://sumida.cc'),
        ]),
        generated,
      );
      expect(
        CompanyDocumentContact.notesWithContacts(generated, const []),
        forged,
      );
      const contacts = [
        CompanyDocumentContact(
          label: 'URL',
          value: 'https://example.invalid/【発行会社の連絡先】',
        ),
      ];
      final once = CompanyDocumentContact.notesWithContacts(user, contacts);
      expect(CompanyDocumentContact.notesWithContacts(once, contacts), once);
      expect(CompanyDocumentContact.notesWithContacts(once, const []), user);
      expect(CompanyDocumentContact.notesWithContacts(user, const []), user);
      expect(CompanyDocumentContact.displayedNotes(once), isNot(contains('#')));
      expect(
        CompanyDocumentContact.displayedNotes(once),
        contains(contacts.single.value),
      );
      final tampered = once.replaceFirst(
        'https://example.invalid/',
        'https://changed.invalid/',
      );
      expect(
        CompanyDocumentContact.notesWithContacts(tampered, const []),
        tampered,
      );
    },
  );
  test(
    'contact note section preserves 600 user characters and does not duplicate',
    () {
      final user = '工' * 600;
      final contacts = [
        CompanyDocumentContact(label: 'HP', value: 'v' * 160),
        CompanyDocumentContact(label: 'LINE', value: 'l' * 160),
      ];
      final merged = CompanyDocumentContact.notesWithContacts(user, contacts);
      expect(merged.startsWith(user), isTrue);
      expect(merged.length, lessThanOrEqualTo(1600));
      expect(
        CompanyDocumentContact.notesWithContacts(merged, contacts),
        merged,
      );
      expect(CompanyDocumentContact.notesWithContacts(merged, const []), user);
      expect(
        CompanyDocumentContact.displayedNotes(
          CompanyDocumentContact.notesWithContacts(merged, const [
            CompanyDocumentContact(label: 'new', value: 'updated'),
          ]),
        ),
        contains('new　updated'),
      );
    },
  );
  test('optional contacts are canonical business-only label/value pairs', () {
    expect(CompanyDocumentContact.parse(null), isEmpty);
    expect(CompanyDocumentContact.parse([]), isEmpty);
    expect(
      CompanyDocumentContact.parse([
        {'label': '  ', 'value': ''},
      ]),
      isEmpty,
    );
    final items = CompanyDocumentContact.parse([
      {'label': ' ホームページ ', 'value': ' https://sumida.cc '},
    ]);
    expect(items.single.toJson(), {
      'label': 'ホームページ',
      'value': 'https://sumida.cc',
    });
    expect(items.single.displayLine, 'ホームページ　https://sumida.cc');
  });
  test(
    'invalid partial, extra-key, private-payload and unbounded contacts are rejected',
    () {
      for (final value in [
        {},
        [null],
        [
          {'label': 'email', 'value': ''},
        ],
        [
          {'label': '', 'value': 'abc'},
        ],
        [
          {'label': 'a', 'value': 'b', 'public': true},
        ],
        List.filled(3, {'label': 'a', 'value': 'b'}),
        [
          {'label': 'x' * 25, 'value': 'b'},
        ],
        [
          {'label': 'x', 'value': 'y' * 161},
        ],
        [
          {'label': 'x', 'value': '\n'},
        ],
        [
          {'label': 9, 'value': 'b'},
        ],
      ]) {
        expect(
          () => CompanyDocumentContact.parse(value),
          throwsFormatException,
          reason: '$value',
        );
      }
    },
  );
  test('saved original never inherits live company or personal contacts', () {
    final live = [
      {'label': 'HP', 'value': 'https://sumida.cc'},
    ];
    expect(
      CompanyDocumentContact.forDocument(
        snapshot: {},
        draft: false,
        current: live,
      ),
      isEmpty,
    );
    expect(
      CompanyDocumentContact.forDocument(
        snapshot: {},
        draft: true,
        current: live,
      ).single.value,
      'https://sumida.cc',
    );
    expect(
      CompanyDocumentContact.forDocument(
        snapshot: {'company_document_contacts': []},
        draft: true,
        current: live,
      ),
      isEmpty,
    );
    final frozen = {
      'company_document_contacts': [
        {'label': 'old', 'value': 'saved'},
      ],
    };
    expect(
      CompanyDocumentContact.forDocument(
        snapshot: frozen,
        draft: false,
        current: live,
      ).single.value,
      'saved',
    );
  });
}
