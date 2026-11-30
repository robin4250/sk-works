import 'package:flutter/material.dart';

import '../../international/language_controller.dart';

class DocumentCreationPartyChoice86<T> {
  const DocumentCreationPartyChoice86({
    required this.id,
    required this.name,
    required this.value,
  });
  final String id, name;
  final T value;
}

/// A full-page selector over already-authorized repository results. It grants
/// no access and performs no save. The caller MUST revalidate its existing
/// operation lease after selection and before opening any editor or output.
class DocumentCreationPartyPage86<T> extends StatefulWidget {
  const DocumentCreationPartyPage86({
    super.key,
    required this.documentTitle,
    required this.choices,
    this.scopeChanges,
    this.requireScope,
    this.onCreateNewCompany,
  });
  final String documentTitle;
  final List<DocumentCreationPartyChoice86<T>> choices;
  final Listenable? scopeChanges;
  final VoidCallback? requireScope;
  final Future<T?> Function()? onCreateNewCompany;
  @override
  State<DocumentCreationPartyPage86<T>> createState() => _PartyPageState86<T>();
}

class _PartyPageState86<T> extends State<DocumentCreationPartyPage86<T>> {
  final _search = TextEditingController();
  bool _retired = false, _creating = false;

  Future<void> _create() async {
    if (_creating || !_verify()) return;
    setState(() => _creating = true);
    try {
      final value = await widget.onCreateNewCompany!();
      if (!mounted) return;
      if (_verify() && value != null) Navigator.of(context).pop<T>(value);
    } catch (_) {
      _retired = true;
    } finally {
      if (mounted) setState(() => _creating = false);
    }
  }

  bool _verify() {
    if (_retired) return false;
    try {
      widget.requireScope?.call();
      return true;
    } catch (_) {
      _retired = true;
      return false;
    }
  }

  void _scopeChanged() {
    if (!mounted) return;
    _verify();
    setState(() {});
  }

  @override
  void initState() {
    super.initState();
    _verify();
    widget.scopeChanges?.addListener(_scopeChanged);
  }

  @override
  void didUpdateWidget(covariant DocumentCreationPartyPage86<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.scopeChanges, widget.scopeChanges) ||
        !identical(oldWidget.requireScope, widget.requireScope)) {
      oldWidget.scopeChanges?.removeListener(_scopeChanged);
      _retired = true;
      widget.scopeChanges?.addListener(_scopeChanged);
    }
  }

  String t(String ja, String en) => SkoLanguageController.isEnglish ? en : ja;
  @override
  void dispose() {
    widget.scopeChanges?.removeListener(_scopeChanged);
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    SkoLanguageController.watch(context);
    final query = _search.text.trim().toLowerCase();
    final visible =
        (_retired ? <DocumentCreationPartyChoice86<T>>[] : widget.choices)
            .where((p) => p.name.toLowerCase().contains(query))
            .toList();
    return Scaffold(
      appBar: AppBar(
        leading: BackButton(onPressed: () => Navigator.of(context).pop()),
        title: Text(t('相手の会社を選択', 'Choose the other company')),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.documentTitle,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    t(
                      '書類の種類 → 相手の会社 → 内容を入力 → 確認・印刷',
                      'Document → Company → Details → Preview & print',
                    ),
                  ),
                  const SizedBox(height: 16),
                  if (widget.onCreateNewCompany != null) ...[
                    OutlinedButton.icon(
                      key: const Key('document-new-company'),
                      onPressed: _retired || _creating ? null : _create,
                      icon: const Icon(Icons.add_business_outlined),
                      label: Text(t('新規会社を手入力', 'Enter a new company')),
                    ),
                    const SizedBox(height: 12),
                  ],
                  TextField(
                    controller: _search,
                    enabled: !_retired,
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(
                      labelText: t('会社名で検索', 'Search company name'),
                      prefixIcon: const Icon(Icons.search),
                      border: const OutlineInputBorder(),
                      suffixIcon: query.isEmpty
                          ? null
                          : IconButton(
                              tooltip: t('検索をクリア', 'Clear search'),
                              icon: const Icon(Icons.clear),
                              onPressed: () {
                                _search.clear();
                                setState(() {});
                              },
                            ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: visible.isEmpty
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Text(
                          _retired
                              ? t(
                                  '権限・ログイン状態が変わりました。戻って開き直してください。',
                                  'Access or sign-in changed. Go back and reopen this page.',
                                )
                              : widget.choices.isEmpty
                              ? t(
                                  '選択できる登録会社がありません。',
                                  'No registered company is available.',
                                )
                              : t('該当する会社がありません。', 'No matching company.'),
                        ),
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.all(16),
                      itemCount: visible.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 8),
                      itemBuilder: (context, index) {
                        final party = visible[index];
                        return Card(
                          child: ListTile(
                            key: ValueKey('document-party-${party.id}'),
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 12,
                            ),
                            leading: const Icon(Icons.business_outlined),
                            title: Text(party.name),
                            trailing: const Icon(Icons.chevron_right),
                            onTap: () {
                              if (!_verify()) {
                                setState(() {});
                                return;
                              }
                              Navigator.of(context).pop<T>(party.value);
                            },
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
}

class DocumentCreationFlowIntro86 extends StatelessWidget {
  const DocumentCreationFlowIntro86({super.key});
  @override
  Widget build(BuildContext context) {
    final english = SkoLanguageController.isEnglish;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          english ? 'Choose a document' : '作成する書類を選択',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 8),
        Text(
          english
              ? 'Document → Company → Details → Preview & print'
              : '書類の種類 → 相手の会社 → 内容を入力 → 確認・印刷',
        ),
      ],
    );
  }
}
