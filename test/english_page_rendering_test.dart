// ignore_for_file: depend_on_referenced_packages
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:sk_works/international/language_controller.dart';
import 'package:sk_works/international/language_pack_registry.dart';
import 'package:sk_works/features/account_deletion/account_deletion_page.dart' as p0;
import 'package:sk_works/features/albums/albums_cloud_page.dart' as p1;
import 'package:sk_works/features/approvals/approvals_hub_page.dart' as p2;
import 'package:sk_works/features/attendance/attendance_cloud_page.dart' as p3;
import 'package:sk_works/features/attendance/attendance_correction_approvals_page.dart' as p4;
import 'package:sk_works/features/attendance/attendance_management_page.dart' as p5;
import 'package:sk_works/features/attendance/attendance_page.dart' as p6;
import 'package:sk_works/features/attendance/attendance_selection_page.dart' as p7;
import 'package:sk_works/features/attendance/attendance_verification_page.dart' as p8;
import 'package:sk_works/features/attendance/attendance_worker_list_page.dart' as p9;
import 'package:sk_works/features/attendance/attendance_workplace_selection_page.dart' as p10;
import 'package:sk_works/features/attendance/bulk_attendance_correction_page.dart' as p11;
import 'package:sk_works/features/attendance/paid_leave_approvals_page.dart' as p12;
import 'package:sk_works/features/attendance/paid_leave_correction_page.dart' as p13;
import 'package:sk_works/features/attendance/paid_leave_page.dart' as p14;
import 'package:sk_works/features/attendance/today_attendance_page.dart' as p15;
import 'package:sk_works/features/attendance/work_destination_selection_page.dart' as p16;
import 'package:sk_works/features/attendance/worker_attendance_sheet_page.dart' as p17;
import 'package:sk_works/features/auth/employee_invite_scanner_page.dart' as p18;
import 'package:sk_works/features/auth/employee_onboarding_approvals_page.dart' as p19;
import 'package:sk_works/features/auth/secondary_password_reset_page.dart' as p20;
import 'package:sk_works/features/chat/chat_cloud_page.dart' as p21;
import 'package:sk_works/features/chat/chat_friends_page.dart' as p22;
import 'package:sk_works/features/chat/line_historical_invoice_page.dart' as p23;
import 'package:sk_works/features/chat/line_history_preview_page.dart' as p24;
import 'package:sk_works/features/chat/line_joined_groups_page.dart' as p25;
import 'package:sk_works/features/chat/line_master_workspace_page.dart' as p26;
import 'package:sk_works/features/chat/line_source_upload_page.dart' as p27;
import 'package:sk_works/features/chat/line_talk_hub_page.dart' as p28;
import 'package:sk_works/features/chat/line_talk_page.dart' as p29;
import 'package:sk_works/features/chat/today_line_attendance_page.dart' as p30;
import 'package:sk_works/features/companies/company_profile_review_page.dart' as p31;
import 'package:sk_works/features/daily_reports/daily_report_approvals_page.dart' as p32;
import 'package:sk_works/features/daily_reports/daily_report_month_page.dart' as p33;
import 'package:sk_works/features/daily_reports/daily_report_page.dart' as p34;
import 'package:sk_works/features/daily_reports/signature_capture_page.dart' as p35;
import 'package:sk_works/features/expenses/expense_home_page.dart' as p36;
import 'package:sk_works/features/expenses/expense_management_page.dart' as p37;
import 'package:sk_works/features/expenses/expense_personal_page.dart' as p38;
import 'package:sk_works/features/home/company_payroll_rates_home_entry.dart' as p39;
import 'package:sk_works/features/home/weather_forecast_home_card.dart' as p40;
import 'package:sk_works/features/invoices/invoice_cloud_page.dart' as p41;
import 'package:sk_works/features/invoices/invoice_page.dart' as p42;
import 'package:sk_works/features/invoices/invoice_settings_page.dart' as p43;
import 'package:sk_works/features/notes/notes_cloud_page.dart' as p44;
import 'package:sk_works/features/notifications/notifications_page.dart' as p45;
import 'package:sk_works/features/operations/vehicle_editor_page.dart' as p46;
import 'package:sk_works/features/operations/vehicle_route_page.dart' as p47;
import 'package:sk_works/features/payroll/company_common_allowance_entry_page.dart' as p48;
import 'package:sk_works/features/payroll/company_common_payroll_page.dart' as p49;
import 'package:sk_works/features/payroll/individual_payroll_settings_page.dart' as p50;
import 'package:sk_works/features/payroll/payment_certificates_page.dart' as p51;
import 'package:sk_works/features/payroll/payroll_adjustment_page.dart' as p52;
import 'package:sk_works/features/payroll/payroll_confirmation_settings_page.dart' as p53;
import 'package:sk_works/features/payroll/payroll_review_page.dart' as p54;
import 'package:sk_works/features/payroll/payroll_statements_page.dart' as p55;
import 'package:sk_works/features/payroll/site_payment_agreement_page.dart' as p56;
import 'package:sk_works/features/people/company_delivery_inbox_page.dart' as p57;
import 'package:sk_works/features/people/company_submitted_documents_page.dart' as p58;
import 'package:sk_works/features/people/employee_initial_registration_page.dart' as p59;
import 'package:sk_works/features/people/employee_invite_page.dart' as p60;
import 'package:sk_works/features/people/employee_registration_page.dart' as p61;
import 'package:sk_works/features/people/member_permission_page.dart' as p62;
import 'package:sk_works/features/people/own_document_registration_page.dart' as p63;
import 'package:sk_works/features/people/people_cloud_page.dart' as p64;
import 'package:sk_works/features/people/people_page.dart' as p65;
import 'package:sk_works/features/people/signature_list_page.dart' as p66;
import 'package:sk_works/features/people/signature_send_page.dart' as p67;
import 'package:sk_works/features/people/worker_document_page.dart' as p68;
import 'package:sk_works/features/people/worker_personnel_approver_settings_page.dart' as p69;
import 'package:sk_works/features/people/worker_personnel_change_approvals_page.dart' as p70;
import 'package:sk_works/features/profile/personal_details_page.dart' as p71;
import 'package:sk_works/features/qualifications/own_qualification_registration_page.dart' as p72;
import 'package:sk_works/features/qualifications/qualification_certificate_page.dart' as p73;
import 'package:sk_works/features/qualifications/qualification_cloud_page.dart' as p74;
import 'package:sk_works/features/qualifications/qualification_page.dart' as p75;
import 'package:sk_works/features/qualifications/qualification_photo_submission_review_page.dart' as p76;
import 'package:sk_works/features/route_billing/route_billing_quantity_approvals_page.dart' as p77;
import 'package:sk_works/features/security/master_self_audit_page.dart' as p78;
import 'package:sk_works/features/security/platform_monitor_page.dart' as p79;
import 'package:sk_works/features/security/security_collector_page.dart' as p80;
import 'package:sk_works/features/security/security_incident_page.dart' as p81;
import 'package:sk_works/features/settings/company_module_settings_page.dart' as p82;
import 'package:sk_works/features/settings/company_rate_settings_page.dart' as p83;
import 'package:sk_works/features/settings/company_seal_settings_page.dart' as p84;
import 'package:sk_works/features/settings/master_device_management_page.dart' as p85;
import 'package:sk_works/features/settings/master_emergency_recovery_page.dart' as p86;
import 'package:sk_works/features/settings/master_feature_controls_page.dart' as p87;
import 'package:sk_works/features/settings/master_operations_dashboard_page.dart' as p88;
import 'package:sk_works/features/settings/master_recovery_contacts_page.dart' as p89;
import 'package:sk_works/features/settings/rollout_readiness_page.dart' as p90;
import 'package:sk_works/features/settings/settings_page.dart' as p91;
import 'package:sk_works/features/shared/trade_documents_hub_page.dart' as p92;
import 'package:sk_works/features/sites/admin_site_financial_page.dart' as p93;
import 'package:sk_works/features/sites/site_cloud_page.dart' as p94;
import 'package:sk_works/features/sites/site_information_approvals_page.dart' as p95;
import 'package:sk_works/features/sites/site_map_page.dart' as p96;
import 'package:sk_works/features/sites/site_order_workflow_page.dart' as p97;
import 'package:sk_works/features/sites/site_page.dart' as p98;
import 'package:sk_works/features/sites/site_share_approval_page.dart' as p99;

