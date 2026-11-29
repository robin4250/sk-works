import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sk_works/features/attendance/attendance_shift_append_page.dart';
import 'package:sk_works/features/attendance/attendance_shift_append_repository.dart';
import 'package:sk_works/features/attendance/attendance_management_entry_access.dart';
import 'package:sk_works/features/daily_reports/signature_capture_page.dart';

const wid = '20000000-0000-4000-8000-000000000001',
    cid = '10000000-0000-4000-8000-000000000001',
    sid = '40000000-0000-4000-8000-000000000001';

class FakeShiftRepository implements AttendanceShiftAppendRepository {
  int writes = 0;
  Map<String, dynamic>? savedValues;
  bool fail = false;
  bool linePending = false;
  @override
  AttendanceManagementEntryAccess get access => throw UnimplementedError();
  @override
  Future<AttendanceShiftAppendSnapshot> snapshot(
    String workerId,
    String date,
  ) async => AttendanceShiftAppendSnapshot.fromJson(
    {
      'contract_version': 1,
      'company_id': cid,
      'worker_id': workerId,
      'work_date': date,
      'fingerprint': '0' * 32,
      'worker_name': 'Synthetic worker',
      'sites': [
        {'id': sid, 'name': 'Night site'},
      ],
      'entries': [
        {
          'id': '30000000-0000-4000-8000-000000000001',
          'company_id': cid,
          'worker_id': workerId,
          'work_date': date,
          'work_category': 'day',
          'site_name': 'Existing day site',
          'base_man_days': 1,
          'overtime_hours': 2,
          'early_hours': 1,
          'night_hours': 0,
        },
      ],
    },
    workerId: workerId,
    date: date,
  );
  @override
  Future<String> submit({
    required AttendanceShiftAppendSnapshot snapshot,
    required String operationId,
    required Map<String, dynamic> values,
    required String signerName,
    required Object signature,
  }) async {
    writes++;
    savedValues = values;
    if (linePending) throw const AttendanceLineDayPending();
    if (fail) throw StateError('unconfirmed');
    return '50000000-0000-4000-8000-000000000001';
  }
}

class NoSnapshotReadRepository extends FakeShiftRepository {
  int reads = 0;
  @override
  Future<AttendanceShiftAppendSnapshot> snapshot(
    String workerId,
    String date,
  ) async {
    reads++;
    throw StateError('No current/future HTTP should be attempted');
  }
}

void main() {
  Future<void> open(WidgetTester t, FakeShiftRepository repo) async {
    await t.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => AttendanceShiftAppendPage(
                    repository: repo,
                    workerId: wid,
                    date: DateTime(2026, 10, 15),
                  ),
                ),
              ),
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );
    await t.tap(find.text('Open'));
    await t.pumpAndSettle();
  }

  Future<void> review(WidgetTester t) async {
    await t.scrollUntilVisible(
      find.text('内容確認・署名して申請'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await t.ensureVisible(find.text('内容確認・署名して申請'));
    await t.tap(find.text('内容確認・署名して申請'));
    await t.pumpAndSettle();
  }

  testWidgets(
    'existing day remains visible and no work is written merely by opening',
    (t) async {
      final repo = FakeShiftRepository();
      await open(t, repo);
      expect(find.textContaining('Existing day site'), findsOneWidget);
      expect(repo.writes, 0);
      expect(find.text('夜勤'), findsOneWidget);
    },
  );
  testWidgets('cancelled review does not submit a signature request', (
    t,
  ) async {
    final repo = FakeShiftRepository();
    await open(t, repo);
    await review(t);
    final reviewText = t
        .widget<Text>(find.byKey(const ValueKey('shift-exact-values-review')))
        .data!;
    expect(reviewText, contains('現場: Night site'));
    expect(reviewText, contains('残業: 0.0 時間'));
    expect(reviewText, contains('早出: 0.0 時間'));
    expect(reviewText, contains('深夜時間: 0.0 時間'));
    expect(reviewText, contains('手当: なし'));
    expect(reviewText, contains('備考: なし'));
    await t.tap(find.text('戻る'));
    await t.pumpAndSettle();
    expect(repo.writes, 0);
  });
  testWidgets(
    'genuine capture route is required and submitted values add night separately',
    (t) async {
      final repo = FakeShiftRepository();
      await open(t, repo);
      await review(t);
      await t.tap(find.text('署名へ進む'));
      await t.pumpAndSettle();
      expect(find.byType(SignatureCapturePage), findsOneWidget);
      expect(repo.writes, 0);
      final nav = t.state<NavigatorState>(find.byType(Navigator).first);
      nav.pop(
        const SignatureResult(
          signerName: 'Synthetic fixture only',
          canvasSize: Size(100, 100),
          strokes: [
            [Offset(.1, .1), Offset(.7, .7)],
          ],
        ),
      );
      await t.pumpAndSettle();
      expect(repo.writes, 1);
      expect(repo.savedValues!['work_category'], 'night');
      expect(repo.savedValues!['man_days'], 1);
      expect(repo.savedValues!['night_hours'], 0);
      expect(repo.savedValues!.containsKey('delete'), false);
    },
  );
  testWidgets(
    'LINE pending explains daytime approval before any night is applied',
    (t) async {
      final repo = FakeShiftRepository()..linePending = true;
      await open(t, repo);
      await review(t);
      await t.tap(find.text('署名へ進む'));
      await t.pumpAndSettle();
      expect(find.byType(SignatureCapturePage), findsOneWidget);
      expect(repo.writes, 0);
      final nav = t.state<NavigatorState>(find.byType(Navigator).first);
      nav.pop(
        const SignatureResult(
          signerName: 'Synthetic fixture only',
          canvasSize: Size(100, 100),
          strokes: [
            [Offset(.1, .1), Offset(.7, .7)],
          ],
        ),
      );
      await t.pumpAndSettle();
      expect(repo.writes, 1);
      expect(find.textContaining('先にLINEから取り込んだ日勤を登録・承認'), findsOneWidget);
      expect(find.byType(AttendanceShiftAppendPage), findsOneWidget);
      expect(repo.savedValues!['work_category'], 'night');
      expect(repo.savedValues!['man_days'], 1);
      expect(repo.savedValues!['night_hours'], 0);
      expect(repo.savedValues!.containsKey('delete'), false);
    },
  );
  test('past-only date guard follows Japan date across UTC midnight', () {
    final now = DateTime.parse('2026-11-20T15:30:00Z');
    expect(isPastAttendanceShiftDate(DateTime(2026, 11, 20), now: now), true);
    expect(isPastAttendanceShiftDate(DateTime(2026, 11, 21), now: now), false);
    expect(isPastAttendanceShiftDate(DateTime(2026, 11, 22), now: now), false);
  });
  testWidgets('future shift explanation performs no snapshot HTTP', (t) async {
    final repo = NoSnapshotReadRepository();
    await t.pumpWidget(
      MaterialApp(
        home: AttendanceShiftAppendPage(
          repository: repo,
          workerId: wid,
          date: DateTime.now().add(const Duration(days: 2)),
        ),
      ),
    );
    await t.pumpAndSettle();
    expect(repo.reads, 0);
    expect(find.text('昨日以前の日付を選んでください。'), findsOneWidget);
  });
}
