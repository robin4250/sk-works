import 'package:flutter/material.dart';

import '../../international/language_controller.dart';
import '../../international/language_switcher.dart';

class InvoicePaymentsPage extends StatelessWidget {
  const InvoicePaymentsPage({
    super.key,
    required this.availableKeys,
    required this.onOpen,
  });

  final Set<String> availableKeys;
  final Future<void> Function(String) onOpen;

  @override
  Widget build(BuildContext context) {
    SkoLanguageController.watch(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(SkoLanguageController.tr('請求・支払')),
        bottom: skoLanguageAppBarBottom(context),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          for (final entry in const <(String, String, IconData)>[
            ('invoices', '請求書', Icons.receipt_long_outlined),
            ('payment_certificates', '支払証明書', Icons.description_outlined),
          ])
            if (availableKeys.contains(entry.$1))
              Card(
                child: ListTile(
                  leading: Icon(entry.$3),
                  title: Text(SkoLanguageController.tr(entry.$2)),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => onOpen(entry.$1),
                ),
              ),
        ],
      ),
    );
  }
}
