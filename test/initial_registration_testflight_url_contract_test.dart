import 'support/source_contract_matchers.dart' as source_match;
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
String read(String p)=>File(p).readAsStringSync();
void main(){
 test('initial registration exposes and saves TestFlight URL',(){
  final page=read('lib/features/people/employee_initial_registration_page.dart');
  final repo=read('lib/features/people/employee_invite_repository.dart');
  final edge=read('supabase/functions/create-employee-invite/index.ts');
  expect(page,source_match.literal('TestFlight誘導URL'));
  expect(page,source_match.literal('URLを保存'));
  expect(page,source_match.literal('この従業員へSMSを作成'));
  expect(page,source_match.code("Uri.parse('sms:"));
  expect(repo,source_match.literal('save_initial_registration_distribution_settings'));
  expect(edge,source_match.code('employee_testflight_url'));
 });
}
