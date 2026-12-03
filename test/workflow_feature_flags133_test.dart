import 'package:flutter_test/flutter_test.dart';
import 'package:sk_works/features/settings/master_feature_availability.dart';
import 'package:sk_works/features/settings/master_feature_controls_repository.dart';

void main() {
  test('shift and batch need a typed contract and have independent switches', () {
    for (final version in [null, '1', 1.0, 0, 1]) {
      for (final shift in [null, 'true', false, true]) {
        for (final batch in [null, 'true', false, true]) {
          final value=MasterFeatureAvailability.fromJson({
            'workflows_contract_version133':version,
            'shift_schedule':shift,'daily_report_batch_signing':batch,
          });
          final supported=version is int && version==1 && shift is bool && batch is bool;
          expect(value.workflows133Supported,supported);
          expect(value.shiftSchedule,supported && shift==true);
          expect(value.batchReportSigning,supported && batch==true);
        }
      }
    }
  });
  test('new controls require proof even if legacy capability is absent', () {
    expect(MasterFeatureControlsRepository.requiresProof('shift_schedule'),isTrue);
    expect(MasterFeatureControlsRepository.requiresProof('daily_report_batch_signing'),isTrue);
    expect(MasterFeatureControlsRepository.requiresProof('vehicle_management'),isFalse);
  });
}
