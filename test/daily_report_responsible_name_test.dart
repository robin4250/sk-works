import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:sk_works/features/daily_reports/daily_report_repository.dart';

class _RealHttpOverrides extends HttpOverrides {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
    'responsible lookup uses exact selected site or route, never first registered name',
    () => HttpOverrides.runWithHttpOverrides(() async {
      final requests = <Uri>[];
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      server.listen((request) async {
        final body = await utf8.decoder.bind(request).join();
        requests.add(request.uri);
        request.response.headers.contentType = ContentType.json;
        if (request.uri.path.endsWith('site_directory_rows_v2')) {
          request.response.write(
            jsonEncode([
              {'id': 'other-site', 'manager_name': '別現場の責任者'},
              {'id': 'selected-site', 'manager_name': '  現場登録責任者  '},
              {'id': 'empty-site', 'manager_name': ''},
              {'id': 'foreman-site', 'manager_name': '社内担当', 'representative_name': '  登録職長  '},
              {'id': 'foreman-only-site', 'manager_name': '', 'representative_name': '職長のみ'},
            ]),
          );
        } else {
          expect(
            request.uri.path,
            endsWith('/rpc/employee_route_responsible_name'),
          );
          expect(jsonDecode(body), {'p_route_id': 'selected-route'});
          request.response.write(jsonEncode('ルート登録責任者'));
        }
        await request.response.close();
      });
      final client = SupabaseClient(
        'http://127.0.0.1:${server.port}',
        'synthetic-key',
        authOptions: const AuthClientOptions(autoRefreshToken: false),
      );
      addTearDown(() async {
        await client.dispose();
        await server.close(force: true);
      });
      final repository = DailyReportRepository.forTesting(client);
      expect(
        await repository.loadResponsibleName(siteId: 'selected-site'),
        '現場登録責任者',
      );
      expect(await repository.loadResponsibleName(siteId: 'empty-site'), '');
      expect(await repository.loadResponsibleName(siteId: 'foreman-site'), '登録職長');
      expect(await repository.loadResponsibleName(siteId: 'foreman-only-site'), '職長のみ');
      expect(
        await repository.loadResponsibleName(siteId: 'not-visible-site'),
        '',
      );
      expect(
        await repository.loadResponsibleName(
          routeAssignmentId: 'selected-route',
        ),
        'ルート登録責任者',
      );
      expect(await repository.loadResponsibleName(), '');
      expect(requests.length, 6);
    }, _RealHttpOverrides()),
  );
}
