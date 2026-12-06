import 'package:flutter/material.dart';
import '../people/member_card_permission.dart';

const supportReadAddonKeys170 = {'expense_claims', 'document_warehouse'};
const supportPermissionCards170 = <MemberCardDefinition>[
  ...memberPermissionCards,
  MemberCardDefinition(
    'expense_claims',
    '経費申請',
    Icons.receipt_long_outlined,
    supportsEditing: false,
  ),
  MemberCardDefinition(
    'document_warehouse',
    '書類倉庫',
    Icons.inventory_2_outlined,
    supportsEditing: false,
  ),
];
Set<String> get knownSupportCardKeys170 => {
  for (final c in supportPermissionCards170) c.key,
};

Map<String, bool> supportExtraContext170(
  Object? value, {
  required String actor,
  required String company,
  required String sub,
  required String session,
}) {
  if (value is! Map ||
      value['protocol'] != 'sko-support-extras-v170' ||
      value['actor_id'] != actor ||
      value['company_id'] != company ||
      value['sub_id'] != sub ||
      value['session_id'] != session ||
      value['addons'] is! Map) {
    throw const FormatException('Invalid support read-only scope');
  }
  final addons = value['addons'] as Map;
  if (addons.length != supportReadAddonKeys170.length ||
      addons.keys.any((k) => !supportReadAddonKeys170.contains(k)) ||
      addons.values.any((v) => v is! bool)) {
    throw const FormatException('Invalid support add-ons');
  }
  return {for (final key in supportReadAddonKeys170) key: addons[key] as bool};
}
