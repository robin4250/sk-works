import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sk_works/features/home/friendly_home_content.dart';
import 'package:sk_works/features/home/home_attention_repository.dart';
import 'package:sk_works/features/home/home_membership_repository.dart';

void main() {
  for (final fail in [false, true]) {
    testWidgets(
      'badge retry is scoped and shows ${fail ? 'genuine failure' : 'known count'} after loading',
      (tester) async {
        final result = Completer<int>();
        var requests = 0;
        var refreshes = 0;
        var loading = false;
        var unavailable = true;
        int? count;
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: StatefulBuilder(
                builder: (context, setState) => FriendlyHomeContent(
                  identity: const HomeIdentity(
                    role: 'worker',
                    companyName: 'Fixture',
                    displayName: 'Fixture',
                  ),
                  requiredDocumentAttention: const RequiredDocumentAttention(
                    missingCount: 0,
                    missingNames: [],
                    needsLicense: false,
                    needsQualification: false,
                  ),
                  moduleEnabled: (_) => true,
                  visibleHomeKeys: const {'attendance_today'},
                  showWeatherForecast: false,
                  showTrafficGuidance: false,
                  showAttendanceReport: false,
                  attendanceUpdateCount: count,
                  attendanceUpdateUnavailable: unavailable,
                  attendanceUpdateLoading: loading,
                  onRetryAttendanceUpdate: () async {
                    requests++;
                    setState(() => loading = true);
                    try {
                      final value = await result.future;
                      setState(() {
                        count = value;
                        unavailable = false;
                      });
                    } catch (_) {
                      setState(() => unavailable = true);
                    } finally {
                      setState(() => loading = false);
                    }
                  },
                  onOpen: (_) async {},
                  onRefresh: () async {
                    refreshes++;
                  },
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final retry = find.byKey(const ValueKey('attendance-update-retry'));
        await tester.ensureVisible(retry);
        await tester.tap(retry);
        await tester.pump();
        expect(requests, 1);
        expect(refreshes, 0);
        expect(
          find.byKey(const ValueKey('attendance-update-loading')),
          findsOneWidget,
        );
        expect(tester.widget<TextButton>(retry).onPressed, isNull);
        if (fail) {
          result.completeError(StateError('offline'));
        } else {
          result.complete(3);
        }
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey('attendance-update-loading')),
          findsNothing,
        );
        if (fail) {
          expect(
            find.byKey(const ValueKey('attendance-update-unavailable')),
            findsOneWidget,
          );
          expect(
            find.byKey(const ValueKey('attendance-update-count')),
            findsNothing,
          );
          expect(tester.widget<TextButton>(retry).onPressed, isNotNull);
        } else {
          expect(
            find.byKey(const ValueKey('attendance-update-unavailable')),
            findsNothing,
          );
          expect(find.text('3'), findsOneWidget);
        }
        expect(tester.takeException(), isNull);
      },
    );
  }
}
