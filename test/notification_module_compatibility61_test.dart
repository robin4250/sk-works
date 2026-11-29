import 'package:flutter_test/flutter_test.dart';
import 'package:sk_works/features/auth/secondary_protected_page.dart';
import 'package:sk_works/features/invoices/invoice_notification_page.dart';
import 'package:sk_works/features/notifications/app_notification_repository.dart';
import 'package:sk_works/features/notifications/notifications_page.dart';
import 'package:sk_works/features/operations/vehicle_route_page.dart';
import 'package:sk_works/features/payroll/payroll_review_page.dart';
import 'package:sk_works/features/payroll/payment_certificates_page.dart';

const company = '10000000-0000-0000-0000-000000000001';
AppNotificationRecord notice(String key) => AppNotificationRecord(
  id: 'notice',
  kind: 'approval',
  title: 'Saved title',
  body: 'Saved body',
  createdAt: DateTime(2026),
  read: false,
  actionKey: key,
  actionId: '10000000-0000-0000-0000-000000000002',
);
void main() {
  for (final legacy in [false, true]) {
    test(
      'vehicle notification preserves company and explicit owner route $legacy',
      () {
        final page =
            notificationDestination(
                  notice('vehicle_documents'),
                  companyId: company,
                  legacyOwnerCard: legacy,
                )
                as VehicleRoutePage;
        expect(page.companyId, company);
        expect(page.legacyOwner, legacy);
        expect(page.initialVehicleId, notice('vehicle_documents').actionId);
      },
    );
    test(
      'payroll and payment card notification use selected transport $legacy',
      () {
        final date = DateTime(2026, 11);
        final wrapper =
            notificationDestination(
                  notice('payroll_review'),
                  companyId: company,
                  payrollMonth: date,
                  legacyOwnerCard: legacy,
                )
                as SecondaryProtectedPage;
        final payroll = wrapper.child as PayrollReviewPage;
        expect(payroll.companyId, legacy ? null : company);
        expect(payroll.initialMonth, date);
        final payment =
            (notificationDestination(
                          notice('payment_certificate_settings'),
                          companyId: company,
                          legacyOwnerCard: legacy,
                        )
                        as SecondaryProtectedPage)
                    .child
                as PartnerPaymentSettingsPage;
        expect(payment.companyId, legacy ? null : company);
      },
    );
  }
  test('duty approvals do not acquire a broad card dependency', () {
    for (final key in [
      'invoice_approval',
      'worker_personnel_change',
      'employee_onboarding_approval',
      'daily_report_edit_request',
      'paid_leave_request',
      'route_billing_quantity_request',
    ]) {
      expect(notificationCardKey(key), isNull);
    }
    final approval =
        notificationDestination(
              notice('invoice_approval'),
              companyId: company,
              legacyOwnerCard: true,
            )
            as SecondaryProtectedPage;
    final invoice = approval.child as InvoiceNotificationPage;
    expect(invoice.companyId, company);
    expect(invoice.invoiceId, notice('invoice_approval').actionId);
  });
  test('only card entry notices select module availability', () {
    expect(notificationCardKey('vehicle_documents'), 'vehicle_routes');
    expect(notificationCardKey('payroll_review'), 'payroll_review');
    expect(
      notificationCardKey('payment_certificate_settings'),
      'invoice_payments',
    );
    expect(notificationCardKey('payroll_settings'), 'payroll_settings');
    expect(notificationCardKey('admin_sites'), 'admin_sites');
  });
}
