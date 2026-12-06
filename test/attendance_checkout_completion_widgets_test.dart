import 'dart:convert';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:sk_works/features/auth/secondary_reset_session_guard.dart';
import 'package:sk_works/features/attendance/employee_shift_capture58.dart';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sk_works/features/attendance/attendance_verification_page.dart';
import 'package:sk_works/features/attendance/attendance_verification_repository.dart';
import 'package:sk_works/features/attendance/attendance_shift_context.dart';
import 'package:sk_works/features/attendance/checkout_report_resume_repository.dart';
import 'package:sk_works/features/attendance/capture_verification_draft.dart';
import 'package:sk_works/features/attendance/gps_photo_capture_result.dart';

class _Repository implements AttendanceVerificationRepository {
  var inserts = 0;
  var actor = 'actor';
  bool open = true;
  final saved = <String, dynamic>{
    'id': 'end',
    'source_clock_in_id': 'start',
    'work_date': '2026-10-11',
    'site_id': null,
    'route_assignment_id': 'route',
    'confirmed_at': '2026-10-11T02:00:00Z',
  };
  AttendanceShiftContext get shift => AttendanceShiftContext(
    id: 'start',
    workerId: 'worker',
    workDate: DateTime(2026, 10, 11),
    clockIn: DateTime(2026, 10, 11, 9),
    verificationMode: 'manual',
    routeId: 'route',
  );
  @override
  SecondaryResetSessionGuard? captureDeferredRead139({void Function()? onInvalidated}) {
    Session current() {
      String part(Object v) => base64Url.encode(utf8.encode(jsonEncode(v))).replaceAll('=', '');
      return Session.fromJson({
        'access_token': '${part({'alg': 'HS256'})}.${part({'sub': actor, 'role': 'authenticated', 'session_id': 'fixture-checkout-session', 'exp': DateTime.now().millisecondsSinceEpoch ~/ 1000 + 3600})}.synthetic',
        'refresh_token': 'fixture', 'token_type': 'bearer', 'expires_in': 3600,
        'user': {'id': actor, 'aud': 'authenticated', 'created_at': '2026-10-01T00:00:00Z'},
      })!;
    }
    return SecondaryResetSessionGuard(currentSession: current, changes: const Stream.empty(), onInvalidated: onInvalidated);
  }
  @override
  Future<String> captureCompanyId() async => 'company';
  @override
  String? get userId => actor;
  @override
  Future<List<Map<String, dynamic>>> loadWorkers() async => [
    {'id': 'worker', 'name': 'Worker'},
  ];
  @override
  Future<List<Map<String, dynamic>>> loadSites() async => [];
  @override
  Future<List<Map<String, dynamic>>> loadRecent({int limit = 20}) async => [];
  @override
  Future<Map<String, dynamic>> loadAttendanceSelectionWorkspace() async => {
    'selection': {'mode': 'manual', 'route_assignment_id': 'route'},
  };
  @override
  Future<HomeAttendanceStatus> loadHomeAttendanceStatus() async =>
      HomeAttendanceStatus(
        phase: open
            ? HomeAttendancePhase.working
            : HomeAttendancePhase.finished,
        selectedRouteId: 'route',
        selectedRouteName: 'Route',
        openShifts: open ? [shift] : [],
      );
  @override
  Future<bool> canManageAttendance() async => false;
  @override
  Future<EmployeeShiftCaptureCapability58?> loadEmployeeShiftCapability58() async => null;
  @override
  Future<CaptureVerificationDraft?> loadPendingCaptureDraft() async => null;
  @override
  Future<Map<String, dynamic>> createVerification({
    required String workerId,
    String? siteId,
    required String eventType,
    required String verificationMode,
    EmployeeShiftKind58 workCategory = EmployeeShiftKind58.day,
    double? latitude,
    double? longitude,
    double? accuracyM,
    double? distanceToSiteM,
    required String proximityStatus,
    Uint8List? photoBytes,
    String? photoFilename,
    String? note,
    AttendanceShiftContext? shift,
    GpsPhotoCaptureResult? capture,
    void Function(CaptureVerificationDraft)? onCaptureDraftPrepared,
  }) async {
    expect(eventType, 'clock_out');
    expect(shift?.id, 'start');
    inserts++;
    open = false;
    return saved;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Future<void> revealControl(WidgetTester tester, Finder control) async {
  final vertical = find.descendant(of: find.byType(ListView).first,
    matching: find.byWidgetPredicate((widget) => widget is Scrollable &&
      widget.axisDirection == AxisDirection.down)).first;
  if (control.evaluate().isEmpty) {
    tester.state<ScrollableState>(vertical).position.jumpTo(0);
    await tester.pumpAndSettle();
  }
  await tester.scrollUntilVisible(control, 180, scrollable: vertical, maxScrolls: 30);
  await tester.ensureVisible(control);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
    'manual saved checkout survives failed report opening and then returns home without reinsertion',
    (tester) async {
      final repository = _Repository();
      var reports = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => AttendanceVerificationPage(
                      initialEventType: 'clock_out',
                      repository: repository,
                      openSavedReport: (context, saved) async {
                        expect(saved, repository.saved);
                        reports++;
                        if (reports == 1) {
                          throw StateError('report temporarily unavailable');
                        }
                      },
                    ),
                  ),
                ),
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      await revealControl(tester, find.text('退勤を確定'));
      await tester.tap(find.text('退勤を確定'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.byKey(const ValueKey('clock-in-confirm139')));
    await tester.pumpAndSettle();
      expect(repository.inserts, 1);
      expect(reports, 1);
      expect(find.textContaining('退勤は記録済みです'), findsOneWidget);
      await revealControl(tester, find.text('日報を再開'));
      await tester.tap(find.text('日報を再開'));
      await tester.pumpAndSettle();
      expect(repository.inserts, 1);
      expect(reports, 2);
      expect(find.text('Open'), findsOneWidget);
    },
  );
  testWidgets('returning without reporter registration keeps saved checkout resumable without reinsertion', (tester) async {
    final repository = _Repository();
    final reportReader = _ReportReader();
    await tester.pumpWidget(MaterialApp(home: Builder(builder: (context) => Scaffold(
      body: TextButton(onPressed: () => Navigator.of(context).push(MaterialPageRoute(
        builder: (_) => AttendanceVerificationPage(initialEventType: 'clock_out',
          repository: repository, reportResumeRepository: reportReader,
          openSavedReport: (_, saved) async {}))), child: const Text('Open'))))));
    await tester.tap(find.text('Open')); await tester.pumpAndSettle();
    await revealControl(tester, find.text('退勤を確定')); await tester.tap(find.text('退勤を確定'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.byKey(const ValueKey('clock-in-confirm139')));
    await tester.pumpAndSettle();
    expect(repository.inserts, 1); expect(reportReader.reads, 1);
    expect(find.text('日報を再開'), findsOneWidget);
    expect(find.textContaining('日報の登録と報告者サインを完了してください'), findsOneWidget);
    reportReader.reporter = true;
    await revealControl(tester, find.text('日報を再開')); await tester.tap(find.text('日報を再開'));
    await tester.pumpAndSettle();
    expect(repository.inserts, 1); expect(reportReader.reads, 2);
    expect(find.text('Open'), findsOneWidget);
    expect(reportReader.responsible, false);
    expect(tester.takeException(), isNull);
  });
  testWidgets('failed saved-report verification keeps the same closed shift and offers retry', (tester) async {
    final repository = _Repository();
    final reportReader = _ReportReader()..fail = true;
    await tester.pumpWidget(MaterialApp(home: AttendanceVerificationPage(initialEventType: 'clock_out',
      repository: repository, reportResumeRepository: reportReader,
      openSavedReport: (_, saved) async {})));
    await tester.pumpAndSettle();
    await revealControl(tester, find.text('退勤を確定')); await tester.tap(find.text('退勤を確定'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.byKey(const ValueKey('clock-in-confirm139')));
    await tester.pumpAndSettle();
    expect(repository.inserts, 1); expect(find.text('日報を再開'), findsOneWidget);
    expect(find.textContaining('退勤は記録済みです。日報を開けませんでした'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets('zero open shifts cannot create another checkout', (
    tester,
  ) async {
    final repository = _Repository()..open = false;
    await tester.pumpWidget(
      MaterialApp(
        home: AttendanceVerificationPage(
          initialEventType: 'clock_out',
          repository: repository,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await revealControl(tester, find.text('退勤を確定'));
    final button = tester.widget<ButtonStyleButton>(
      find.ancestor(
        of: find.text('退勤を確定'),
        matching: find.byWidgetPredicate((w) => w is ButtonStyleButton),
      ),
    );
    expect(button.onPressed, isNull);
    expect(repository.inserts, 0);
  });
  testWidgets(
    'archived clock-in keeps pending on back, then allows an explicit fresh start without inserting',
    (tester) async {
      final repository = ArchivedRepository()..open = false;
      await tester.pumpWidget(
        MaterialApp(
          home: AttendanceVerificationPage(
            initialEventType: 'clock_in',
            repository: repository,
          ),
        ),
      );
      await tester.pumpAndSettle();
      await revealControl(tester, find.text('同じ撮影記録で再確認'));
      await tester.pump();
      expect(find.text('同じ撮影記録で再確認').hitTestable(), findsOneWidget);
      await tester.tap(find.text('同じ撮影記録で再確認'));
      // Saving remains locked while the confirmation dialog is awaiting an answer.
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('以前の出勤は履歴化されています'), findsOneWidget);
      await tester.tap(find.text('戻る'));
      await tester.pumpAndSettle();
      expect(repository.acknowledged, isFalse);
      expect(repository.inserts, 0);
      await revealControl(tester, find.text('同じ撮影記録で再確認'));
      await tester.pump();
      expect(find.text('同じ撮影記録で再確認').hitTestable(), findsOneWidget);
      await tester.tap(find.text('同じ撮影記録で再確認'));
      // Saving remains locked while the confirmation dialog is awaiting an answer.
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(find.text('新しい出勤を始める'));
      await tester.pumpAndSettle();
      expect(repository.acknowledged, isTrue);
      expect(repository.inserts, 0);
      expect(find.text('同じ撮影記録で再確認'), findsNothing);
      expect(find.text('出勤を確定'), findsOneWidget);
    },
  );
}

class ArchivedRepository extends _Repository {
  final draft = CaptureVerificationDraft({
    'event_type': 'clock_in',
    'company_id': 'company',
    'worker_id': 'worker',
    'created_by': 'actor',
    'route_assignment_id': 'route',
    'site_id': null,
    'verification_mode': 'location_photo',
    'capture_contract_version': 1,
    'photo_storage_path': 'old.jpg',
  });
  bool acknowledged = false;
  @override
  Future<CaptureVerificationDraft?> loadPendingCaptureDraft() async =>
      acknowledged ? null : draft;
  @override
  Future<Map<String, dynamic>> submitCaptureDraft(
    CaptureVerificationDraft d,
  ) async => throw const ArchivedCaptureVerification({});
  @override
  Future<void> acknowledgeArchivedCaptureDraft(
    CaptureVerificationDraft d,
  ) async {
    expect(d.id, draft.id);
    acknowledged = true;
  }
}

class _ReportReader implements CheckoutReportResumeRepository {
  bool reporter = false, responsible = false, fail = false;
  int reads = 0;
  @override Future<CheckoutReportResumeTarget> inspectSavedCheckout(Map<String, dynamic> saved) async {
    reads++;
    if (fail) throw StateError('synthetic read unavailable');
    return CheckoutReportResumeTarget(companyId: 'company', workerId: 'worker',
      workDate: DateTime(2026,10,11), sourceClockInIds: const ['start'],
      clockOutIds: const ['end'], sourceClockInId: 'start', clockOutId: 'end', routeId: 'route',
      state: reporter ? CheckoutReportState.partialSignature : CheckoutReportState.missing,
      reporterSignatureSaved: reporter, responsibleSignatureSaved: responsible);
  }
  @override dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
