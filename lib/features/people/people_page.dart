import '../../branding/company_logo_text113.dart';
import '../../widgets/task_page.dart';
import '../../international/language_controller.dart';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'personnel_family_member.dart';

enum PersonKind { employee, partnerCompany, partnerWorker }

extension PersonKindLabel on PersonKind {
  String get label => switch (this) {
    PersonKind.employee => SkoLanguageController.tr('社員'),
    PersonKind.partnerCompany => SkoLanguageController.tr('協力会社'),
    PersonKind.partnerWorker => SkoLanguageController.tr('協力会社従業員'),
  };
}

class PersonRecord {
  const PersonRecord({
    required this.id,
    required this.kind,
    required this.name,
    this.companyName = '',
    this.phone = '',
    this.email = '',
    this.role = '',
    this.employeeCategoryId,
    this.employeeCategoryName = '',
    this.employeeNumber = '',
    this.department = '',
    this.hireDate = '',
    this.birthDate = '',
    this.birthDateContractVersion = 0,
    this.notes = '',
    this.active = true,
    this.createdAt = '',
    this.updatedAt = '',
    this.bloodType = '',
    this.address = '',
    this.emergencyName = '',
    this.emergencyRelation = '',
    this.emergencyPhone = '',
    this.emergencyAddress = '',
    this.familyComposition = '',
    this.familyMembers = const [],
  });

  final String id;
  final PersonKind kind;
  final String name;
  final String companyName;
  final String phone;
  final String email;
  final String role;
  final String? employeeCategoryId;
  final String employeeCategoryName;
  final String employeeNumber;
  final String department;
  final String hireDate;
  final String birthDate;
  final int birthDateContractVersion;
  final String notes;
  final bool active;
  final String createdAt;
  final String updatedAt;
  final String bloodType;
  final String address;
  final String emergencyName;
  final String emergencyRelation;
  final String emergencyPhone;
  final String emergencyAddress;
  final String familyComposition;
  final List<PersonnelFamilyMember> familyMembers;

  Map<String, Object?> toJson() => {
    'id': id,
    'kind': kind.name,
    'name': name,
    'companyName': companyName,
    'phone': phone,
    'email': email,
    'role': role,
    'employeeCategoryId': employeeCategoryId,
    'employeeCategoryName': employeeCategoryName,
    'employeeNumber': employeeNumber,
    'department': department,
    'hireDate': hireDate,
    'birthDate': birthDate,
    'birthDateContractVersion': birthDateContractVersion,
    'notes': notes,
    'active': active,
    'createdAt': createdAt,
    'updatedAt': updatedAt,
    'bloodType': bloodType,
    'address': address,
    'emergencyName': emergencyName,
    'emergencyRelation': emergencyRelation,
    'emergencyPhone': emergencyPhone,
    'emergencyAddress': emergencyAddress,
    'familyComposition': familyComposition,
    'familyMembers': familyMembers.map((item) => item.toJson()).toList(),
  };

  factory PersonRecord.fromJson(Map<String, dynamic> json) {
    return PersonRecord(
      id: json['id']?.toString() ?? '',
      kind: PersonKind.values.firstWhere(
        (value) => value.name == json['kind'],
        orElse: () => PersonKind.employee,
      ),
      name: json['name']?.toString() ?? '',
      companyName: json['companyName']?.toString() ?? '',
      phone: json['phone']?.toString() ?? '',
      email: json['email']?.toString() ?? '',
      role: json['role']?.toString() ?? '',
      employeeCategoryId: json['employeeCategoryId']?.toString(),
      employeeCategoryName: json['employeeCategoryName']?.toString() ?? '',
      employeeNumber:
          (json['employeeNumber'] ?? json['employee_number'])?.toString() ?? '',
      department: json['department']?.toString() ?? '',
      hireDate: (json['hireDate'] ?? json['hire_date'])?.toString() ?? '',
      birthDate: (json['birthDate'] ?? json['birth_date'])?.toString() ?? '',
      birthDateContractVersion:
          (json['birthDateContractVersion'] ??
                  json['birth_date_contract_version']) ==
              1
          ? 1
          : 0,
      notes: json['notes']?.toString() ?? '',
      active: json['active'] is bool ? json['active'] as bool : true,
      createdAt: json['createdAt']?.toString() ?? '',
      updatedAt: json['updatedAt']?.toString() ?? '',
      bloodType: json['bloodType']?.toString() ?? '',
      address: json['address']?.toString() ?? '',
      emergencyName: json['emergencyName']?.toString() ?? '',
      emergencyRelation: json['emergencyRelation']?.toString() ?? '',
      emergencyPhone: json['emergencyPhone']?.toString() ?? '',
      emergencyAddress: json['emergencyAddress']?.toString() ?? '',
      familyComposition: json['familyComposition']?.toString() ?? '',
      familyMembers: json['familyMembers'] is List
          ? [
              for (final item in json['familyMembers'] as List<dynamic>)
                if (item is Map)
                  PersonnelFamilyMember.fromJson(
                    Map<String, dynamic>.from(item),
                  ),
            ]
          : const [],
    );
  }
}

