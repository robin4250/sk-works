import '../../international/language_controller.dart';
import 'package:flutter/material.dart';

enum PersonalVaultAction { preview, save, print }

class PersonalVaultEntry {
  const PersonalVaultEntry({
    required this.id,
    required this.label,
    required this.sourceCompanyLabel,
    required this.periodLabel,
    this.contentType = 'application/pdf',
  });
  final String id, label, sourceCompanyLabel, periodLabel, contentType;
  bool get isPdf => contentType == 'application/pdf';
}

/// Read-only candidate page. The supplied gateway must authenticate every list
/// and action and return only completed own PDFs; it must not trust this page.
class PersonalVaultPage extends StatefulWidget {
  const PersonalVaultPage({
    super.key,
    required this.loadMine,
    required this.openOwnPdf,
  });
  final Future<List<PersonalVaultEntry>> Function() loadMine;
  final Future<void> Function(PersonalVaultEntry, PersonalVaultAction)
  openOwnPdf;
  @override
  State<PersonalVaultPage> createState() => _PersonalVaultPageState();
}

class _PersonalVaultPageState extends State<PersonalVaultPage> {
  late Future<List<PersonalVaultEntry>> _entries;
  String? _busyId;
  @override
  void initState() {
    super.initState();
    _entries = widget.loadMine();
  }

  Future<void> _open(
    PersonalVaultEntry entry,
    PersonalVaultAction action,
  ) async {
    if (_busyId != null) {
      return;
    }
    setState(() => _busyId = entry.id);
    try {
      await widget.openOwnPdf(entry, action);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              SkoLanguageController.tr("書類を開けませんでした。通信とログイン状態を確認して再試行してください。"),
            ),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _busyId = null);
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(SkoLanguageController.tr("書類保管倉庫"))),
    body: FutureBuilder<List<PersonalVaultEntry>>(
      future: _entries,
      builder: (context, state) {
        if (state.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        if (state.hasError) {
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(SkoLanguageController.tr("書類一覧を確認できませんでした。")),
                TextButton(
                  onPressed: () => setState(() {
                    _entries = widget.loadMine();
                  }),
                  child: Text(SkoLanguageController.tr("再読み込み")),
                ),
              ],
            ),
          );
        }
        final entries = state.data ?? const [];
        if (entries.isEmpty) {
          return Center(
            child: Text(SkoLanguageController.tr("保管済みの本人書類はありません。")),
          );
        }
        return ListView(
          children: [
            Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                SkoLanguageController.tr("本人の保管書類です。元の会社の正式記録は元の会社に残ります。"),
              ),
            ),
            for (final entry in entries)
              Card(
                child: ListTile(
                  title: Text(entry.label),
                  subtitle: Text(
                    '${entry.periodLabel}\n${entry.sourceCompanyLabel}',
                  ),
                  isThreeLine: true,
                  onTap: _busyId == null
                      ? () => _open(entry, PersonalVaultAction.preview)
                      : null,
                  trailing: _busyId == entry.id
                      ? const SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(),
                        )
                      : !entry.isPdf
                      ? const Icon(Icons.chevron_right)
                      : PopupMenuButton<PersonalVaultAction>(
                          enabled: _busyId == null,
                          tooltip: SkoLanguageController.tr("閲覧・保存・印刷"),
                          onSelected: (action) => _open(entry, action),
                          itemBuilder: (_) => [
                            PopupMenuItem(
                              value: PersonalVaultAction.preview,
                              child: Text(SkoLanguageController.tr("閲覧")),
                            ),
                            PopupMenuItem(
                              value: PersonalVaultAction.save,
                              child: Text(SkoLanguageController.tr("端末に保存")),
                            ),
                            PopupMenuItem(
                              value: PersonalVaultAction.print,
                              child: Text(SkoLanguageController.tr("印刷")),
                            ),
                          ],
                        ),
                ),
              ),
          ],
        );
      },
    ),
  );
}
