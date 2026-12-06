import '../../international/language_controller.dart';
// ignore_for_file: prefer_interpolation_to_compose_strings

import 'package:flutter/material.dart';

import 'people_cloud_repository.dart';
import 'employee_category_selector.dart';
import 'people_page.dart';
import 'personnel_family_member.dart';

class EmployeePersonnelEditPage extends StatefulWidget {
  const EmployeePersonnelEditPage({
    super.key,
    required this.record,
    this.privacySession,
  });

  final PersonRecord record;
  final PersonnelPrivacySession? privacySession;

  @override
  State<EmployeePersonnelEditPage> createState() =>
      _EmployeePersonnelEditPageState();
}

class _EmployeePersonnelEditPageState extends State<EmployeePersonnelEditPage> {
  final _repository = PeopleCloudRepository.maybeCreate();

  late final TextEditingController _name;
  late final TextEditingController _role;
  late final TextEditingController _employeeNumber;
  late final TextEditingController _department;
  DateTime? _hireDate;
  DateTime? _birthDate;
  bool _birthDateDirty = false;
  late final TextEditingController _phone;
  late final TextEditingController _address;
  late final TextEditingController _emergencyName;
  late final TextEditingController _emergencyRelation;
  late final TextEditingController _emergencyPhone;
  late final TextEditingController _emergencyAddress;
  late final TextEditingController _familyComposition;
  late List<EditableFamilyMember> _familyMembers;
  late String _bloodType;
  bool _saving = false;
  String? _categoryId;
  String? _categoryCompany;
  bool _categoryReady = false;
  bool _categoryDirty = false;
  List<EmployeeCategoryOption> _categories = const [];
  String? _categoryError;
  bool _directAdminSave = false;
  bool _loadingSaveMode = true;

  @override
  void initState() {
    super.initState();
    final record = widget.record;
    _name = TextEditingController(text: record.name);
    _role = TextEditingController(text: record.role);
    _categoryId = record.employeeCategoryId;
    _employeeNumber = TextEditingController(text: record.employeeNumber);
    _department = TextEditingController(text: record.department);
    _hireDate = DateTime.tryParse(record.hireDate);
    _birthDate = DateTime.tryParse(record.birthDate);
    _phone = TextEditingController(text: record.phone);
    _address = TextEditingController(text: record.address);
    _emergencyName = TextEditingController(text: record.emergencyName);
    _emergencyRelation = TextEditingController(text: record.emergencyRelation);
    _emergencyPhone = TextEditingController(text: record.emergencyPhone);
    _emergencyAddress = TextEditingController(text: record.emergencyAddress);
    _familyComposition = TextEditingController(text: record.familyComposition);
    _familyMembers = record.familyMembers
        .map(EditableFamilyMember.fromValue)
        .toList();
    _bloodType = record.bloodType;
    _loadSaveMode();
  }

