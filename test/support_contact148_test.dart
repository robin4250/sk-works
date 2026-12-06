import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sk_works/features/support/support_contact_page148.dart';

class ContactGateway extends SupportContactGateway148 {
  final events = StreamController<void>.broadcast(sync: true);
  Future<SupportContact148> result = Future.value(
    const SupportContact148(
      companyName: '仮名事務所',
      personName: '仮名 担当者',
      phone: '09000000000',
    ),
  );
  @override
  Stream<void> get identityChanges => events.stream;
  @override
  Future<SupportContact148> load() => result;
}

void main() {
  Map<String, Object?> payload() => {
    'protocol': 'sko-support-contact-v1',
    'actor_id': 'actor',
    'session_id': 'sid',
    'company_id': 'company',
    'sub_id': 'sub',
    'company_name': '仮名事務所',
    'person_name': '仮名 担当者',
    'phone': '09000000000',
  };
  SupportContact148 parse(Object? value) => SupportContact148.parse(
    value,
    actor: 'actor',
    sid: 'sid',
    company: 'company',
    sub: 'sub',
  );
  test(
    'contact response requires the exact actor session company and sub ID',
    () {
      expect(parse(payload()).personName, '仮名 担当者');
      for (final key in ['actor_id', 'session_id', 'company_id', 'sub_id']) {
        expect(
          () => parse({...payload(), key: 'other'}),
          throwsFormatException,
        );
      }
    },
  );
  test(
    'employee personal fields and missing contact contract are rejected',
    () {
      expect(
        () => parse({...payload(), 'birth_date': '2000-01-01'}),
        throwsFormatException,
      );
      expect(() => parse(payload()..remove('phone')), throwsFormatException);
    },
  );
  testWidgets(
    'support contact has only company name and phone without employee inputs',
    (tester) async {
      final gateway = ContactGateway();
      await tester.pumpWidget(
        MaterialApp(
          home: SupportContactPage148(
            companyId: 'company',
            repository: gateway,
          ),
        ),
      );
      await tester.pumpAndSettle();
      for (final text in ['仮名事務所', '仮名 担当者', '09000000000']) {
        expect(find.text(text), findsOneWidget);
      }
      for (final text in ['生年月日', '住所', '血液型', '職種', '緊急連絡先', '本人の資格']) {
        expect(find.textContaining(text), findsNothing);
      }
      expect(find.byType(TextField), findsNothing);
    },
  );
  testWidgets(
    'changing accounts clears contact details and ignores the old response',
    (tester) async {
      final gateway = ContactGateway();
      final old = Completer<SupportContact148>();
      gateway.result = old.future;
      await tester.pumpWidget(
        MaterialApp(
          home: SupportContactPage148(
            companyId: 'company',
            repository: gateway,
          ),
        ),
      );
      await tester.pump();
      gateway.result = Future.error(StateError('New account unavailable'));
      gateway.events.add(null);
      await tester.pump();
      old.complete(const SupportContact148(personName: '前の担当者'));
      await tester.pumpAndSettle();
      expect(find.text('前の担当者'), findsNothing);
    },
  );
}
