import 'home_membership_repository.dart';

/// Both destinations share the current company-scoped invoice/payment card.
Set<String> invoicePaymentsChildKeys(
  HomeIdentity identity, {
  required bool invoicesModuleEnabled,
}) => {
  if (invoicesModuleEnabled &&
      identity.companyId != null &&
      identity.can('can_view_card_invoice_payments'))
    ...invoicePaymentsLegacyKeys,
};

const invoicePaymentsActionKey = 'invoice_payments';
const invoicePaymentsLegacyKeys = {'invoices', 'payment_certificates'};

/// Keep the earliest saved position, without duplicating the shared card.
List<String> migrateInvoicePaymentsOrder(List<String> saved) => {
  for (final key in saved)
    invoicePaymentsLegacyKeys.contains(key) ? invoicePaymentsActionKey : key,
}.toList();

/// Retain legacy settings for rollback. Show the group if either child was visible.
Set<String> migrateInvoicePaymentsHidden(Set<String> hidden) => {
  ...hidden,
  if (hidden.containsAll(invoicePaymentsLegacyKeys)) invoicePaymentsActionKey,
};
