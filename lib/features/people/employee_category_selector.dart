import '../../international/language_controller.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// A missing bootstrap endpoint may also indicate a stale schema cache; do not
/// treat other RPC, permission, or network failures as an uninstalled feature.
String employeeCategoryLoadMessage(
  Object error, {
  required bool hasSavedCategory,
}) {
  if (!hasSavedCategory &&
      error is PostgrestException &&
      error.code == 'PGRST202' &&
      RegExp(r'\bensure_employee_categories\b').hasMatch(error.message)) {
    return SkoLanguageController.tr('従業員区分は現在利用できません。社員情報は引き続き編集できます。');
  }
  return SkoLanguageController.tr('区分を読み込めません。再読み込みしてください。');
}

/// Persisted options must come from the current company; no default is assigned
/// to existing workers until an administrator explicitly chooses one.
class EmployeeCategoryOption {
  const EmployeeCategoryOption({
    required this.id,
    required this.name,
    this.active = true,
  });
  final String id;
  final String name;
  final bool active;
}

/// Selection is local until the owning personnel save flow succeeds.
class EmployeeCategorySelector extends StatelessWidget {
  const EmployeeCategorySelector({
    super.key,
    required this.options,
    required this.selectedId,
    required this.onChanged,
    this.onAdd,
  });
  final List<EmployeeCategoryOption> options;
  final String? selectedId;
  final ValueChanged<String?> onChanged;
  final VoidCallback? onAdd;

  @override
  Widget build(BuildContext context) {
    SkoLanguageController.watch(context);
    final visible = options
        .where((o) => o.active || o.id == selectedId)
        .toList();
    final matches = visible.where((o) => o.id == selectedId).length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        DropdownButtonFormField<String>(
          initialValue: matches == 1 ? selectedId : null,
          decoration: InputDecoration(
            labelText: SkoLanguageController.tr("従業員区分"),
          ),
          hint: Text(selectedId != null && matches != 1 ? SkoLanguageController.tr("区分を確認できません") : SkoLanguageController.tr("未設定")),
          items: [
            DropdownMenuItem<String>(
              value: null,
              child: Text(SkoLanguageController.tr("未設定")),
            ),
            for (final option in visible)
              DropdownMenuItem(
                value: option.id,
                child: Text(
                  option.active ? option.name : SkoLanguageController.trParams("{value0}（使用停止）", {"value0": option.name}),
                ),
              ),
          ],
          onChanged: onChanged,
        ),
        if (onAdd != null)
          TextButton.icon(
            onPressed: onAdd,
            icon: const Icon(Icons.add),
            label: Text(SkoLanguageController.tr("区分を追加")),
          ),
      ],
    );
  }
}
