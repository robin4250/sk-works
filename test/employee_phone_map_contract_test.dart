import 'support/source_contract_matchers.dart' as source_match;
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sk_works/features/people/phone_display.dart';

void main() {
  test('employee list and detail use domestic phone display', () {
    expect(domesticPhoneDisplay('+819012345678'), '09012345678');

    final list =
        File('lib/features/people/people_cloud_page.dart').readAsStringSync();
    final detail = File(
      'lib/features/people/employee_personnel_detail_page.dart',
    ).readAsStringSync();

    expect(list, source_match.code('domesticPhoneDisplay(record.phone)'));
    expect(list, source_match.code("Uri(scheme: 'tel'"));
    expect(detail, source_match.code('domesticPhoneDisplay(record.phone)'));
    expect(detail, source_match.code('domesticPhoneDisplay(record.emergencyPhone)'));
    expect(detail, source_match.code("Uri(scheme: 'tel'"));
  });

  test('employee and emergency addresses open Google Maps', () {
    final detail = File(
      'lib/features/people/employee_personnel_detail_page.dart',
    ).readAsStringSync();
    final profile =
        File('lib/features/profile/profile_page.dart').readAsStringSync();

    expect(detail, source_match.literal('www.google.com'));
    expect(detail, source_match.literal('/maps/search/'));
    expect(detail, source_match.code("'query': query"));
    expect(detail, source_match.code('record.address'));
    expect(detail, source_match.code('record.emergencyAddress'));
    expect(profile, source_match.literal('Googleマップで開く'));
    expect(profile, source_match.literal('www.google.com'));
  });
}
