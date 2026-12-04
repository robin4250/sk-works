import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:sk_works/features/attendance/today_attendance_page.dart';
import 'package:sk_works/features/attendance/today_attendance_repository.dart';
import 'package:sk_works/international/language_controller.dart';
import 'package:sk_works/international/language_pack_registry.dart';

class _Repository extends TodayAttendanceRepository {
  _Repository()
    : super.forTesting(
        SupabaseClient(
          'https://example.test',
          'test',
          authOptions: const AuthClientOptions(autoRefreshToken: false),
        ),
      );
  int detailsReads = 0;
  @override
  Future<TodayAttendanceSnapshot> loadToday() async => TodayAttendanceSnapshot(
    records: const [
      TodayAttendanceRecord(
        workerId: 'worker',
        workerName: 'テスト社員',
        affiliation: 'employee',
        partnerCompanyName: null,
        siteName: '現場A',
        lastEventType: 'clock_out',
        lastConfirmedAt: null,
        clockInAt: null,
        clockOutAt: null,
      ),
    ],
    history: const [],
    loadedAt: DateTime.now(),
  );
  @override
  Future<List<Map<String, dynamic>>> loadWorkDetails(
    String id,
    DateTime day,
  ) async {
    detailsReads++;
    return [
      {
        'work_category': 'day',
        'base_man_days': 1,
        'early_hours': 1,
        'overtime_hours': 1.5,
        'night_hours': 0,
        'allowance_names': ['鉄骨'],
        'allowance_amount': 3000,
      },
    ];
  }
}

void main() {
  for (final language in ['ja', 'en']) {
    testWidgets('$language selects older month and loads details only on tap', (
      t,
    ) async {
      final before = SkoLanguageController.pack.value;
      SkoLanguageController.pack.value = LanguagePackRegistry.resolve(language);
      addTearDown(() => SkoLanguageController.pack.value = before);
      final repository = _Repository();
      DateTime? selected;
      await t.pumpWidget(
        MaterialApp(
          home: TodayAttendancePage(
            repository: repository,
            onOpenMonth: (month) async => selected = month,
          ),
        ),
      );
      await t.pumpAndSettle();
      expect(repository.detailsReads, 0);
      await t.tap(find.byIcon(Icons.calendar_month_outlined));
      await t.pumpAndSettle();
      await t.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await t.pumpAndSettle();
      await t.tap(find.byKey(const ValueKey('choice-wheel-confirm135')));
      await t.pumpAndSettle();
      final now = DateTime.now();
      expect(selected, DateTime(now.year, now.month - 2));
      expect(repository.detailsReads, 0);
      await t.tap(find.text('テスト社員'));
      await t.pumpAndSettle();
      expect(repository.detailsReads, 1);
      expect(find.textContaining('鉄骨'), findsOneWidget);
      expect(
        find.textContaining(language == 'ja' ? '早出 1h' : 'Early 1h'),
        findsOneWidget,
      );
      expect(
        find.textContaining(language == 'ja' ? '残業 1.5h' : 'OT 1.5h'),
        findsOneWidget,
      );
      expect(find.textContaining('3000'), findsOneWidget);
      expect(t.takeException(), isNull);
      await t.pumpWidget(const SizedBox());
    });
  }
}
