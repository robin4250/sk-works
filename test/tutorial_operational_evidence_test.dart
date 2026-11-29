import 'package:flutter_test/flutter_test.dart';
import 'package:sk_works/features/tutorial/tutorial_evidence_repository.dart';

void main() {
  List<TutorialEvidenceCheckpoint> policy(Map<String, dynamic>? value) =>
      TutorialEvidenceRepository.operationalCheckpoints('company_payroll_policy', value, 'company');
  test('unavailable policy has no display-default saved evidence', () {
    expect(policy(null).every((item) => item.state == TutorialEvidenceState.unknown), isTrue);
    expect(policy({}).any((item) => item.state == TutorialEvidenceState.saved), isFalse);
  });
  test('stored valid payroll policy and one selected reviewer complete', () {
    final rows = policy({'closing_day': 31, 'payment_day': 25, 'payment_month_offset': 2,
      'reviewers': [{'user_id': 'admin', 'selected_position': 1}]});
    expect(rows.every((item) => item.state == TutorialEvidenceState.saved), isTrue);
    expect(rows.every((item) => item.evidenceKey != null), isTrue);
  });
  test('invalid same-month timing and no reviewer remain missing', () {
    final rows = policy({'closing_day': 31, 'payment_day': 25, 'payment_month_offset': 0,
      'reviewers': []});
    expect(rows.where((item) => item.state == TutorialEvidenceState.missing).map((item) => item.key),
      containsAll(['payment_timing', 'reviewers']));
  });
  test('empty document selection has no fabricated no-documents completion', () {
    final rows = TutorialEvidenceRepository.operationalCheckpoints(
      'company_document_selection', {'rows': []}, 'company');
    expect(rows.single.state, TutorialEvidenceState.unknown);
  });
  test('registered company requirements show their actual purpose', () {
    final rows = TutorialEvidenceRepository.operationalCheckpoints(
      'company_document_selection', {'selection_confirmed':true,'selection_token':'a' * 64,'rows': [
        {'id': 'a', 'name': '社内書類', 'scope': 'internal'},
        {'id': 'b', 'name': '取引先書類', 'scope': 'upstream'},
        {'id': 'c', 'name': '共通書類', 'scope': 'both'},
      ]}, 'company');
    expect(rows.skip(1).map((row) => row.label), [
      '社内：社内書類', '取引会社：取引先書類', '社内・取引会社：共通書類']);
    expect(rows.every((row) => row.state == TutorialEvidenceState.saved), isTrue);
  });
  test('qualification remains optional saved registration evidence', () {
    final rows = TutorialEvidenceRepository.operationalCheckpoints(
      'personal_qualifications', {'rows': [{'id': 'qualification'}]}, 'company');
    expect(rows.single.state, TutorialEvidenceState.saved);
    expect(rows.single.evidenceKey, contains('qualification'));
  });
  test('requirement rows without confirmed company selection do not complete setup', () {
    final rows = TutorialEvidenceRepository.operationalCheckpoints('company_document_selection', {'rows':[{'id':'a','name':'書類','scope':'internal'}]}, 'company');
    expect(rows.every((row) => row.state == TutorialEvidenceState.unknown), isTrue);
  });
  test('changed selected set is pending and explicit empty selection can be complete', () {
    final pending = TutorialEvidenceRepository.operationalCheckpoints('company_document_selection', {'rows':[], 'selection_confirmed':false,'selection_token':'b'*64}, 'company');
    expect(pending.single.state, TutorialEvidenceState.missing);
    final confirmed = TutorialEvidenceRepository.operationalCheckpoints('company_document_selection', {'rows':[], 'selection_confirmed':true,'selection_token':'b'*64}, 'company');
    expect(confirmed.single.state, TutorialEvidenceState.saved);
    expect(confirmed.single.evidenceKey, contains('company-required-selection:company:'));
  });

}
