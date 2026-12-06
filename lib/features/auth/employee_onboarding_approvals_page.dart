import '../../international/language_controller.dart';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../people/worker_personnel_change_approvals_page.dart';
import 'employee_onboarding_repository.dart';

class EmployeeOnboardingApprovalsPage extends StatefulWidget {
  const EmployeeOnboardingApprovalsPage({super.key, this.initialInviteId});

  final String? initialInviteId;

  @override
  State<EmployeeOnboardingApprovalsPage> createState() =>
      _EmployeeOnboardingApprovalsPageState();
}

class _EmployeeOnboardingApprovalsPageState
    extends State<EmployeeOnboardingApprovalsPage> {
  final _repository = EmployeeOnboardingRepository.maybeCreate();

  bool _loading = true;
  String? _error;
  List<Map<String, dynamic>> _rows = const [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final repository = _repository;
    if (repository == null) {
      setState(() {
        _loading = false;
        _error = '本登録承認を利用できません。';
      });
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final canReview = await repository.canReview();
      if (!canReview) {
        throw StateError('本登録を承認する権限がありません。');
      }
      final rows = await repository.loadPendingApprovals();
      final inviteId = widget.initialInviteId;
      if (!mounted) return;
      setState(() {
        _rows = inviteId == null
            ? rows
            : rows.where((row) => row['invite_id'] == inviteId).toList();
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = error.toString().replaceFirst('Bad state: ', '');
      });
    }
  }

  String _requestedRoleLabel(Map<String, dynamic> row) {
    final role = row['requested_role']?.toString() ?? 'viewer';
    final approver = row['requested_approval_assignee'] == true;
    if (role == 'manager' && approver) {
      return SkoLanguageController.tr('サブ管理者・承認担当者');
    }
    if (role == 'manager') return SkoLanguageController.tr('サブ管理者');
    if (role == 'reader') return SkoLanguageController.tr('閲覧者');
    return SkoLanguageController.tr('一般ユーザー');
  }

  String _assignmentSummary(Map<String, dynamic> row) {
    final base = _requestedRoleLabel(row);
    final replacement =
        row['replace_approval_assignee_name']?.toString().trim() ?? '';
    if (row['requested_approval_assignee'] == true && replacement.isNotEmpty) {
      return SkoLanguageController.trParams('{role}（{name}さんと入れ替え）', {
        'role': base,
        'name': replacement,
      });
    }
    return base;
  }

  Future<void> _approve(Map<String, dynamic> row) async {
    final repository = _repository;
    final inviteId = row['invite_id']?.toString();
    if (repository == null || inviteId == null || inviteId.isEmpty) return;

    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(SkoLanguageController.tr("本登録しますか？")),
        content: Text(
          SkoLanguageController.trParams("{value0}さんを{value1}として本登録します。", {
            "value0": row['name'] ?? SkoLanguageController.tr("従業員"),
            "value1": _assignmentSummary(row),
          }),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(SkoLanguageController.tr("キャンセル")),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(SkoLanguageController.tr("本登録")),
          ),
        ],
      ),
    );
    if (ok != true) return;

    try {
      await repository.approve(inviteId);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(SkoLanguageController.tr("本登録が完了しました"))),
      );
      await _load();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            SkoLanguageController.trParams("本登録できませんでした: {value0}", {
              "value0": error,
            }),
          ),
        ),
      );
    }
  }

  Widget _detailLine(String label, Object? value) {
    final text = value?.toString().trim() ?? '';
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 105,
            child: Text(
              SkoLanguageController.tr(label),
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
          Expanded(
            child: Text(text.isEmpty ? SkoLanguageController.tr("未入力") : text),
          ),
        ],
      ),
    );
  }

  Widget _imagePreview(String label, String? path) {
    final repository = _repository;
    if (repository == null || path == null || path.isEmpty) {
      return ListTile(
        leading: const Icon(Icons.image_not_supported_outlined),
        title: Text(SkoLanguageController.tr(label)),
        subtitle: Text(SkoLanguageController.tr("画像なし")),
      );
    }

    return FutureBuilder<Uint8List>(
      future: repository.downloadAttachment(path),
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return ListTile(
            leading: const CircularProgressIndicator(),
            title: Text(SkoLanguageController.tr(label)),
          );
        }
        if (snapshot.hasError || snapshot.data == null) {
          return ListTile(
            leading: const Icon(Icons.broken_image_outlined),
            title: Text(SkoLanguageController.tr(label)),
            subtitle: Text(SkoLanguageController.tr("表示できませんでした")),
          );
        }
        return Card(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  SkoLanguageController.tr(label),
                  style: const TextStyle(fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.memory(
                    snapshot.data!,
                    height: 220,
                    fit: BoxFit.contain,
                    errorBuilder: (_, __, ___) =>
                        Text(SkoLanguageController.tr("画像を表示できませんでした")),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _openDetails(Map<String, dynamic> row) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => Scaffold(
          appBar: AppBar(title: Text(SkoLanguageController.tr("本登録内容の確認"))),
          body: SafeArea(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _detailLine('名前', row['name']),
                        _detailLine('電話番号', row['phone']),
                        _detailLine('住所', row['address']),
                        _detailLine('血液型', row['blood_type']),
                        _detailLine('家族構成', row['family_composition']),
                        const Divider(),
                        _detailLine('本登録後の役割', _requestedRoleLabel(row)),
                        _detailLine(
                          '承認担当者',
                          row['requested_approval_assignee'] == true
                              ? 'はい'
                              : 'いいえ',
                        ),
                        if (row['replace_approval_assignee_name'] != null)
                          _detailLine(
                            '入れ替え対象',
                            row['replace_approval_assignee_name'],
                          ),
                        const Divider(),
                        _detailLine('緊急連絡先 関係', row['emergency_relation']),
                        _detailLine('緊急連絡先 名前', row['emergency_name']),
                        _detailLine('緊急連絡先 電話', row['emergency_phone']),
                        _detailLine('緊急連絡先 住所', row['emergency_address']),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                _imagePreview('本人写真', row['portrait_path']?.toString()),
                _imagePreview(
                  'マイナンバーカード 表面',
                  row['my_number_front_path']?.toString(),
                ),
                _imagePreview(
                  'マイナンバーカード 裏面',
                  row['my_number_back_path']?.toString(),
                ),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: () async {
                    Navigator.pop(context);
                    await _approve(row);
                  },
                  icon: const Icon(Icons.verified_user_outlined),
                  label: Text(SkoLanguageController.tr("本登録")),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    SkoLanguageController.watch(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(
          SkoLanguageController.tr("従業員の本登録承認"),
          style: TextStyle(fontWeight: FontWeight.w900),
        ),
        actions: [
          IconButton(
            tooltip: SkoLanguageController.tr("社員個人情報の変更承認"),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => const WorkerPersonnelChangeApprovalsPage(),
              ),
            ),
            icon: const Icon(Icons.manage_accounts_outlined),
          ),
          IconButton(
            onPressed: _loading ? null : _load,
            icon: const Icon(Icons.refresh),
            tooltip: SkoLanguageController.tr("再読み込み"),
          ),
        ],
      ),
      body: SafeArea(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : _error != null
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        SkoLanguageController.trError(_error!),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 12),
                      FilledButton(
                        onPressed: _load,
                        child: Text(SkoLanguageController.tr("再試行")),
                      ),
                    ],
                  ),
                ),
              )
            : _rows.isEmpty
            ? Center(
                child: Text(
                  SkoLanguageController.tr("本登録待ちはありません"),
                  style: TextStyle(fontWeight: FontWeight.w800),
                ),
              )
            : ListView.separated(
                padding: const EdgeInsets.all(12),
                itemCount: _rows.length,
                separatorBuilder: (_, __) => const SizedBox(height: 8),
                itemBuilder: (context, index) {
                  final row = _rows[index];
                  return Card(
                    child: ListTile(
                      leading: const CircleAvatar(
                        child: Icon(Icons.person_add_alt_1),
                      ),
                      title: Text(
                        row['name']?.toString() ??
                            SkoLanguageController.tr("従業員"),
                        style: const TextStyle(fontWeight: FontWeight.w900),
                      ),
                      subtitle: Text(
                        [
                          row['phone']?.toString() ?? '',
                          _assignmentSummary(row),
                        ].where((value) => value.isNotEmpty).join(' / '),
                      ),
                      trailing: FilledButton(
                        onPressed: () => _openDetails(row),
                        child: Text(SkoLanguageController.tr("確認")),
                      ),
                    ),
                  );
                },
              ),
      ),
    );
  }
}
