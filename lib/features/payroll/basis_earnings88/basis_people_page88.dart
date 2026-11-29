import 'package:flutter/material.dart';

import '../../../international/language_controller.dart';
import 'company_basis_gateway88.dart';
import 'worker_basis_page88.dart';
import '../payroll_unit_item_editor.dart';
import 'basis_adoption_page88.dart';

class BasisPeoplePage88 extends StatefulWidget {
  const BasisPeoplePage88({
    super.key,
    required this.gateway,
    required this.month,
    this.migration = false,
  });
  final BasisPeopleGateway88 gateway;
  final String month;
  final bool migration;
  @override
  State<BasisPeoplePage88> createState() => _BasisPeoplePage88State();
}

class _BasisPeoplePage88State extends State<BasisPeoplePage88> {
  BasisPeopleWorkspace88? _value;
  bool _loading = true, _opening = false;
  String? _message;
  int _generation = 0;
  String tr(String ja, String en) => SkoLanguageController.isEnglish ? en : ja;
  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _generation++;
    super.dispose();
  }

  Future<void> _load() async {
    final g = ++_generation;
    setState(() {
      _loading = true;
      _value = null;
      _message = null;
    });
    try {
      final v = await widget.gateway.loadPeople(widget.month);
      if (!mounted || g != _generation || !widget.gateway.currentForPeople(v)) {
        return;
      }
      setState(() {
        _value = v;
        _loading = false;
      });
    } catch (_) {
      if (mounted && g == _generation) {
        setState(() {
          _loading = false;
          _message = tr(
            'この会社の個別給与設定で許可された社員一覧を確認できません。本人確認と会社を確認して再読み込みしてください。',
            'Unable to verify the permitted individual-payroll list for this company. Check authorization and company, then reload.',
          );
        });
      }
    }
  }

  Future<void> _open(BasisPermittedEmployee88 employee) async {
    if (_opening) return;
    final v = _value;
    if (v == null || !widget.gateway.currentForPeople(v)) {
      setState(() {
        _value = null;
        _message = tr(
          '状態が変わりました。再読み込みしてください。',
          'Your authorization changed. Reload this page.',
        );
      });
      return;
    }
    setState(() => _opening = true);
    try {
      if (widget.migration) {
        final gateway = widget.gateway;
        final worker = await gateway.loadWorker(employee.id, v.month);
        if (!mounted ||
            !gateway.currentForPeople(v) ||
            !gateway.currentForWorker(worker)) {
          return;
        }
        if (!worker.canEdit || gateway is! BasisAdoptionGateway88) {
          throw StateError('Unavailable');
        }
        await Navigator.of(context).push<bool>(
          MaterialPageRoute(
            builder: (_) => BasisAdoptionPage88(
              gateway: gateway as BasisAdoptionGateway88,
              items: worker.items
                  .where((i) => i.section == PayrollItemSection.earning)
                  .toList(),
              initialMonth: worker.month,
            ),
          ),
        );
      } else {
        await Navigator.of(context).push<void>(
          MaterialPageRoute(
            builder: (_) => WorkerBasisPage88(
              gateway: widget.gateway,
              workerId: employee.id,
              month: v.month,
            ),
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => _message = tr(
            'この社員の対象項目を確認できません。権限と勤務月を確認して再読み込みしてください。',
            'Unable to verify this employee’s items. Check permission and work month, then reload.',
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _opening = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    SkoLanguageController.watch(context);
    final v = _value;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.migration
              ? tr('日手当の移行・分類変更', 'Move and reclassify daily allowances')
              : tr('個人ごとの金額', 'Amounts per person'),
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              widget.month.substring(0, 7),
              style: Theme.of(context).textTheme.titleLarge,
            ),
            Text(
              tr(
                widget.migration
                    ? '社員を選ぶと、登録済み項目と比較する勤務月を確認できます。金額の編集とは別の操作です。'
                    : '個別給与設定で閲覧を許可された社員から選択します。会社の項目名は共通、金額は個人ごとです。',
                widget.migration
                    ? 'Choose an employee to review saved items and comparison months. This is separate from editing amounts.'
                    : 'Choose from employees permitted by the existing individual-payroll settings. Item definitions are shared; amounts are personal.',
              ),
            ),
            if (_loading || _opening) const LinearProgressIndicator(),
            if (_message != null) Text(_message!),
            TextButton(
              onPressed: _loading || _opening ? null : _load,
              child: Text(tr('再読み込み', 'Reload')),
            ),
            if (v != null) ...[
              if (v.people.isEmpty)
                Text(
                  tr(
                    '登録された社員がいません。会社の項目名・換算条件は戻って設定できます。',
                    'No permitted employees are registered. Go back to configure company item names and conversion rules.',
                  ),
                ),
              for (final employee in v.people)
                ListTile(
                  title: Text(employee.name),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: _opening ? null : () => _open(employee),
                ),
            ],
          ],
        ),
      ),
    );
  }
}