// Isolated signed-out rendering exercises loading, access gates and fixed labels.
// It does not replace authenticated role or workflow tests.
void main() {
  final japanese = RegExp(r'[\u3040-\u30ff\u3400-\u9fff]');
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    final previousAsyncPreferences = SharedPreferencesAsyncPlatform.instance;
    SharedPreferencesAsyncPlatform.instance = InMemorySharedPreferencesAsync.empty();
    addTearDown(() => SharedPreferencesAsyncPlatform.instance = previousAsyncPreferences);
    SkoLanguageController.pack.value = LanguagePackRegistry.resolve('en');
  });
  tearDown(() { SkoLanguageController.pack.value = LanguagePackRegistry.resolve('ja'); });
  final pages = <(String, Widget Function())>[
    ('AttendanceSelectionPage', () => p7.AttendanceSelectionPage()),
    ('PaidLeaveCorrectionPage', () => p13.PaidLeaveCorrectionPage()),
    ('AttendanceCorrectionApprovalsPage', () => p4.AttendanceCorrectionApprovalsPage()),
    ('TodayAttendancePage', () => p15.TodayAttendancePage()),
    ('BulkAttendanceCorrectionPage', () => p11.BulkAttendanceCorrectionPage()),
    ('PaidLeaveApprovalsPage', () => p12.PaidLeaveApprovalsPage()),
    ('AttendanceVerificationPage', () => p8.AttendanceVerificationPage()),
    ('AttendanceManagementPage', () => p5.AttendanceManagementPage()),
    ('WorkDestinationSelectionPage', () => p16.WorkDestinationSelectionPage()),
    ('AttendanceWorkerListPage', () => p9.AttendanceWorkerListPage()),
    ('AttendanceCloudPage', () => p3.AttendanceCloudPage()),
    ('AttendanceWorkplaceSelectionPage', () => p10.AttendanceWorkplaceSelectionPage()),
    ('AttendancePage', () => p6.AttendancePage()),
    ('AttendanceFormPage', () => p6.AttendanceFormPage()),
    ('WorkerAttendanceSheetPage', () => p17.WorkerAttendanceSheetPage()),
    ('PaidLeavePage', () => p14.PaidLeavePage()),
    ('MasterFeatureControlsPage', () => p87.MasterFeatureControlsPage()),
    ('MasterRecoveryContactsPage', () => p89.MasterRecoveryContactsPage()),
    ('MasterEmergencyRecoveryPage', () => p86.MasterEmergencyRecoveryPage()),
    ('CompanyModuleSettingsPage', () => p82.CompanyModuleSettingsPage()),
    ('RolloutReadinessPage', () => p90.RolloutReadinessPage()),
    ('MasterDeviceManagementPage', () => p85.MasterDeviceManagementPage()),
    ('CompanyRateSettingsPage', () => p83.CompanyRateSettingsPage()),
    ('SettingsPage', () => p91.SettingsPage()),
    ('CompanySealSettingsPage', () => p84.CompanySealSettingsPage()),
    ('MasterOperationsDashboardPage', () => p88.MasterOperationsDashboardPage()),
    ('WeatherForecastDetailPage', () => p40.WeatherForecastDetailPage()),
    ('CompanyPayrollRatesHomePage', () => p39.CompanyPayrollRatesHomePage()),
    ('TodayLineAttendancePage', () => p30.TodayLineAttendancePage()),
    ('LineHistoricalInvoicePage', () => p23.LineHistoricalInvoicePage()),
    ('LineSourceUploadPage', () => p27.LineSourceUploadPage()),
    ('LineJoinedGroupsPage', () => p25.LineJoinedGroupsPage()),
    ('ChatFriendsPage', () => p22.ChatFriendsPage()),
    ('LineTalkPage', () => p29.LineTalkPage()),
    ('LineHistoryPreviewPage', () => p24.LineHistoryPreviewPage()),
    ('LineMasterWorkspacePage', () => p26.LineMasterWorkspacePage()),
    ('ChatCloudPage', () => p21.ChatCloudPage()),
    ('LineTalkHubPage', () => p28.LineTalkHubPage()),
    ('InvoiceCloudPage', () => p41.InvoiceCloudPage()),
    ('InvoiceSettingsPage', () => p43.InvoiceSettingsPage()),
    ('InvoicePage', () => p42.InvoicePage()),
    ('InvoiceFormPage', () => p42.InvoiceFormPage()),
    ('PlatformMonitorPage', () => p79.PlatformMonitorPage()),
    ('SecurityCollectorPage', () => p80.SecurityCollectorPage()),
    ('MasterSelfAuditPage', () => p78.MasterSelfAuditPage()),
    ('SecurityIncidentPage', () => p81.SecurityIncidentPage()),
    ('EmployeeOnboardingApprovalsPage', () => p19.EmployeeOnboardingApprovalsPage()),
    ('SecondaryPasswordResetPage', () => p20.SecondaryPasswordResetPage()),
    ('EmployeeInviteScannerPage', () => p18.EmployeeInviteScannerPage()),
    ('ExpenseHomePage', () => p36.ExpenseHomePage()),
    ('ExpensePersonalPage', () => p38.ExpensePersonalPage()),
    ('ExpenseManagementPage', () => p37.ExpenseManagementPage()),
    ('TradeDocumentsHubPage', () => p92.TradeDocumentsHubPage()),
    ('VehicleEditorPage', () => p46.VehicleEditorPage()),
    ('VehicleRoutePage', () => p47.VehicleRoutePage()),
    ('GeneralSiteMapPage', () => p96.GeneralSiteMapPage()),
    ('AdminSiteMapPage', () => p96.AdminSiteMapPage()),
    ('AdminSiteFinancialPage', () => p93.AdminSiteFinancialPage()),
    ('SitePage', () => p98.SitePage()),
    ('SiteFormPage', () => p98.SiteFormPage()),
    ('SiteInformationApprovalsPage', () => p95.SiteInformationApprovalsPage()),
    ('SiteOrderWorkflowPage', () => p97.SiteOrderWorkflowPage()),
    ('SiteCloudPage', () => p94.SiteCloudPage()),
    ('SiteShareApprovalPage', () => p99.SiteShareApprovalPage()),
    ('NotesCloudPage', () => p44.NotesCloudPage()),
    ('PersonalDetailsPage', () => p71.PersonalDetailsPage()),
    ('EmployeeInvitePage', () => p60.EmployeeInvitePage()),
    ('WorkerPersonnelApproverSettingsPage', () => p69.WorkerPersonnelApproverSettingsPage()),
    ('EmployeeInitialRegistrationPage', () => p59.EmployeeInitialRegistrationPage()),
    ('CompanySubmittedDocumentsPage', () => p58.CompanySubmittedDocumentsPage()),
    ('CompanyDeliveryInboxPage', () => p57.CompanyDeliveryInboxPage()),
    ('WorkerDocumentPage', () => p68.WorkerDocumentPage()),
    ('PeopleCloudPage', () => p64.PeopleCloudPage()),
    ('PeoplePage', () => p65.PeoplePage()),
    ('PersonFormPage', () => p65.PersonFormPage()),
    ('WorkerPersonnelChangeApprovalsPage', () => p70.WorkerPersonnelChangeApprovalsPage()),
    ('MemberPermissionPage', () => p62.MemberPermissionPage()),
    ('SignatureListPage', () => p66.SignatureListPage()),
    ('SignatureSendPage', () => p67.SignatureSendPage()),
    ('OwnDocumentRegistrationPage', () => p63.OwnDocumentRegistrationPage()),
    ('EmployeeRegistrationPage', () => p61.EmployeeRegistrationPage()),
    ('DailyReportPage', () => p34.DailyReportPage()),
    ('SignatureCapturePage', () => p35.SignatureCapturePage()),
    ('DailyReportMonthPage', () => p33.DailyReportMonthPage()),
    ('DailyReportApprovalsPage', () => p32.DailyReportApprovalsPage()),
    ('RouteBillingQuantityApprovalsPage', () => p77.RouteBillingQuantityApprovalsPage()),
    ('PayrollReviewPage', () => p54.PayrollReviewPage()),
    ('CompanyCommonPayrollPage', () => p49.CompanyCommonPayrollPage()),
    ('PayrollAdjustmentPage', () => p52.PayrollAdjustmentPage()),
    ('PayrollStatementsPage', () => p55.PayrollStatementsPage()),
    ('SitePaymentAgreementPage', () => p56.SitePaymentAgreementPage()),
    ('PaymentCertificatesPage', () => p51.PaymentCertificatesPage()),
    ('PartnerPaymentSettingsPage', () => p51.PartnerPaymentSettingsPage()),
    ('PayrollConfirmationSettingsPage', () => p53.PayrollConfirmationSettingsPage()),
    ('CompanyCommonAllowanceEntryPage', () => p48.CompanyCommonAllowanceEntryPage()),
    ('IndividualPayrollSettingsPage', () => p50.IndividualPayrollSettingsPage()),
    ('ApprovalsHubPage', () => p2.ApprovalsHubPage()),
    ('AlbumsCloudPage', () => p1.AlbumsCloudPage()),
    ('AccountDeletionPage', () => p0.AccountDeletionPage()),
    ('NotificationsPage', () => p45.NotificationsPage()),
    ('CompanyProfileReviewPage', () => p31.CompanyProfileReviewPage()),
    ('OwnQualificationRegistrationPage', () => p72.OwnQualificationRegistrationPage()),
    ('QualificationCloudPage', () => p74.QualificationCloudPage()),
    ('QualificationCertificatePage', () => p73.QualificationCertificatePage()),
    ('QualificationPhotoSubmissionReviewPage', () => p76.QualificationPhotoSubmissionReviewPage()),
    ('QualificationPage', () => p75.QualificationPage()),
  ];
  for (final screen in const [(390.0, 844.0, 1.0), (360.0, 780.0, 1.3), (768.0, 1024.0, 1.0)]) {
  for (final page in pages) {
    testWidgets('${page.$1} English ${screen.$1}px text ${screen.$3}', (tester) async {
      tester.view.physicalSize = Size(screen.$1, screen.$2);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(MaterialApp(
        locale: const Locale('en'),
        supportedLocales: const [Locale('ja'), Locale('en')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(screen.$3)),
          child: child!,
        ),
        home: page.$2(),
      ));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      final untranslated = <String>{};
      for (final text in tester.widgetList<Text>(find.byType(Text))) {
        final value = text.data ?? text.textSpan?.toPlainText() ?? '';
        // Sample record values stand in for user-entered names and descriptions.
        // Their original language must not be changed by UI localization.
        final sampleRecord = switch (page.$1) {
          'AttendancePage' => value.contains('山田 太郎') || value.contains('佐藤 次郎') || value.contains('墨田区〇〇改修工事'),
          'PeoplePage' => value == '山田 太郎' || value == '株式会社サンプル工業' || value.contains('現場責任者 / 090-0000-0000') || value.contains('足場・雑工 / 03-0000-0000'),
          'InvoicePage' => value == '株式会社ABC' || value == '2026年9月',
          'SitePage' => value == '墨田区〇〇改修工事' || value == '江東区△△新築工事' || value.contains('株式会社ABC /') || value.contains('株式会社XYZ /'),
          'QualificationPage' => value == '職長・安全衛生責任者' || value == '玉掛け技能講習' || value.startsWith('山田 太郎 / Certificate SK-001') || value.startsWith('佐藤 次郎 / Certificate SK-002'),
          _ => false,
        };
        if (japanese.hasMatch(value) && !sampleRecord && text.key != const ValueKey('sko-language-ja')) untranslated.add(value);
      }
      expect(untranslated, isEmpty, reason: '${page.$1}: $untranslated');
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    });
  }
  }
}
