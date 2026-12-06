import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:printing/printing.dart';
import '../security/security_pdf_preview.dart';
import 'message_box_pdf175.dart';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:share_plus/share_plus.dart';
import '../../data/supabase_backend.dart';
import '../../international/language_controller.dart';
import 'message_box_repository172.dart';

String messageBoxText172(String ja, String en) =>
    SkoLanguageController.isEnglish ? en : ja;
String messageBoxError172(Object error) => error.toString().contains('40001')
    ? messageBoxText172(
        '他の人が更新しました。再読み込みして確認してください。',
        'Someone updated this item. Reload and review it.',
      )
    : messageBoxText172(
        '操作できませんでした。ログイン・共有権限を確認して、再読み込みしてください。',
        'Could not complete the action. Check your sign-in and sharing permissions, then reload.',
      );

class MessageBoxPage172 extends StatefulWidget {
  const MessageBoxPage172({
    super.key,
    required this.companyId,
    this.repository,
    this.showAppBar = true,
  });
  final bool showAppBar;
  final String companyId;
  final MessageBoxRepository172? repository;
  @override
  State<MessageBoxPage172> createState() => _MessageBoxPage172State();
}

class _MessageBoxPage172State extends State<MessageBoxPage172>
    with TickerProviderStateMixin {
  late final repo =
      widget.repository ??
      MessageBoxRepository172(SupabaseBackend.client, widget.companyId);
  final search = TextEditingController();
  List<Map<String, dynamic>> boxes = [], candidates = [];
  List<MessageBoxEntry172> items = [];
  String? selected, error;
  int total = 0, generation = 0;
  bool busy = true, canEdit = false;
  StreamSubscription<dynamic>? auth;
  TabController? tabs;
  String tabKey = '';
  double edgeDrag = 0;
  String t(String ja, String en) => messageBoxText172(ja, en);
  @override
  void initState() {
    super.initState();
    auth = repo.client.auth.onAuthStateChange.listen((_) {
      if (!repo.current && mounted) {
        generation++;
        setState(() {
          boxes = [];
          items = [];
          selected = null;
          error = t(
            'ログイン状態が変わりました。開き直してください。',
            'Sign-in changed. Reopen this page.',
          );
          busy = false;
        });
      }
    });
    unawaited(load());
  }

  @override
  void dispose() {
    generation++;
    auth?.cancel();
    tabs?.dispose();
    search.dispose();
    super.dispose();
  }

  MessageBoxRepository172 get activeRepo =>
      box?['company_id'] == null || box!['company_id'] == widget.companyId
      ? repo
      : MessageBoxRepository172(repo.client, box!['company_id'] as String);
  Map<String, dynamic>? get box =>
      boxes.where((e) => e['sub_id'] == selected).firstOrNull;
  Future<void> load({bool more = false, bool workspace = true}) async {
    final ticket = ++generation;
    setState(() {
      busy = true;
      error = null;
      if (!more) items = [];
    });
    try {
      if (workspace) {
        final w = await repo.workspace();
        if (!mounted || ticket != generation) return;
        boxes = (w['boxes'] as List)
            .map((e) => Map<String, dynamic>.from(e as Map))
            .toList();
        candidates = (w['candidates'] as List)
            .map((e) => Map<String, dynamic>.from(e as Map))
            .toList();
        if (!boxes.any((e) => e['sub_id'] == selected)) {
          selected = boxes.firstOrNull?['sub_id'] as String?;
        }
      }
      syncTabs();
      final sub = selected;
      if (sub != null) {
        final r = await activeRepo.list(
          sub,
          search.text.trim(),
          more ? items.length : 0,
        );
        if (!mounted || ticket != generation || selected != sub) return;
        final incoming = (r['items'] as List)
            .map(
              (e) => MessageBoxEntry172(
                e as Map,
                company: activeRepo.company,
                sub: sub,
              ),
            )
            .toList();
        items = more ? [...items, ...incoming] : incoming;
        total = r['total'] as int;
        canEdit = r['can_edit'] == true;
      } else {
        items = [];
        total = 0;
        canEdit = false;
      }
      if (mounted && ticket == generation) setState(() => busy = false);
    } catch (e) {
      if (mounted && ticket == generation) {
        setState(() {
          busy = false;
          error = messageBoxError172(e);
          items = [];
        });
      }
    }
  }

  Future<void> configure() async {
    final current = box;
    if (current == null || current['can_manage'] != true) return;
    var subAccess = current['sub_access'] as String;
    final delegates = <String, String>{
      for (final d in current['delegates'] as List)
        d['user_id'] as String: d['access'] as String,
    };
    bool saving = false;
    String? failure;
    final changed = await showDialog<bool>(
      context: context,
      builder: (dialog) => StatefulBuilder(
        builder: (context, update) => AlertDialog(
          title: Text(t('伝言BOXの共有設定', 'Message box sharing')),
          content: SizedBox(
            width: 480,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(current['name'] as String),
                  const SizedBox(height: 12),
                  Text(
                    t(
                      '会社の管理者は閲覧・編集できます。サブ管理者は選んだ人だけが対象です。',
                      'Company administrators can read and edit. Only selected sub-administrators have access.',
                    ),
                  ),
                  const SizedBox(height: 12),
                  accessField(
                    t('このサブIDの相手', 'This sub-ID contact'),
                    subAccess,
                    saving ? null : (v) => update(() => subAccess = v!),
                  ),
                  for (final person in candidates) ...[
                    const SizedBox(height: 12),
                    accessField(
                      person['name'] as String,
                      delegates[person['user_id']] ?? 'none',
                      saving
                          ? null
                          : (v) => update(
                              () => delegates[person['user_id'] as String] = v!,
                            ),
                    ),
                  ],
                  if (failure != null)
                    Text(
                      failure!,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: saving ? null : () => Navigator.pop(dialog, false),
              child: Text(t('キャンセル', 'Cancel')),
            ),
            FilledButton(
              onPressed: saving
                  ? null
                  : () async {
                      update(() {
                        saving = true;
                        failure = null;
                      });
                      try {
                        await activeRepo.configure(
                          current,
                          subAccess,
                          delegates,
                        );
                        if (dialog.mounted) Navigator.pop(dialog, true);
                      } catch (e) {
                        if (dialog.mounted) {
                          update(() {
                            saving = false;
                            failure = messageBoxError172(e);
                          });
                        }
                      }
                    },
              child: Text(t('保存', 'Save')),
            ),
          ],
        ),
      ),
    );
    if (changed == true && mounted) await load();
  }

  Widget accessField(
    String label,
    String value,
    ValueChanged<String?>? onChanged,
  ) => DropdownButtonFormField<String>(
    initialValue: value,
    decoration: InputDecoration(labelText: label),
    items: [
      for (final mode in ['none', 'read', 'edit'])
        DropdownMenuItem(
          value: mode,
          child: Text(switch (mode) {
            'read' => t('閲覧のみ', 'Read only'),
            'edit' => t('編集可', 'Can edit'),
            _ => t('共有しない', 'No access'),
          }),
        ),
    ],
    onChanged: onChanged,
  );
  Future<void> edit([MessageBoxEntry172? entry]) async {
    final sub = selected;
    if (sub == null || !canEdit) return;
    await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) =>
            _MessageEditor172(repo: activeRepo, sub: sub, entry: entry),
      ),
    );
    if (mounted && repo.current) await load(workspace: false);
  }

  Future<void> open(MessageBoxEntry172 entry) async {
    final sub = selected;
    if (sub == null) return;
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => MessageBoxDetail172(
          repo: activeRepo,
          sub: sub,
          entry: entry,
          canEdit: canEdit,
        ),
      ),
    );
    if (mounted && repo.current) await load(workspace: false);
  }

  void syncTabs() {
    final key = boxes.map((b) => b['sub_id']).join('|');
    if (tabs != null && tabKey == key) return;
    tabs?.removeListener(tabChanged);
    tabs?.dispose();
    tabKey = key;
    if (boxes.isEmpty) {
      tabs = null;
      return;
    }
    tabs = TabController(
      length: boxes.length,
      vsync: this,
      initialIndex: boxes
          .indexWhere((b) => b['sub_id'] == selected)
          .clamp(0, boxes.length - 1),
    );
    tabs!.addListener(tabChanged);
  }

  void tabChanged() {
    final controller = tabs;
    if (!mounted || controller == null || controller.indexIsChanging) return;
    final next = boxes[controller.index]['sub_id'] as String;
    if (next == selected) return;
    setState(() {
      selected = next;
      search.clear();
      canEdit = false;
    });
    unawaited(load(workspace: false));
  }

  Widget tabbedList() {
    if (boxes.isEmpty || tabs == null) return messageList();
    return Column(
      children: [
        TabBar(
          controller: tabs,
          isScrollable: true,
          tabs: [
            for (final b in boxes)
              Tab(
                text: boxes.map((e) => e['company_id']).toSet().length > 1
                    ? '${b['company_name']} / ${b['name']}'
                    : b['name'] as String,
              ),
          ],
        ),
        Expanded(
          child: NotificationListener<OverscrollNotification>(
            onNotification: (notice) {
              if (notice.metrics.axis != Axis.horizontal ||
                  notice.dragDetails == null) {
                return false;
              }
              edgeDrag += notice.overscroll;
              final outer = DefaultTabController.maybeOf(context);
              if (edgeDrag.abs() > 90 && outer != null && outer != tabs) {
                final next = outer.index + (edgeDrag > 0 ? 1 : -1);
                edgeDrag = 0;
                if (next >= 0 && next < outer.length) outer.animateTo(next);
              }
              return false;
            },
            child: TabBarView(
              controller: tabs,
              children: [
                for (final b in boxes)
                  b['sub_id'] == selected
                      ? messageList()
                      : const SizedBox.expand(),
              ],
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    SkoLanguageController.watch(context);
    return Scaffold(
      appBar: widget.showAppBar
          ? AppBar(
              title: Text(t('伝言BOX', 'Message box')),
              actions: [
                IconButton(
                  tooltip: t('再読み込み', 'Refresh'),
                  onPressed: busy ? null : () => load(),
                  icon: const Icon(Icons.refresh),
                ),
              ],
            )
          : null,
      floatingActionButton: canEdit && !busy
          ? FloatingActionButton.extended(
              onPressed: () => edit(),
              icon: const Icon(Icons.add),
              label: Text(t('新しい伝言', 'New message')),
            )
          : null,
      body: tabbedList(),
    );
  }

  Widget messageList() => ListView(
    padding: const EdgeInsets.fromLTRB(16, 16, 16, 110),
    children: [
      Text(
        t(
          'サブIDごとに、会社の管理者・選ばれたサブ管理者・連携相手で共有します。',
          'Each sub ID has a separate box shared with company administrators, selected sub-administrators and the connected contact.',
        ),
      ),
      const SizedBox(height: 16),
      if (!widget.showAppBar)
        Align(
          alignment: Alignment.centerRight,
          child: TextButton.icon(
            onPressed: busy ? null : () => load(),
            icon: const Icon(Icons.refresh),
            label: Text(t('再読み込み', 'Refresh')),
          ),
        ),
      if (box?['can_manage'] == true)
        Align(
          alignment: Alignment.centerRight,
          child: TextButton.icon(
            onPressed: busy ? null : configure,
            icon: const Icon(Icons.manage_accounts_outlined),
            label: Text(t('共有設定', 'Sharing settings')),
          ),
        ),
      const SizedBox(height: 12),
      TextField(
        controller: search,
        maxLength: 200,
        decoration: InputDecoration(
          labelText: t(
            'タイトル・本文・ファイル名を検索',
            'Search titles, text and file names',
          ),
          prefixIcon: const Icon(Icons.search),
          suffixIcon: IconButton(
            tooltip: t('検索', 'Search'),
            onPressed: busy ? null : () => load(workspace: false),
            icon: const Icon(Icons.arrow_forward),
          ),
        ),
        onSubmitted: (_) => load(workspace: false),
      ),
      Text(
        t(
          '表示順位の小さい順。同じ順位は新しい伝言が上に表示されます。',
          'Lower display order comes first. Newer messages appear first when orders match.',
        ),
      ),
      if (busy) const LinearProgressIndicator(),
      if (error != null)
        Padding(padding: const EdgeInsets.all(12), child: Text(error!)),
      if (!busy && error == null && items.isEmpty)
        Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            boxes.isEmpty
                ? t(
                    '表示できる伝言BOXはありません。共有設定を確認してください。',
                    'No message boxes are available. Check sharing settings.',
                  )
                : t('伝言はまだありません。', 'No messages yet.'),
          ),
        ),
      for (final entry in items)
        Card(
          child: ListTile(
            leading: const Icon(Icons.inventory_2_outlined),
            title: Text(entry.title),
            subtitle: Text(
              '${t('表示順位', 'Display order')}: ${entry.order}  ·  ${entry.files.length} ${t('添付', 'attachments')}\n${entry.body}',
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
            ),
            onTap: busy ? null : () => open(entry),
            trailing: canEdit
                ? IconButton(
                    tooltip: t('編集', 'Edit'),
                    onPressed: busy ? null : () => edit(entry),
                    icon: const Icon(Icons.edit_outlined),
                  )
                : null,
          ),
        ),
      if (items.length < total && !busy)
        TextButton(
          onPressed: () => load(more: true, workspace: false),
          child: Text(t('さらに表示', 'Load more')),
        ),
    ],
  );
}

class _MessageEditor172 extends StatefulWidget {
  const _MessageEditor172({required this.repo, required this.sub, this.entry});
  final MessageBoxRepository172 repo;
  final String sub;
  final MessageBoxEntry172? entry;
  @override
  State<_MessageEditor172> createState() => _MessageEditor172State();
}

class _MessageEditor172State extends State<_MessageEditor172> {
  late final title = TextEditingController(text: widget.entry?.title ?? '');
  late final body = TextEditingController(text: widget.entry?.body ?? '');
  late final order = TextEditingController(
    text: '${widget.entry?.order ?? 1000}',
  );
  late MessageBoxEntry172? saved = widget.entry;
  final files = <PlatformFile>[];
  bool busy = false;
  String? error;
  String t(String ja, String en) => messageBoxText172(ja, en);
  @override
  void dispose() {
    title.dispose();
    body.dispose();
    order.dispose();
    super.dispose();
  }

  Future<void> pick() async {
    if (busy) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final repo = widget.repo;
      repo.requireCurrent();
      final incoming = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: messageBoxFileTypes172.keys.toList(),
      );
      if (!mounted || !repo.current || incoming.isEmpty) return;
      final lengths = await Future.wait(incoming.map((f) => f.length()));
      if (!mounted || !repo.current) return;
      if (files.length + (saved?.files.length ?? 0) + incoming.length > 10 ||
          lengths.any((n) => n == null || n < 1 || n > 20 * 1024 * 1024) ||
          incoming.any(
            (f) =>
                !messageBoxFileTypes172.containsKey(f.extension?.toLowerCase()),
          )) {
        setState(
          () => error = t(
            '添付は合計10個まで、1個20MBまでです。画像・PDF・Office・テキスト・ZIPを選んでください。',
            'Attach up to 10 files, 20 MB each. Choose images, PDFs, Office documents, text or ZIP files.',
          ),
        );
        return;
      }
      setState(() => files.addAll(incoming));
    } catch (e) {
      if (mounted) setState(() => error = messageBoxError172(e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> save() async {
    final position = int.tryParse(order.text);
    if (title.text.trim().isEmpty ||
        position == null ||
        position < 0 ||
        position > 1000000000) {
      setState(
        () => error = t(
          'タイトルと、0以上の表示順位を入力してください。',
          'Enter a title and a display order of zero or higher.',
        ),
      );
      return;
    }
    setState(() {
      busy = true;
      error = null;
    });
    try {
      if (saved == null ||
          saved!.title != title.text.trim() ||
          saved!.body != body.text ||
          saved!.order != position) {
        saved = await widget.repo.save(
          widget.sub,
          old: saved,
          title: title.text.trim(),
          body: body.text,
          order: position,
        );
      }
      while (files.isNotEmpty) {
        final f = files.first;
        await widget.repo.upload(
          widget.sub,
          saved!.id,
          f.name,
          await f.readAsBytes(),
        );
        files.removeAt(0);
      }
      await widget.repo.publish(widget.sub, saved!);
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        setState(() {
          busy = false;
          error =
              '${saved != null ? t('本文は保存済みです。添付の未送信分を確認してください。', 'The message is saved. Check any attachments not yet uploaded.') : ''}${messageBoxError172(e)}';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !busy,
    child: Scaffold(
      appBar: AppBar(title: Text(t('伝言の登録・編集', 'Create or edit message'))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            controller: title,
            enabled: !busy,
            maxLength: 200,
            decoration: InputDecoration(labelText: t('タイトル', 'Title')),
          ),
          TextField(
            controller: body,
            enabled: !busy,
            minLines: 5,
            maxLines: 15,
            maxLength: 20000,
            decoration: InputDecoration(labelText: t('本文', 'Text')),
          ),
          TextField(
            controller: order,
            enabled: !busy,
            keyboardType: TextInputType.number,
            maxLength: 10,
            decoration: InputDecoration(
              labelText: t('表示順位（小さい順）', 'Display order (lowest first)'),
            ),
          ),
          Text(
            t(
              '画像・ファイル：合計10個、1個20MBまで',
              'Images and files: up to 10 attachments, 20 MB each',
            ),
          ),
          for (final f in saved?.files ?? <MessageBoxFile172>[])
            ListTile(
              leading: const Icon(Icons.attach_file),
              title: Text(f.name),
            ),
          for (final f in files)
            ListTile(
              leading: const Icon(Icons.upload_file_outlined),
              title: Text(f.name),
              trailing: IconButton(
                tooltip: t('追加を取り消す', 'Remove selection'),
                onPressed: busy ? null : () => setState(() => files.remove(f)),
                icon: const Icon(Icons.close),
              ),
            ),
          OutlinedButton.icon(
            onPressed: busy ? null : pick,
            icon: const Icon(Icons.attach_file),
            label: Text(t('画像・ファイルを追加', 'Add images or files')),
          ),
          if (error != null)
            Text(
              error!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: busy ? null : save,
            child: Text(busy ? t('保存中…', 'Saving…') : t('保存する', 'Save')),
          ),
        ],
      ),
    ),
  );
}

class MessageBoxDetail172 extends StatefulWidget {
  const MessageBoxDetail172({
    super.key,
    required this.repo,
    required this.sub,
    required this.entry,
    required this.canEdit,
  });
  final MessageBoxRepository172 repo;
  final String sub;
  final MessageBoxEntry172 entry;
  final bool canEdit;
  @override
  State<MessageBoxDetail172> createState() => MessageBoxDetail172State();
}

class MessageBoxDetail172State extends State<MessageBoxDetail172> {
  bool busy = false;
  String? error;
  String t(String ja, String en) => messageBoxText172(ja, en);
  Future<void> authorize() async {
    await widget.repo.authorizeEntry175(widget.sub, widget.entry);
    widget.repo.requireCurrent();
  }

  Future<void> output(Future<void> Function() action) async {
    if (busy) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await authorize();
      if (!mounted) return;
      await action();
    } catch (e) {
      if (mounted) setState(() => error = messageBoxError172(e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> shareBytes(Uint8List bytes, String name, String mime) async {
    await authorize();
    if (!mounted) return;
    final box = context.findRenderObject() as RenderBox?;
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile.fromData(bytes, name: name, mimeType: mime)],
        fileNameOverrides: [name],
        sharePositionOrigin: box == null
            ? null
            : box.localToGlobal(Offset.zero) & box.size,
      ),
    );
  }

  Future<void> pdfOutput({required bool print}) => output(() async {
    final bytes = await messageBoxPdf175(
      widget.entry,
      english: SkoLanguageController.isEnglish,
    );
    await authorize();
    if (!mounted) return;
    final name = messageBoxPdfName175(widget.entry);
    if (print) {
      await Printing.layoutPdf(
        name: name,
        onLayout: (_) async {
          await authorize();
          return bytes;
        },
      );
    } else {
      await shareBytes(bytes, name, 'application/pdf');
    }
  });

  Future<void> preview([MessageBoxFile172? file]) => output(() async {
    final english = SkoLanguageController.isEnglish;
    Uint8List? attachment;
    if (file != null) attachment = await widget.repo.download(widget.sub, file);
    if (!mounted) return;
    final bytes = attachment;
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => SecurityPdfPreview(
          title: file?.name ?? t('伝言のプレビュー', 'Message preview'),
          english: english,
          authorize: authorize,
          buildPdf: () async {
            if (file?.mime == 'application/pdf') return bytes!;
            Uint8List? png;
            if (file != null) {
              final codec = await ui.instantiateImageCodec(bytes!);
              try {
                final frame = await codec.getNextFrame();
                try {
                  final data = await frame.image.toByteData(
                    format: ui.ImageByteFormat.png,
                  );
                  if (data == null) throw StateError('Image unavailable');
                  png = data.buffer.asUint8List(
                    data.offsetInBytes,
                    data.lengthInBytes,
                  );
                } finally {
                  frame.image.dispose();
                }
              } finally {
                codec.dispose();
              }
            }
            return messageBoxPdf175(
              widget.entry,
              english: english,
              image: png,
              imageName: file?.name,
            );
          },
          printPdf: (data) async {
            await Printing.layoutPdf(
              name: messageBoxPdfName175(widget.entry),
              onLayout: (_) async {
                await authorize();
                return data;
              },
            );
          },
          sharePdf: (data) => shareBytes(
            data,
            file?.mime == 'application/pdf'
                ? file!.name
                : messageBoxPdfName175(widget.entry),
            'application/pdf',
          ),
        ),
      ),
    );
  });

  Future<void> edit() => output(() async {
    if (!widget.canEdit ||
        !await widget.repo.authorizeEntry175(widget.sub, widget.entry)) {
      throw StateError('Editing unavailable');
    }
    if (!mounted) return;
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => _MessageEditor172(
          repo: widget.repo,
          sub: widget.sub,
          entry: widget.entry,
        ),
      ),
    );
    if (saved == true && mounted) Navigator.pop(context);
  });

  Future<void> download(MessageBoxFile172 file) async {
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final bytes = await widget.repo.download(widget.sub, file);
      if (!mounted || !widget.repo.current) return;
      final box = context.findRenderObject() as RenderBox?;
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile.fromData(bytes, name: file.name, mimeType: file.mime)],
          fileNameOverrides: [file.name],
          sharePositionOrigin: box == null
              ? null
              : box.localToGlobal(Offset.zero) & box.size,
        ),
      );
    } catch (e) {
      if (mounted) setState(() => error = messageBoxError172(e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> trash() async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(t('伝言を一覧から削除しますか？', 'Remove this message from the list?')),
        content: Text(
          t(
            '添付も開けなくなります。操作履歴は残ります。',
            'Its attachments will no longer be accessible. Audit history is retained.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: Text(t('キャンセル', 'Cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(c, true),
            child: Text(t('削除', 'Remove')),
          ),
        ],
      ),
    );
    if (yes != true || !mounted) return;
    setState(() => busy = true);
    try {
      await widget.repo.trash(widget.sub, widget.entry);
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        setState(() {
          busy = false;
          error = messageBoxError172(e);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(t('伝言BOX', 'Message box'))),
    body: ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            OutlinedButton.icon(
              onPressed: busy ? null : () => preview(),
              icon: const Icon(Icons.preview_outlined),
              label: Text(t('プレビュー', 'Preview')),
            ),
            OutlinedButton.icon(
              onPressed: busy ? null : () => pdfOutput(print: true),
              icon: const Icon(Icons.print_outlined),
              label: Text(t('印刷', 'Print')),
            ),
            OutlinedButton.icon(
              onPressed: busy ? null : () => pdfOutput(print: false),
              icon: const Icon(Icons.save_alt),
              label: Text(t('PDF保存', 'Save PDF')),
            ),
            if (widget.canEdit) ...[
              OutlinedButton.icon(
                onPressed: busy ? null : edit,
                icon: const Icon(Icons.edit_outlined),
                label: Text(t('編集', 'Edit')),
              ),
              OutlinedButton.icon(
                onPressed: busy ? null : trash,
                icon: const Icon(Icons.delete_outline),
                label: Text(t('削除', 'Remove')),
              ),
            ],
          ],
        ),
        const SizedBox(height: 16),
        SelectableText(
          widget.entry.title,
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 16),
        SelectableText(widget.entry.body),
        const Divider(),
        if (widget.entry.files.isNotEmpty)
          Text(
            t(
              '画像・PDFはプレビューできます。その他の添付は保存して対応アプリで開いてください。',
              'Preview images and PDFs here. Save other attachments to open them in a compatible app.',
            ),
          ),
        for (final file in widget.entry.files)
          Card(
            child: ListTile(
              leading: Icon(
                file.mime.startsWith('image/')
                    ? Icons.image_outlined
                    : Icons.attach_file,
              ),
              title: Text(file.name),
              subtitle: Text('${(file.size / 1024).ceil()} KB'),
              trailing: Wrap(
                children: [
                  if (file.mime.startsWith('image/') ||
                      file.mime == 'application/pdf')
                    IconButton(
                      tooltip: t('プレビュー', 'Preview'),
                      onPressed: busy ? null : () => preview(file),
                      icon: const Icon(Icons.preview_outlined),
                    ),
                  IconButton(
                    tooltip: t('添付ファイルを保存', 'Save attachment'),
                    onPressed: busy ? null : () => download(file),
                    icon: const Icon(Icons.download_outlined),
                  ),
                ],
              ),
              onTap: busy
                  ? null
                  : () =>
                        file.mime.startsWith('image/') ||
                            file.mime == 'application/pdf'
                        ? preview(file)
                        : download(file),
            ),
          ),
        if (busy) const LinearProgressIndicator(),
        if (error != null) Text(error!),
      ],
    ),
  );
}