  Future<void> _loadSaveMode() async {
    final repository = _repository;
    if (repository == null) {
      if (mounted) setState(() => _loadingSaveMode = false);
      return;
    }
    try {
      final member = await repository.membership(
        companyId: widget.privacySession?.company,
      );
      if (widget.record.kind == PersonKind.employee) {
        try {
          final rows = await repository.loadEmployeeCategories(
            member.companyId,
          );
          if (!mounted) return;
          _categoryCompany = member.companyId;
          _categories = [
            for (final row in rows)
              EmployeeCategoryOption(
                id: row['id'].toString(),
                name: row['name'].toString(),
                active: row['active'] == true,
              ),
          ];
          _categoryReady = true;
        } catch (error) {
          if (!mounted) return;
          _categoryError = employeeCategoryLoadMessage(
            error,
            hasSavedCategory: _categoryId != null,
          );
        }
      }
      if (!mounted) return;
      setState(() {
        _directAdminSave = member.role == 'owner' || member.role == 'admin';
        _loadingSaveMode = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loadingSaveMode = false);
    }
  }

  @override
  void dispose() {
    for (final controller in [
      _name,
      _role,
      _employeeNumber,
      _department,
      _phone,
      _address,
      _emergencyName,
      _emergencyRelation,
      _emergencyPhone,
      _emergencyAddress,
      _familyComposition,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    final repository = _repository;
    if (repository == null || _saving) return;
    if (_name.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(SkoLanguageController.tr("名前を入力してください"))),
      );
      return;
    }

    try {
      PeopleCloudRepository.validatePersonnelMetadata({
        'employeeNumber': _employeeNumber.text,
      });
    } catch (error) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(PeopleCloudRepository.personnelSaveError(error)),
        ),
      );
      return;
    }
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          _directAdminSave
              ? SkoLanguageController.tr("社員個人情報を保存しますか？")
              : SkoLanguageController.tr("社員個人情報を変更しますか？"),
        ),
        content: Text(
          _directAdminSave
              ? SkoLanguageController.tr("管理者は承認者設定なしで社員個人情報を直接登録・保存できます。")
              : SkoLanguageController.tr(
                  "登録済みの社員個人情報は直接変更せず、登録済みの承認者へ変更申請を送ります。",
                ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(SkoLanguageController.tr("戻る")),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(
              _directAdminSave
                  ? SkoLanguageController.tr("保存する")
                  : SkoLanguageController.tr("変更申請を送る"),
            ),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _saving = true);
    try {
      final session = widget.privacySession;
      if (session != null) {
        final current = await session.read(
          forExport: true,
          workerIds: {widget.record.id},
        );
        if (current.single['personnelBasicOnly'] == true) {
          throw StateError('個人情報を完全に再取得できないため保存を中止しました。');
        }
        if (!mounted) return;
        session.verify(session.epoch);
      }
      final result = await repository.savePersonnelProfile({
        ...widget.record.toJson(),
        'name': _name.text.trim(),
        'bloodType': _bloodType,
        'role': _role.text.trim(),
        'employeeCategorySubmitted': _categoryReady && _categoryDirty,
        'employeeCategoryId': _categoryId,
        'employeeNumber': _employeeNumber.text.trim(),
        'department': _department.text.trim(),
        'birthDateSubmitted': _birthDateDirty,
        'birthDate': _birthDate?.toIso8601String().substring(0, 10) ?? '',
        'hireDate': _hireDate == null
            ? ''
            : _hireDate!.toIso8601String().substring(0, 10),
        'phone': _phone.text.trim(),
        'address': _address.text.trim(),
        'emergencyName': _emergencyName.text.trim(),
        'emergencyRelation': _emergencyRelation.text.trim(),
        'emergencyPhone': _emergencyPhone.text.trim(),
        'emergencyAddress': _emergencyAddress.text.trim(),
        'familyComposition': _familyComposition.text.trim(),
        'familyMembers': [
          for (final member in _familyMembers) member.toValue().toJson(),
        ],
      }, expectedCompany: widget.privacySession?.company ?? _categoryCompany);
      if (!mounted) return;
      final pending = result['requires_approval'] == true;
      final required = (result['required_approvals'] as num?)?.toInt() ?? 1;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            pending
                ? SkoLanguageController.trParams(
                    "変更申請を送信しました。{value0}名の承認後に反映されます。",
                    {"value0": required},
                  )
                : SkoLanguageController.tr("社員個人情報を保存しました"),
          ),
        ),
      );
      Navigator.of(context).pop(!pending);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            SkoLanguageController.trParams("保存できませんでした: {value0}", {
              "value0": PeopleCloudRepository.personnelSaveError(error),
            }),
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _addCategory() async {
    final repository = _repository;
    final company = _categoryCompany;
    if (repository == null || company == null || _saving) return;
    final controller = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(SkoLanguageController.tr("従業員区分を追加")),
        content: TextField(
          controller: controller,
          maxLength: 40,
          decoration: InputDecoration(
            labelText: SkoLanguageController.tr("区分名"),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(SkoLanguageController.tr("戻る")),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, controller.text.trim()),
            child: Text(SkoLanguageController.tr("追加")),
          ),
        ],
      ),
    );
    controller.dispose();
    if (!mounted || name == null || name.isEmpty) return;
    try {
      await repository.addEmployeeCategory(company, name);
      final rows = await repository.loadEmployeeCategories(company);
      if (!mounted) return;
      setState(
        () => _categories = [
          for (final row in rows)
            EmployeeCategoryOption(
              id: row['id'].toString(),
              name: row['name'].toString(),
              active: row['active'] == true,
            ),
        ],
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            SkoLanguageController.trParams("追加できませんでした: {value0}", {
              "value0": error,
            }),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    SkoLanguageController.watch(context);
    return Scaffold(
      appBar: AppBar(title: Text(SkoLanguageController.tr("社員個人情報を編集"))),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Text(
                _directAdminSave
                    ? SkoLanguageController.tr(
                        "管理者は社員個人情報を直接登録・保存できます。承認者の設定は不要です。",
                      )
                    : SkoLanguageController.tr(
                        "未登録なら直接保存されます。登録済み情報の変更は、1〜3名で登録した承認者の承認後に反映されます。",
                      ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          _field(_name, '名前'),
          const SizedBox(height: 10),
          TextField(
            controller: _employeeNumber,
            enabled: !_saving,
            maxLength: 40,
            decoration: InputDecoration(
              labelText: SkoLanguageController.tr("社員番号"),
              helperText: SkoLanguageController.tr(
                "未入力なら自動採番します。同じ会社内で重複する番号は使えません。",
              ),
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 10),
          if (widget.record.kind == PersonKind.employee) ...[
            if (_categoryReady)
              EmployeeCategorySelector(
                options: _categories,
                selectedId: _categoryId,
                onChanged: (value) => setState(() {
                  _categoryId = value;
                  _categoryDirty = true;
                }),
                onAdd: _saving ? null : _addCategory,
              )
            else if (_categoryError != null)
              Text(_categoryError!),
            const SizedBox(height: 10),
          ],
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(SkoLanguageController.tr("生年月日")),
            subtitle: Text(
              widget.record.birthDateContractVersion != 1
                  ? SkoLanguageController.tr("生年月日の登録は準備中です")
                  : _birthDate
                            ?.toIso8601String()
                            .substring(0, 10)
                            .replaceAll('-', '/') ??
                        SkoLanguageController.tr("未登録"),
            ),
            trailing: _birthDate == null
                ? null
                : IconButton(
                    tooltip: SkoLanguageController.tr("生年月日を未登録に戻す"),
                    onPressed:
                        _saving || widget.record.birthDateContractVersion != 1
                        ? null
                        : () => setState(() {
                            _birthDate = null;
                            _birthDateDirty = true;
                          }),
                    icon: const Icon(Icons.clear),
                  ),
            onTap: _saving || widget.record.birthDateContractVersion != 1
                ? null
                : () async {
                    final now = DateTime.now();
                    final selected = await showDatePicker(
                      context: context,
                      initialDate: _birthDate ?? DateTime(now.year - 30),
                      firstDate: DateTime(1900),
                      lastDate: DateTime(now.year, now.month, now.day),
                    );
                    if (selected != null && mounted) {
                      setState(() {
                        _birthDate = selected;
                        _birthDateDirty = true;
                      });
                    }
                  },
          ),
          const SizedBox(height: 10),
          _field(_department, '所属'),
          const SizedBox(height: 10),
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(SkoLanguageController.tr("入社日")),
            subtitle: Text(
              _hireDate == null
                  ? SkoLanguageController.tr("未登録")
                  : _hireDate!
                        .toIso8601String()
                        .substring(0, 10)
                        .replaceAll('-', '/'),
            ),
            leading: const Icon(Icons.event_outlined),
            trailing: _hireDate == null
                ? const Icon(Icons.chevron_right)
                : IconButton(
                    tooltip: SkoLanguageController.tr("入社日を未登録に戻す"),
                    onPressed: _saving
                        ? null
                        : () => setState(() => _hireDate = null),
                    icon: const Icon(Icons.clear),
                  ),
            onTap: _saving
                ? null
                : () async {
                    final selected = await showDatePicker(
                      context: context,
                      initialDate: _hireDate ?? DateTime.now(),
                      firstDate: DateTime(1900),
                      lastDate: DateTime(2100),
                    );
                    if (selected != null && mounted) {
                      setState(() => _hireDate = selected);
                    }
                  },
          ),
          const SizedBox(height: 10),
          DropdownButtonFormField<String>(
            initialValue: _bloodType.isEmpty ? null : _bloodType,
            decoration: InputDecoration(
              labelText: SkoLanguageController.tr("血液型"),
              border: OutlineInputBorder(),
            ),
            items: [
              DropdownMenuItem(
                value: 'A',
                child: Text(SkoLanguageController.tr("A型")),
              ),
              DropdownMenuItem(
                value: 'B',
                child: Text(SkoLanguageController.tr("B型")),
              ),
              DropdownMenuItem(
                value: 'O',
                child: Text(SkoLanguageController.tr("O型")),
              ),
              DropdownMenuItem(
                value: 'AB',
                child: Text(SkoLanguageController.tr("AB型")),
              ),
              DropdownMenuItem(
                value: '不明',
                child: Text(SkoLanguageController.tr("不明")),
              ),
            ],
            onChanged: _saving
                ? null
                : (value) => setState(() => _bloodType = value ?? ''),
          ),
          const SizedBox(height: 10),
          _field(_role, '職種'),
          const SizedBox(height: 10),
          _field(_phone, '電話番号', keyboardType: TextInputType.phone),
          const SizedBox(height: 10),
          _field(_address, '住所'),
          const SizedBox(height: 18),
          Text(
            SkoLanguageController.tr("緊急連絡先"),
            style: TextStyle(fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 10),
          _field(_emergencyName, '氏名'),
          const SizedBox(height: 10),
          _field(_emergencyRelation, '続柄'),
          const SizedBox(height: 10),
          _field(_emergencyPhone, '電話番号', keyboardType: TextInputType.phone),
          const SizedBox(height: 10),
          _field(_emergencyAddress, '住所'),
          const SizedBox(height: 20),
          Text(
            SkoLanguageController.tr("家族・扶養情報"),
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 6),
          Text(SkoLanguageController.tr("社員一覧には表示しません。社会保険等の手続き用の個別情報です。")),
          const SizedBox(height: 10),
          _field(_familyComposition, '家族構成'),
          const SizedBox(height: 10),
          for (var i = 0; i < _familyMembers.length; i++) _familyMemberCard(i),
          OutlinedButton.icon(
            onPressed: _saving
                ? null
                : () => setState(
                    () => _familyMembers.add(EditableFamilyMember()),
                  ),
            icon: const Icon(Icons.person_add_alt_1_outlined),
            label: Text(SkoLanguageController.tr("配偶者・子供・扶養家族を追加")),
          ),
          const SizedBox(height: 18),
          FilledButton.icon(
            onPressed: _saving || _loadingSaveMode ? null : _save,
            icon: Icon(
              _directAdminSave ? Icons.save_outlined : Icons.approval_outlined,
            ),
            label: Text(
              _saving
                  ? (_directAdminSave
                        ? SkoLanguageController.tr("保存中…")
                        : SkoLanguageController.tr("送信中…"))
                  : (_directAdminSave
                        ? SkoLanguageController.tr("保存する")
                        : SkoLanguageController.tr("変更申請を送る")),
            ),
          ),
        ],
      ),
    );
  }

  Widget _familyMemberCard(int index) {
    final member = _familyMembers[index];
    final birth = member.birthDate;
    final age = member.toValue().ageOn();

    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 12, 8, 12),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    initialValue: member.name,
                    enabled: !_saving,
                    decoration: InputDecoration(
                      labelText: SkoLanguageController.tr("氏名"),
                      border: OutlineInputBorder(),
                    ),
                    onChanged: (value) => member.name = value,
                  ),
                ),
                const SizedBox(width: 8),
                IconButton(
                  tooltip: SkoLanguageController.tr("家族情報を削除"),
                  onPressed: _saving
                      ? null
                      : () => setState(() => _familyMembers.removeAt(index)),
                  icon: const Icon(Icons.remove_circle_outline),
                ),
              ],
            ),
            const SizedBox(height: 10),
            TextFormField(
              initialValue: member.relation,
              enabled: !_saving,
              decoration: InputDecoration(
                labelText: SkoLanguageController.tr("続柄（夫・妻・子・扶養家族など）"),
                border: OutlineInputBorder(),
              ),
              onChanged: (value) => member.relation = value,
            ),
            const SizedBox(height: 10),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.cake_outlined),
              title: Text(SkoLanguageController.tr("誕生日")),
              subtitle: Text(
                birth == null
                    ? SkoLanguageController.tr("未登録")
                    : birth.year.toString() +
                          '/' +
                          birth.month.toString().padLeft(2, '0') +
                          '/' +
                          birth.day.toString().padLeft(2, '0') +
                          (age == null
                              ? ''
                              : SkoLanguageController.trParams(
                                  "　現在 {value0}歳",
                                  {"value0": age.toString()},
                                )),
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: _saving
                  ? null
                  : () async {
                      final now = DateTime.now();
                      final selected = await showDatePicker(
                        context: context,
                        initialDate: birth ?? DateTime(now.year - 30),
                        firstDate: DateTime(1900),
                        lastDate: now,
                      );
                      if (selected == null || !mounted) return;
                      setState(() => member.birthDate = selected);
                    },
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(SkoLanguageController.tr("扶養家族として登録")),
              subtitle: Text(SkoLanguageController.tr("社会保険等で扶養対象として扱う場合にON")),
              value: member.isDependent,
              onChanged: _saving
                  ? null
                  : (value) => setState(() => member.isDependent = value),
            ),
          ],
        ),
      ),
    );
  }

  Widget _field(
    TextEditingController controller,
    String label, {
    TextInputType? keyboardType,
  }) => TextField(
    controller: controller,
    enabled: !_saving,
    keyboardType: keyboardType,
    decoration: InputDecoration(
      labelText: SkoLanguageController.tr(label),
      border: const OutlineInputBorder(),
    ),
  );
}
