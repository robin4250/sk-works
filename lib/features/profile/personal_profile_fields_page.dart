import 'dart:async';

import 'package:flutter/material.dart';

import '../../data/supabase_backend.dart';
import '../../domain/personal_profile_field.dart';
import '../../international/language_controller.dart';
import '../auth/secondary_reset_session_guard.dart';
import 'personal_profile_fields_repository.dart';

class PersonalProfileFieldsPage extends StatefulWidget {
  const PersonalProfileFieldsPage({super.key, this.repository});
  final PersonalProfileFieldsRepository? repository;
  @override
  State<PersonalProfileFieldsPage> createState() =>
      _PersonalProfileFieldsPageState();
}

class _PersonalProfileFieldsPageState extends State<PersonalProfileFieldsPage> {
  final _labels = List.generate(3, (_) => TextEditingController());
  final _values = List.generate(3, (_) => TextEditingController());
  final _visible = List.filled(3, false);
  PersonalProfileFieldsRepository? _repository;
  SecondaryResetSessionGuard? _guard;
  bool _retired = false, _loading = true, _saving = false, _loaded = false;
  String? _error;
  String tr(String ja, String en) => SkoLanguageController.isEnglish ? en : ja;
  @override
  void initState() {
    super.initState();
    try {
      final client = widget.repository?.client ?? SupabaseBackend.client;
      _repository =
          widget.repository ?? PersonalProfileFieldsRepository(client);
      _guard = SecondaryResetSessionGuard(
        currentSession: () => client.auth.currentSession,
        changes: client.auth.onAuthStateChange,
        onInvalidated: _retire,
      );
      _load();
    } catch (_) {
      _retired = true;
      _loading = false;
    }
  }

  bool get _current => !_retired && _guard?.isCurrent == true;
  void _retire() {
    if (!mounted || _retired) return;
    setState(() {
      _retired = true;
      _loading = false;
      _saving = false;
      _error = null;
      for (final c in [..._labels, ..._values]) {
        c.clear();
      }
      _visible.fillRange(0, 3, false);
    });
  }

  void _fill(List<PersonalProfileField> fields) {
    for (var i = 0; i < 3; i++) {
      _labels[i].text = i < fields.length ? fields[i].label : '';
      _values[i].text = i < fields.length ? fields[i].value : '';
      _visible[i] = i < fields.length && fields[i].isPublic;
    }
  }

  Future<void> _load() async {
    if (!_current) {
      _retire();
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final fields = await _repository!.load();
      await _guard!.checkAfterQueuedEvents();
      if (!mounted || !_current) {
        _retire();
        return;
      }
      setState(() {
        _fill(fields);
        _loading = false;
        _loaded = true;
      });
    } catch (_) {
      if (!mounted) return;
      if (!_current) {
        _retire();
        return;
      }
      setState(() {
        _loading = false;
        _error = tr(
          '自由項目を取得できません。再読み込みしてください。',
          'Could not load your fields. Please reload.',
        );
      });
    }
  }

  Future<void> _save() async {
    if (!_current) {
      _retire();
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final fields = PersonalProfileField.parse(
        List.generate(
          3,
          (i) => {
            'label': _labels[i].text,
            'value': _values[i].text,
            'is_public': _visible[i],
          },
        ),
      );
      final saved = await _repository!.save(fields);
      await _guard!.checkAfterQueuedEvents();
      if (!mounted || !_current) {
        _retire();
        return;
      }
      setState(() {
        _fill(saved);
        _saving = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(tr('自由項目を保存しました。', 'Profile fields saved.'))),
      );
    } catch (e) {
      if (!mounted) return;
      if (!_current) {
        _retire();
        return;
      }
      setState(() {
        _saving = false;
        _error = e is FormatException
            ? tr(
                e.message,
                'Enter a label and value (24 and 160 characters maximum).',
              )
            : tr(
                '保存できませんでした。設定を再確認してください。',
                'Could not save. Please check your settings.',
              );
      });
    }
  }

  @override
  void dispose() {
    unawaited(_guard?.close());
    for (final c in [..._labels, ..._values]) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    SkoLanguageController.watch(context);
    if (!_current) {
      // Do not render old account values after even a silent session change.
      return Scaffold(
        appBar: AppBar(title: Text(tr('自由項目', 'Profile fields'))),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              tr(
                'ログイン状態が変わりました。この画面を閉じて開き直してください。',
                'Your session changed. Close and reopen this page.',
              ),
            ),
          ),
        ),
      );
    }
    return Scaffold(
      appBar: AppBar(title: Text(tr('自由項目', 'Profile fields'))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            tr(
              'SNS・ホームページなど、好きな項目を3件まで登録できます。「友達に公開」をONにした項目だけ、承認済みのSKOの友達に表示します。初期状態は非公開です。',
              'Add up to three fields, such as social accounts or a website. Only fields with “Share with friends” enabled are shown to approved SKO friends. Fields are private by default.',
            ),
          ),
          const SizedBox(height: 16),
          if (_loading) const Center(child: CircularProgressIndicator()),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(
                _error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
          if (!_loading && _error != null)
            OutlinedButton(
              onPressed: _saving ? null : _load,
              child: Text(tr('再読み込み', 'Reload')),
            ),
          if (!_loading && _loaded) ...[
            for (var i = 0; i < 3; i++)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      TextField(
                        controller: _labels[i],
                        enabled: !_saving,
                        maxLength: 24,
                        decoration: InputDecoration(
                          labelText: tr('項目名 ${i + 1}', 'Label ${i + 1}'),
                          hintText: 'Instagram',
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        controller: _values[i],
                        enabled: !_saving,
                        maxLength: 160,
                        maxLines: 2,
                        decoration: InputDecoration(
                          labelText: tr('内容', 'Value'),
                        ),
                      ),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(tr('友達に公開', 'Share with friends')),
                        subtitle: Text(
                          _visible[i]
                              ? tr(
                                  '承認済みのSKOの友達に表示',
                                  'Visible to approved SKO friends',
                                )
                              : tr('自分だけに表示', 'Only you can see this'),
                        ),
                        value: _visible[i],
                        onChanged: _saving
                            ? null
                            : (value) => setState(() => _visible[i] = value),
                      ),
                    ],
                  ),
                ),
              ),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: _saving ? null : _save,
              child: Text(
                _saving
                    ? tr('保存中…', 'Saving…')
                    : tr('自由項目を保存', 'Save profile fields'),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
