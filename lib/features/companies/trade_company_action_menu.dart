import '../../branding/company_logo_text113.dart';
import 'package:flutter/material.dart';

import '../../international/language_controller.dart';

class TradeCompanyMenuAction<T> {
  const TradeCompanyMenuAction(
    this.value,
    this.icon,
    this.label,
    this.description,
  );
  final T value;
  final IconData icon;
  final String label;
  final String description;
}

/// A full page keeps company destinations visible on small screens.
/// Authorization remains with each caller.
class TradeCompanyActionMenu<T> extends StatelessWidget {
  const TradeCompanyActionMenu({
    super.key,
    required this.companyName,
    required this.actions,
    this.otherActions = const [],
  });

  final String companyName;
  final List<TradeCompanyMenuAction<T>> actions;
  final List<TradeCompanyMenuAction<T>> otherActions;

  @override
  Widget build(BuildContext context) {
    String tr(String text) => SkoLanguageController.tr(text);
    Widget tile(TradeCompanyMenuAction<T> action) => Card(
      margin: const EdgeInsets.only(bottom: 8),
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: Icon(
          action.icon,
          color: Theme.of(context).colorScheme.primary,
        ),
        title: CompanyLogoText113(
          tr(action.label),
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        subtitle: CompanyLogoText113(tr(action.description)),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => Navigator.of(context).pop(action.value),
      ),
    );
    return Scaffold(
      appBar: AppBar(title: CompanyLogoText113(companyName)),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              for (final action in actions) tile(action),
              if (otherActions.isNotEmpty)
                ExpansionTile(
                  title: CompanyLogoText113(tr('その他の操作')),
                  children: [for (final action in otherActions) tile(action)],
                ),
            ],
          ),
        ),
      ),
    );
  }
}
