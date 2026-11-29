import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:sk_works/features/attendance/worker_attendance_sheet_repository.dart';
import 'attendance_shift_projection_pdf58_test.dart' as shifts;

void main() {
  for (final variation in ['normal', 'revoked', 'foreign']) {
    test('scoped month $variation preserves shift projection or fails closed', () async {
      const company = '86000000-0000-0000-0000-000000000001';
      const worker = '86000000-0000-0000-0000-000000000002';
      const actor = '86000000-0000-0000-0000-000000000003';
      var contextReads = 0;
      final paths = <String>[];
      final client = SupabaseClient('https://attendance.synthetic.invalid', 'public-test',
        authOptions: const AuthClientOptions(autoRefreshToken:false),
        httpClient: MockClient((request) async {
          final path = request.url.path; paths.add(path);
          Map<String, dynamic> context() => {'contract_version':2,'company_id':company,'user_id':actor,'worker_id':worker,'own':false,'access':'read'};
          Object? value;
          var status = 200;
          if (path.endsWith('/auth/v1/token')) {
            // Opaque HTTP unit-test session, never a signed user JWT.
            value = {'access_token':'mock-http-session','refresh_token':'mock-refresh','expires_in':3600,'expires_at':DateTime.now().millisecondsSinceEpoch ~/ 1000+3600,'token_type':'bearer','user':{'id':actor,'aud':'authenticated','app_metadata':{},'user_metadata':{},'created_at':'2026-11-01T00:00:00Z'}};
          } else if (path.endsWith('/attendance_card_read_context')) {
            contextReads++;
            if (variation == 'revoked' && contextReads > 1) {
              status = 403; value = {'code':'42501','message':'Access revoked'};
            } else { value=context(); }
          } else if (path.endsWith('/attendance_card_month60')) {
            expect(jsonDecode(request.body), {'p_worker_id':worker,'p_month':'2026-10-01'});
            value = {...context(), 'company_id':variation=='foreign'?'other':company, 'month':'2026-10-01',
              'attendance_rows':shifts.attendanceRows,'registered_rows':[], 'pending_rows':[],
              'verification_rows':shifts.punches,'leave_rows':[],
              'leave_summary':{'company_id':company,'worker_id':worker,'granted_days':5},'allowance_units':{}};
          } else { throw StateError('Unexpected direct table access: $path'); }
          return http.Response(jsonEncode(value),status,headers:{'content-type':'application/json'},request:request);
        }));
      addTearDown(client.dispose);
      await client.auth.signInWithPassword(email:'mock@example.test',password:'mock-only');
      final future = WorkerAttendanceSheetRepository.forClient(client).loadMonth(DateTime(2026,10),workerId:worker);
      if (variation=='normal') {
        final result = await future;
        expect(result.days[DateTime(2026,10,31)]!.shifts.length,2);
        expect(result.days[DateTime(2026,10,31)]!.shifts[1].entryId,'night-entry');
        expect(contextReads,2);
      } else { await expectLater(future,throwsA(anything)); }
      expect(paths.any((path)=>path.endsWith('/workers')||path.endsWith('/payroll_statements')||path.endsWith('/attendance_entries')),false);
    });
  }
}
