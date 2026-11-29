import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sk_works/main.dart';

void main() {
  testWidgets(
    'warm malformed recipient fails closed; OAuth callback leaves current screen intact',
    (tester) async {
      final links = StreamController<Uri>.broadcast();
      var lookups = 0;
      await tester.pumpWidget(
        NativeEmployeeInvitationReceiver(
          links: links.stream,
          lookup: (_) async {
            lookups++;
            return null;
          },
          initialChild: const MaterialApp(home: Text('current session')),
        ),
      );
      links.add(Uri.parse('com.skworks.sko://login-callback/?code=opaque'));
      await tester.pump();
      expect(find.text('current session'), findsOneWidget);
      expect(lookups, 0);
      links.add(
        Uri.parse(
          'com.skworks.sko://login-callback/employee-registration?guide_invite=bad',
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(UnavailableInvitationApp), findsOneWidget);
      expect(find.text('current session'), findsNothing);
      expect(lookups, 0);
      await tester.pumpWidget(const SizedBox());
      unawaited(links.close());
    },
  );
  testWidgets(
    'expired exact recipient looks up once and cannot fall into generic registration',
    (tester) async {
      final links = StreamController<Uri>.broadcast();
      var lookups = 0;
      await tester.pumpWidget(
        NativeEmployeeInvitationReceiver(
          links: links.stream,
          lookup: (_) async {
            lookups++;
            return null;
          },
          initialChild: const MaterialApp(home: Text('ordinary')),
        ),
      );
      final uri = Uri.parse(
        'com.skworks.sko://login-callback/employee-registration?guide_invite=00000000-0000-4000-8000-000000000001',
      );
      links.add(uri);
      await tester.pumpAndSettle();
      expect(find.byType(UnavailableInvitationApp), findsOneWidget);
      expect(lookups, 1);
      links.add(uri);
      await tester.pumpAndSettle();
      expect(lookups, 1);
      await tester.pumpWidget(const SizedBox());
      unawaited(links.close());
    },
  );
}
