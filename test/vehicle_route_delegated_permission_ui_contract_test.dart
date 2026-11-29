import 'dart:io';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'vehicle management uses server card receipt, ordinary selection stays separate',
    () {
      final repository = File(
        'lib/features/operations/vehicle_route_repository.dart',
      ).readAsStringSync();
      final read = File(
        'lib/features/operations/vehicle_route_card_read60.dart',
      ).readAsStringSync();
      final write = File(
        'lib/features/operations/vehicle_route_card_write60.dart',
      ).readAsStringSync();
      expect(repository, contains("workspace?['access'] == 'edit'"));
      expect(read, contains("'vehicle_route_operational_workspace61'"));
      expect(read, contains("'vehicle_route_management_workspace61'"));
      expect(write, contains("'save_vehicle_route_management61'"));
      expect(write, isNot(contains(".from('vehicles')")));
      expect(write, isNot(contains(".from('route_stops')")));
    },
  );
}