class PeoplePage extends StatefulWidget {
  const PeoplePage({super.key});

  @override
  State<PeoplePage> createState() => _PeoplePageState();
}

class _PeoplePageState extends State<PeoplePage> {
  static const _storageKey = 'sk_works_people_v2';
  final _records = <PersonRecord>[];
  String _query = '';
  PersonKind? _filter;
  bool _loading = true;

  static const _samples = [
    PersonRecord(
      id: 'employee-yamada',
      kind: PersonKind.employee,
      name: '山田 太郎',
      phone: '090-0000-0000',
      role: '現場責任者',
    ),
    PersonRecord(
      id: 'partner-sample',
      kind: PersonKind.partnerCompany,
      name: '株式会社サンプル工業',
      phone: '03-0000-0000',
      role: '足場・雑工',
    ),
  ];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    var loaded = <PersonRecord>[];
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_storageKey);
      if (raw != null && raw.isNotEmpty) {
        final decoded = jsonDecode(raw) as List<dynamic>;
        loaded = decoded
            .map((item) => PersonRecord.fromJson(item as Map<String, dynamic>))
            .toList();
      }
    } catch (_) {
      loaded = [];
    }
    if (loaded.isEmpty) loaded = List<PersonRecord>.from(_samples);
    if (!mounted) return;
    setState(() {
      _records
        ..clear()
        ..addAll(loaded);
      _loading = false;
    });
  }

  Future<void> _save() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _storageKey,
        jsonEncode(_records.map((record) => record.toJson()).toList()),
      );
    } catch (_) {
      // Local persistence is best-effort in the prototype phase.
    }
  }

  @override
  Widget build(BuildContext context) {
    SkoLanguageController.watch(context);
    final needle = _query.trim().toLowerCase();
    final filtered = _records.where((record) {
      final matchesKind = _filter == null || record.kind == _filter;
      final haystack = [
        record.name,
        record.companyName,
        record.phone,
        record.email,
        record.role,
        record.notes,
      ].join(' ').toLowerCase();
      return matchesKind && (needle.isEmpty || haystack.contains(needle));
    }).toList();

    return Scaffold(
      appBar: AppBar(title: CompanyLogoText113(SkoLanguageController.tr("社員・協力会社"))),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _loading ? null : _add,
        icon: const Icon(Icons.person_add_alt_1),
        label: CompanyLogoText113(SkoLanguageController.tr("新規登録")),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              child: TextField(
                decoration: InputDecoration(
                  prefixIcon: Icon(Icons.search),
                  hintText: SkoLanguageController.tr("氏名・会社名・電話番号などで検索"),
                ),
                onChanged: (value) => setState(() => _query = value),
              ),
            ),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  ChoiceChip(
                    label: CompanyLogoText113(SkoLanguageController.tr("すべて")),
                    selected: _filter == null,
                    onSelected: (_) => setState(() => _filter = null),
                  ),
                  const SizedBox(width: 8),
                  for (final kind in PersonKind.values) ...[
                    ChoiceChip(
                      label: CompanyLogoText113(kind.label),
                      selected: _filter == kind,
                      onSelected: (_) => setState(() => _filter = kind),
                    ),
                    const SizedBox(width: 8),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : filtered.isEmpty
                  ? Center(
                      child: CompanyLogoText113(SkoLanguageController.tr("該当する登録はありません")),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 96),
                      itemCount: filtered.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 8),
                      itemBuilder: (context, index) {
                        final record = filtered[index];
                        final subtitleParts = <String>[
                          record.kind.label,
                          if (record.companyName.isNotEmpty) record.companyName,
                          if (record.role.isNotEmpty) record.role,
                          if (record.phone.isNotEmpty) record.phone,
                        ];
                        return Card(
                          child: ListTile(
                            leading: CircleAvatar(
                              child: Icon(
                                record.kind == PersonKind.partnerCompany
                                    ? Icons.business_outlined
                                    : Icons.person_outline,
                              ),
                            ),
                            title: CompanyLogoText113(
                              record.name,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            subtitle: CompanyLogoText113(subtitleParts.join(' / ')),
                            trailing: const Icon(Icons.chevron_right),
                            onTap: () => _showDetails(record),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _add() async {
    final record = await Navigator.of(context).push<PersonRecord>(
      MaterialPageRoute(builder: (_) => const PersonFormPage()),
    );
    if (record == null) return;
    setState(() => _records.insert(0, record));
    await _save();
  }

  void _showDetails(PersonRecord record) {
    showTaskSheetPage<void>(
      pageTitle: SkoLanguageController.isEnglish ? "Person details" : "人員の詳細",
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CompanyLogoText113(record.name, style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 12),
              CompanyLogoText113(
                SkoLanguageController.trParams("区分: {value0}", {
                  "value0": record.kind.label,
                }),
              ),
              if (record.companyName.isNotEmpty)
                CompanyLogoText113(
                  SkoLanguageController.trParams("会社: {value0}", {
                    "value0": record.companyName,
                  }),
                ),
              if (record.role.isNotEmpty)
                CompanyLogoText113(
                  SkoLanguageController.trParams("役割・職種: {value0}", {
                    "value0": record.role,
                  }),
                ),
              if (record.phone.isNotEmpty)
                CompanyLogoText113(
                  SkoLanguageController.trParams("電話: {value0}", {
                    "value0": record.phone,
                  }),
                ),
              if (record.email.isNotEmpty)
                CompanyLogoText113(
                  SkoLanguageController.trParams("メール: {value0}", {
                    "value0": record.email,
                  }),
                ),
              if (record.notes.isNotEmpty)
                CompanyLogoText113(
                  SkoLanguageController.trParams("備考: {value0}", {
                    "value0": record.notes,
                  }),
                ),
              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: () async {
                  Navigator.pop(sheetContext);
                  setState(() => _records.remove(record));
                  await _save();
                },
                icon: const Icon(Icons.delete_outline),
                label: CompanyLogoText113(SkoLanguageController.tr("削除")),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class PersonFormPage extends StatefulWidget {
  const PersonFormPage({super.key});

  @override
  State<PersonFormPage> createState() => _PersonFormPageState();
}

class _PersonFormPageState extends State<PersonFormPage> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _company = TextEditingController();
  final _phone = TextEditingController();
  final _email = TextEditingController();
  final _role = TextEditingController();
  final _notes = TextEditingController();
  final _address = TextEditingController();
  final _emergencyName = TextEditingController();
  final _emergencyRelation = TextEditingController();
  final _emergencyPhone = TextEditingController();
  final _emergencyAddress = TextEditingController();
  String _bloodType = '';
  PersonKind _kind = PersonKind.employee;

  @override
  void dispose() {
    for (final controller in [
      _name,
      _company,
      _phone,
      _email,
      _role,
      _notes,
      _address,
      _emergencyName,
      _emergencyRelation,
      _emergencyPhone,
      _emergencyAddress,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    SkoLanguageController.watch(context);
    return Scaffold(
      appBar: AppBar(title: CompanyLogoText113(SkoLanguageController.tr("社員・協力会社 - 新規登録"))),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              DropdownButtonFormField<PersonKind>(
                isExpanded: true,
                initialValue: _kind,
                decoration: InputDecoration(
                  labelText: SkoLanguageController.tr("区分"),
                ),
                items: PersonKind.values
                    .map(
                      (kind) => DropdownMenuItem(
                        value: kind,
                        child: CompanyLogoText113(
                          kind.label,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    )
                    .toList(),
                onChanged: (value) => setState(() => _kind = value ?? _kind),
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _name,
                decoration: InputDecoration(
                  labelText: _kind == PersonKind.partnerCompany
                      ? SkoLanguageController.tr("会社名")
                      : SkoLanguageController.tr("氏名"),
                ),
                validator: (value) => value == null || value.trim().isEmpty
                    ? SkoLanguageController.tr('名称を入力してください')
                    : null,
              ),
              const SizedBox(height: 14),
              if (_kind == PersonKind.partnerWorker) ...[
                TextField(
                  controller: _company,
                  decoration: InputDecoration(
                    labelText: SkoLanguageController.tr("所属会社"),
                  ),
                ),
                const SizedBox(height: 14),
              ],
              TextField(
                controller: _role,
                decoration: InputDecoration(
                  labelText: SkoLanguageController.tr("役割・職種"),
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _phone,
                keyboardType: TextInputType.phone,
                decoration: InputDecoration(
                  labelText: SkoLanguageController.tr("電話番号"),
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                decoration: InputDecoration(
                  labelText: SkoLanguageController.tr("メールアドレス"),
                ),
              ),
              const SizedBox(height: 14),
              if (_kind != PersonKind.partnerCompany) ...[
                DropdownButtonFormField<String>(
                  initialValue: _bloodType.isEmpty ? null : _bloodType,
                  decoration: InputDecoration(
                    labelText: SkoLanguageController.tr("血液型"),
                  ),
                  items: [
                    DropdownMenuItem(
                      value: 'A',
                      child: CompanyLogoText113(SkoLanguageController.tr("A型")),
                    ),
                    DropdownMenuItem(
                      value: 'B',
                      child: CompanyLogoText113(SkoLanguageController.tr("B型")),
                    ),
                    DropdownMenuItem(
                      value: 'O',
                      child: CompanyLogoText113(SkoLanguageController.tr("O型")),
                    ),
                    DropdownMenuItem(
                      value: 'AB',
                      child: CompanyLogoText113(SkoLanguageController.tr("AB型")),
                    ),
                    DropdownMenuItem(
                      value: '不明',
                      child: CompanyLogoText113(SkoLanguageController.tr("不明")),
                    ),
                  ],
                  onChanged: (value) =>
                      setState(() => _bloodType = value ?? ''),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: _address,
                  decoration: InputDecoration(
                    labelText: SkoLanguageController.tr("住所"),
                  ),
                ),
                const SizedBox(height: 18),
                CompanyLogoText113(
                  SkoLanguageController.tr("緊急連絡先"),
                  style: TextStyle(fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _emergencyName,
                  decoration: InputDecoration(
                    labelText: SkoLanguageController.tr("氏名"),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _emergencyRelation,
                  decoration: InputDecoration(
                    labelText: SkoLanguageController.tr("続柄"),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _emergencyPhone,
                  keyboardType: TextInputType.phone,
                  decoration: InputDecoration(
                    labelText: SkoLanguageController.tr("電話番号"),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _emergencyAddress,
                  decoration: InputDecoration(
                    labelText: SkoLanguageController.tr("住所"),
                  ),
                ),
                const SizedBox(height: 14),
              ],
              TextField(
                controller: _notes,
                maxLines: 3,
                decoration: InputDecoration(
                  labelText: SkoLanguageController.tr("備考"),
                ),
              ),
              const SizedBox(height: 20),
              FilledButton.icon(
                onPressed: _submit,
                icon: const Icon(Icons.save_outlined),
                label: CompanyLogoText113(SkoLanguageController.tr("登録する")),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    Navigator.of(context).pop(
      PersonRecord(
        id: DateTime.now().microsecondsSinceEpoch.toString(),
        kind: _kind,
        name: _name.text.trim(),
        companyName: _company.text.trim(),
        phone: _phone.text.trim(),
        email: _email.text.trim(),
        role: _role.text.trim(),
        notes: _notes.text.trim(),
        bloodType: _bloodType,
        address: _address.text.trim(),
        emergencyName: _emergencyName.text.trim(),
        emergencyRelation: _emergencyRelation.text.trim(),
        emergencyPhone: _emergencyPhone.text.trim(),
        emergencyAddress: _emergencyAddress.text.trim(),
      ),
    );
  }
}
