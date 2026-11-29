import 'package:flutter_test/flutter_test.dart';
import 'package:sk_works/features/companies/company_registration_progress76.dart';
import 'company_invitation_progress76_test.dart' as company;

void main() {
  test('legacy company response keeps deadline unknown; never invents one', () {
    final item = CompanyRegistrationProgress76.fromJson(company.row());
    expect(item.expiresAt, isNull);
    expect(item.deadlineState, 'unknown');
    expect(item.received, isFalse);
  });
  test('known company deadline carries exact server instant without claiming receipt', () {
    final item = CompanyRegistrationProgress76.fromJson({
      ...company.row(), 'expires_at': '2026-12-01T12:34:00Z',
      'deadline_state': 'known',
    });
    expect(item.expiresAt, DateTime.utc(2026, 12, 1, 12, 34));
    expect(item.received, isFalse);
    expect(item.isComplete, isFalse);
  });
  test('missing or malformed known deadline cannot be silently accepted', () {
    for (final expiry in [null, 'tomorrow', 1234]) {
      expect(() => CompanyRegistrationProgress76.fromJson({
        ...company.row(), 'expires_at': expiry, 'deadline_state': 'known',
      }), throwsFormatException);
    }
  });
}
