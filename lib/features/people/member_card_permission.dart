import 'package:flutter/material.dart';

import '../../international/language_controller.dart';

/// Only cards with an enforced server read/write contract are editable here.
/// A menu entry is not itself an authorization grant.
enum MemberCardAccess {
  none('開けない', 'No access'),
  read('閲覧のみ', 'Read only'),
  edit('編集OK', 'Can edit');

  const MemberCardAccess(this._japanese, this._english);
  final String _japanese;
  final String _english;
  String get label => SkoLanguageController.isEnglish ? _english : _japanese;
}

class MemberCardDefinition {
  const MemberCardDefinition(
    this.key,
    this.label,
    this.icon, {
    this.supported = false,
    this.supportsEditing = true,
  });
  final String key;
  final String label;
  final IconData icon;
  final bool supported;
  final bool supportsEditing;

  MemberCardAccess displayedAccess(MemberCardAccess access) =>
      !supportsEditing && access == MemberCardAccess.edit
      ? MemberCardAccess.read
      : access;
}

const memberPermissionCards = <MemberCardDefinition>[
  MemberCardDefinition(
    'company_tax_rates',
    '税率設定',
    Icons.percent,
    supported: true,
  ),
  MemberCardDefinition(
    'payroll_settings',
    '個別給与設定',
    Icons.manage_accounts_outlined,
    supported: true,
  ),
  MemberCardDefinition(
    'payroll_adjustments',
    '給与調整',
    Icons.price_change_outlined,
    supported: true,
  ),
  MemberCardDefinition(
    'company_documents',
    '会社データ',
    Icons.business_center_outlined,
  ),
  MemberCardDefinition(
    'admin_sites',
    '現場管理',
    Icons.admin_panel_settings_outlined,
  ),
  MemberCardDefinition('trade_documents', '書類制作', Icons.description_outlined),
  MemberCardDefinition(
    'invoice_payments',
    '請求・支払',
    Icons.receipt_long_outlined,
  ),
  MemberCardDefinition('payroll_review', '給料一覧', Icons.fact_check_outlined),
  MemberCardDefinition(
    'attendance_list',
    '出勤表一覧',
    Icons.calendar_month_outlined,
    supportsEditing: false,
  ),
  MemberCardDefinition(
    'attendance_today',
    '本日の出勤',
    Icons.groups_outlined,
    supportsEditing: false,
  ),
  MemberCardDefinition(
    'shift_schedule',
    'シフト表',
    Icons.calendar_month_outlined,
    supportsEditing: false,
  ),
  MemberCardDefinition('vehicle_routes', '車両ルート', Icons.route_outlined),
  MemberCardDefinition('employee_register', '従業員登録', Icons.person_add_alt_1),
  MemberCardDefinition(
    'employee_resources',
    '社員資格書類',
    Icons.folder_shared_outlined,
  ),
  MemberCardDefinition(
    'trade_companies',
    '連携会社登録',
    Icons.business_center_outlined,
  ),
  MemberCardDefinition(
    'company_common_allowances',
    '社内共通手当',
    Icons.payments_outlined,
  ),
];

Set<String> get knownMemberCardKeys => {
  for (final card in memberPermissionCards) card.key,
};

Set<String> get supportedMemberCardKeys => {
  for (final card in memberPermissionCards)
    if (card.supported) card.key,
};

/// Called only when a user saves the editor, never when displaying a receipt.
/// Keep the original snapshot intact for the server's compare-and-swap check.
Map<String, MemberCardAccess> memberCardGrantsForSave(
  Map<String, MemberCardAccess> cards,
) => Map.unmodifiable({
  for (final entry in cards.entries)
    entry.key:
        memberPermissionCards
            .where((card) => card.key == entry.key)
            .firstOrNull
            ?.displayedAccess(entry.value) ??
        entry.value,
});

class MemberCardGrantSnapshot {
  MemberCardGrantSnapshot({
    required this.companyId,
    required this.userId,
    required this.role,
    required this.revision,
    required Map<String, MemberCardAccess> cards,
  }) : cards = Map.unmodifiable(cards);

