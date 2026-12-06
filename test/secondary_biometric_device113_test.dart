import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:sk_works/features/auth/secondary_entry_access.dart';
import 'package:sk_works/features/attendance/attendance_management_entry_access.dart';
import 'package:sk_works/features/auth/secondary_biometric_device113.dart';
import 'package:sk_works/features/sites/admin_site_entry_access60.dart';
import 'package:sk_works/features/payroll/payroll_adjustment_entry_access60.dart';
import 'package:sk_works/features/payroll/common_allowance_entry_access.dart';
import 'common_allowance_entry_access_test.dart' show session;

const company = '00000000-0000-0000-0000-000000000001';
const device = '00000000-0000-0000-0000-000000000002';
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late SupabaseClient client;
  final calls = <http.Request>[];
  final native = <String>[];
  bool cancel = false, wrongCompany = false, deny = false;
  Completer<void>? hold;
  setUp(() async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    calls.clear();
    native.clear();
    cancel = false;
    wrongCompany = false;
    deny = false;
    hold = null;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SecondaryBiometricDevice113.channel, (
          call,
        ) async {
          native.add(call.method);
          if (call.method == 'device') return device;
          if (call.method == 'contains') return true;
          if (call.method == 'store') return null;
          if (cancel) throw PlatformException(code: 'authentication_failed');
          return {'device': device, 'credential': 'b' * 64};
        });
    client = SupabaseClient(
      'https://biometric-fixture.invalid',
      'synthetic',
      authOptions: const AuthClientOptions(autoRefreshToken: false),
      httpClient: MockClient((r) async {
        calls.add(r);
        final name = r.url.path.split('/').last;
        if (name == 'attendance_management_entry_capabilities') {
          return http.Response(
            jsonEncode({
              'protocol': 'sko-attendance-entry-v1',
              'enabled': true,
              'company_id': company,
              'ttl_seconds': 900,
            }),
            200,
            request: r,
            headers: {'content-type': 'application/json'},
          );
        }
        if (name.startsWith('close_')) {
          return http.Response('null', 200, request: r);
        }
        if (hold != null) await hold!.future;
        if (deny) {
          return http.Response(
            jsonEncode({
              'code': '42501',
              'message': 'device_registration_required',
            }),
            403,
            headers: {'content-type': 'application/json'},
            request: r,
          );
        }
        final body = jsonDecode(r.body) as Map;
        if (name == 'register_secondary_biometric113') {
          return http.Response(
            jsonEncode({
              'protocol': 'sko-secondary-device-v1',
              'ok': true,
              'credential': 'b' * 64,
            }),
            200,
            headers: {'content-type': 'application/json'},
            request: r,
          );
        }
        expect(name, 'open_secondary_biometric113');
        expect(body.containsKey('p_password'), false);
        expect(body['p_device_id'], device);
        expect(body['p_credential'], 'b' * 64);
        const protocols = {
          'admin_sites': 'sko-admin-site-entry-v1',
          'payroll_adjustments': 'sko-payroll-adjustment-entry-v1',
          'common_allowance': 'sko-individual-common-entry-v1',
          'attendance_management': 'sko-attendance-entry-v1',
        };
        return http.Response(
          jsonEncode({
            'protocol': protocols[body['p_scope']],
            'ok': true,
            'company_id': wrongCompany ? device : company,
            'grant': 'a' * 64,
            'expires_at': DateTime.now()
                .add(const Duration(minutes: 15))
                .toUtc()
                .toIso8601String(),
          }),
          200,
          headers: {'content-type': 'application/json'},
          request: r,
        );
      }),
    );
    await client.auth.setInitialSession(
      jsonEncode(session('00000000-0000-0000-0000-000000000099')),
    );
  });
  tearDown(() async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SecondaryBiometricDevice113.channel, null);
    debugDefaultTargetPlatformOverride = null;
    await client.dispose();
  });
  for (final scope in [
    'admin_sites',
    'payroll_adjustments',
    'common_allowance',
    'attendance_management',
  ]) {
    SecondaryEntryAccess entry() => switch (scope) {
      'admin_sites' => AdminSiteEntryAccess(client, company),
      'payroll_adjustments' => PayrollAdjustmentEntryAccess(client, company),
      'attendance_management' => AttendanceManagementEntryAccess(
        client,
        expectedCompanyId: company,
      ),
      _ => CommonAllowanceEntryAccess(client, company),
    };
    test(
      '$scope native proof obtains a validated server grant; reopen authenticates again',
      () async {
        final e = entry();
        await e.prepare();
        expect(await e.unlockWithDeviceBiometric('SKO'), true);
        expect(e.isOpen, true);
        await e.close();
        await e.prepare();
        expect(await e.unlockWithDeviceBiometric('SKO'), true);
        expect(native.where((v) => v == 'read').length, 2);
        await e.close();
        e.dispose();
      },
    );
    test(
      '$scope canceled biometrics never call the server or open the page',
      () async {
        final e = entry();
        await e.prepare();
        calls.clear();
        cancel = true;
        await expectLater(
          e.unlockWithDeviceBiometric('SKO'),
          throwsA(isA<PlatformException>()),
        );
        expect(e.isOpen, false);
        expect(calls, isEmpty);
        await e.close();
        e.dispose();
      },
    );
    test(
      '$scope rejected device or other-company grant remains closed',
      () async {
        final e = entry();
        await e.prepare();
        wrongCompany = true;
        await expectLater(e.unlockWithDeviceBiometric('SKO'), throwsStateError);
        expect(e.isOpen, false);
        wrongCompany = false;
        deny = true;
        await expectLater(
          e.unlockWithDeviceBiometric('SKO'),
          throwsA(isA<PostgrestException>()),
        );
        expect(e.isOpen, false);
        await e.close();
        e.dispose();
      },
    );
    test('$scope late result after sign-in change is discarded', () async {
      final e = entry();
      await e.prepare();
      calls.clear();
      hold = Completer<void>();
      final attempt = e.unlockWithDeviceBiometric('SKO');
      final rejected = expectLater(attempt, throwsStateError);
      while (calls.isEmpty) {
        await Future<void>.delayed(Duration.zero);
      }
      await client.auth.setInitialSession(
        jsonEncode(session('00000000-0000-0000-0000-000000000098')),
      );
      hold!.complete();
      await rejected;
      expect(e.isOpen, false);
      await e.close();
      e.dispose();
    });
  }
  test(
    'enrollment stores independent credential natively; password only goes to verifier',
    () async {
      await SecondaryBiometricDevice113.enroll(client, 'synthetic-secondary');
      expect(native, ['device', 'store']);
      expect(calls.length, 1);
      expect(
        jsonDecode(calls.single.body)['p_password'],
        'synthetic-secondary',
      );
    },
  );
}