  final String companyId;
  final String userId;
  final String role;
  final int revision;
  final Map<String, MemberCardAccess> cards;

  factory MemberCardGrantSnapshot.fromJson(
    Object? raw, {
    required String userId,
  }) {
    if (raw is! Map ||
        raw['contract_version'] != 2 ||
        raw['user_id'] != userId ||
        raw['company_id'] is! String ||
        !RegExp(
          r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
        ).hasMatch(raw['company_id'] as String) ||
        !['worker', 'manager', 'viewer'].contains(raw['role']) ||
        raw['revision'] is! int ||
        ((raw['revision'] as int) < 0 ||
            (raw['revision'] as int) > 9007199254740990) ||
        raw['cards'] is! Map) {
      throw StateError('カードの権限を読み込めませんでした。');
    }
    final values = raw['cards'] as Map;
    if (values.keys.toSet().difference(knownMemberCardKeys).isNotEmpty ||
        supportedMemberCardKeys.difference(values.keys.toSet()).isNotEmpty ||
        values.values.any((v) => !['none', 'read', 'edit'].contains(v)) ||
        values['shift_schedule'] == 'edit' ||
        values['attendance_today'] == 'edit') {
      throw StateError('カードの権限を読み込めませんでした。');
    }
    return MemberCardGrantSnapshot(
      companyId: raw['company_id'] as String,
      userId: userId,
      role: raw['role'] as String,
      revision: raw['revision'] as int,
      cards: {
        for (final e in values.entries)
          e.key as String: MemberCardAccess.values.byName(e.value as String),
      },
    );
  }
}

/// Shows the exact card changes before a permission write is confirmed.
class MemberCardChangeSummary extends StatelessWidget {
  const MemberCardChangeSummary({
    super.key,
    required this.before,
    required this.after,
  });

  final Map<String, MemberCardAccess> before;
  final Map<String, MemberCardAccess> after;

  @override
  Widget build(BuildContext context) {
    SkoLanguageController.watch(context);
    final changes = memberPermissionCards.where(
      (card) =>
          before.containsKey(card.key) &&
          after.containsKey(card.key) &&
          before[card.key] != after[card.key],
    );
    if (changes.isEmpty) {
      return Text(
        SkoLanguageController.isEnglish
            ? 'Card access will stay the same.'
            : 'カードごとの権限は変更しません。',
      );
    }
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final card in changes)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  SkoLanguageController.tr(card.label),
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                Text('${before[card.key]!.label} → ${after[card.key]!.label}'),
              ],
            ),
          ),
      ],
    );
  }
}

class MemberCardAccessSelector extends StatelessWidget {
  const MemberCardAccessSelector({
    super.key,
    required this.card,
    required this.access,
    required this.onChanged,
    this.available,
  });
  final MemberCardDefinition card;
  final MemberCardAccess access;
  final ValueChanged<MemberCardAccess>? onChanged;
  final bool? available;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          CircleAvatar(child: Icon(card.icon)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  SkoLanguageController.tr(card.label),
                  style: const TextStyle(fontWeight: FontWeight.w900),
                ),
                if (available ?? card.supported)
                  DropdownButtonFormField<MemberCardAccess>(
                    key: ValueKey((card.key, card.displayedAccess(access))),
                    initialValue: card.displayedAccess(access),
                    items: [
                      for (final value in MemberCardAccess.values)
                        if (card.supportsEditing ||
                            value != MemberCardAccess.edit)
                          DropdownMenuItem(
                            value: value,
                            child: Text(value.label),
                          ),
                    ],
                    onChanged: onChanged == null
                        ? null
                        : (value) {
                            if (value != null) onChanged!(value);
                          },
                  )
                else
                  Text(
                    SkoLanguageController.isEnglish
                        ? 'Per-card access is not available yet. Existing permissions are preserved.'
                        : 'このカードの個別設定は準備中です。現在の権限を維持します。',
                  ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}
