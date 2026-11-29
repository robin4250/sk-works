import '../../widgets/task_page.dart';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../international/language_controller.dart';
import 'site_attendance_direction_page.dart';
import 'site_cloud_repository.dart';
import 'site_information_approvals_page.dart';
import 'site_page.dart';

class SiteDetailPage extends StatefulWidget {
  const SiteDetailPage({
    super.key,
    required this.site,
    required this.canManage,
    this.onComplete,
  });

  final SiteRecord site;
  final bool canManage;
  final Future<void> Function()? onComplete;

  @override
  State<SiteDetailPage> createState() => _SiteDetailPageState();
}

class _SiteDetailPageState extends State<SiteDetailPage> {
  final _repository = SiteCloudRepository.maybeCreate();
  final _picker = ImagePicker();
  List<SitePhotoRecord> _photos = const [];
  Map<String, Future<Uint8List>> _photoThumbnails = {};
  bool _loadingPhotos = true;

  String _tr(String ja, String en) => SkoLanguageController.isEnglish ? en : ja;

  @override
  void initState() {
    super.initState();
    _loadPhotos();
  }

  Future<void> _loadPhotos() async {
    final repository = _repository;
    if (repository == null || widget.site.id.isEmpty) {
      setState(() => _loadingPhotos = false);
      return;
    }
    try {
      final photos = await repository.loadPhotos(widget.site.id);
      if (!mounted) return;
      setState(() {
        _photos = photos;
        _photoThumbnails = {};
        _loadingPhotos = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loadingPhotos = false);
    }
  }

  Future<void> _openMap(String query) async {
    final value = query.trim();
    if (value.isEmpty) return;
    final uri = Uri.https('www.google.com', '/maps/search/', {
      'api': '1',
      'query': value,
    });
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication) &&
        mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(_tr('地図を開けませんでした', 'Could not open the map'))),
      );
    }
  }

  Future<void> _call(String phone) async {
    final value = phone.replaceAll(RegExp(r'[^0-9+]'), '');
    if (value.isEmpty) return;
    final uri = Uri(scheme: 'tel', path: value);
    if (!await launchUrl(uri) && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_tr('電話を開始できませんでした', 'Could not start the call')),
        ),
      );
    }
  }

  Future<void> _share() async {
    final repository = _repository;
    if (repository == null || widget.site.id.isEmpty) return;

    List<Map<String, dynamic>> targets;
    try {
      targets = await repository.loadSiteShareTargets();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '${_tr('送信先会社を読み込めませんでした', 'Could not load recipient companies')}: $error',
          ),
        ),
      );
      return;
    }
    if (!mounted) return;

    if (targets.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _tr('接続済みの下請け会社・取引会社がありません', "No linked subcontractors or clients"),
          ),
        ),
      );
      return;
    }

    final selected = <String>{};
    final confirmed = await showTaskPage<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => TaskPage(
          title: Text(
            _tr('下請け会社・取引会社に共有', "Share with subcontractors / clients"),
          ),
          content: SizedBox(
            width: 420,
            child: ListView(
              shrinkWrap: true,
              children: [
                Text(
                  _tr(
                    'SKOアプリ内で接続済みの会社を選択してください。',
                    'Select connected companies in SKO.',
                  ),
                ),
                const SizedBox(height: 5),
                for (final target in targets)
                  CheckboxListTile(
                    value: selected.contains(
                      target['company_id']?.toString() ?? '',
                    ),
                    title: Text(
                      target['company_name']?.toString() ??
                          _tr('会社', 'Company'),
                    ),
                    subtitle: Text(target['relation_label']?.toString() ?? ''),
                    onChanged: (value) {
                      final id = target['company_id']?.toString() ?? '';
                      if (id.isEmpty) return;
                      setDialogState(() {
                        if (value == true) {
                          selected.add(id);
                        } else {
                          selected.remove(id);
                        }
                      });
                    },
                  ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: Text(_tr('戻る', 'Back')),
            ),
            FilledButton(
              onPressed: selected.isEmpty
                  ? null
                  : () => Navigator.pop(dialogContext, true),
              child: Text(
                SkoLanguageController.isEnglish
                    ? 'Send to ${selected.length} selected companies'
                    : SkoLanguageController.trParams("選択した{value0}社へ送信", {
                        "value0": selected.length,
                      }),
              ),
            ),
          ],
        ),
      ),
    );
    if (confirmed != true || selected.isEmpty) return;

    try {
      final count = await repository.sendSiteShare(
        siteId: widget.site.id,
        targetCompanyIds: selected,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            SkoLanguageController.isEnglish
                ? 'Site data sent to $count companies'
                : SkoLanguageController.trParams("{value0}社へ現場データを送信しました", {
                    "value0": count,
                  }),
          ),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '${_tr('現場データを送信できませんでした', 'Could not send site data')}: $error',
          ),
        ),
      );
    }
  }

  Future<void> _requestComplete() async {
    final repository = _repository;
    if (repository == null || !widget.canManage) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(_tr('現場終了を申請しますか？', 'Request site completion?')),
        content: Text(
          _tr(
            '現場は承認後に終了扱いになります。',
            'The site will be marked complete after approval.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(_tr('戻る', 'Back')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(_tr('承認申請を送る', 'Send Approval Request')),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    try {
      final pending = await repository.submitInformationChange(
        siteId: widget.site.id,
        values: const {'status': 'completed'},
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            pending
                ? _tr('現場終了の申請を受け付けました', 'Site completion request recorded')
                : _tr('承認待ちの変更はありません', 'No changes are awaiting approval'),
          ),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '${_tr('現場終了を申請できませんでした', 'Could not request site completion')}: $error',
          ),
        ),
      );
    }
  }

  Future<void> _showCreator() async {
    final repository = _repository;
    final creatorName = widget.site.creatorName.trim();
    if (repository == null || creatorName.isEmpty) return;
    final worker = await repository.loadCreatorEmployee(creatorName);
    if (!mounted) return;
    await showTaskPage<void>(
      context: context,
      builder: (dialogContext) => TaskPage(
        title: Text(_tr('登録者の社員情報', "Creator's employee information")),
        content: worker == null
            ? Text(
                SkoLanguageController.isEnglish
                    ? 'Registrant: $creatorName'
                    : SkoLanguageController.trParams("登録者：{value0}", {
                        "value0": creatorName,
                      }),
              )
            : Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    SkoLanguageController.isEnglish
                        ? 'Name: ${worker['name']?.toString() ?? creatorName}'
                        : SkoLanguageController.trParams("氏名：{value0}", {
                            "value0": worker['name']?.toString() ?? creatorName,
                          }),
                  ),
                  if ((worker['role']?.toString().isNotEmpty ?? false))
                    Text(
                      SkoLanguageController.isEnglish
                          ? 'Role / Job: ${worker['role']}'
                          : SkoLanguageController.trParams("役割・職種：{value0}", {
                              "value0": worker['role'],
                            }),
                    ),
                  if ((worker['phone']?.toString().isNotEmpty ?? false))
                    Text(
                      SkoLanguageController.isEnglish
                          ? 'Phone: ${worker['phone']}'
                          : SkoLanguageController.trParams("電話：{value0}", {
                              "value0": worker['phone'],
                            }),
                    ),
                  if ((worker['email']?.toString().isNotEmpty ?? false))
                    Text(
                      SkoLanguageController.isEnglish
                          ? 'Email: ${worker['email']}'
                          : SkoLanguageController.trParams("メール：{value0}", {
                              "value0": worker['email'],
                            }),
                    ),
                ],
              ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(_tr('戻る', 'Back')),
          ),
        ],
      ),
    );
  }

  void _openInformationRequests() {
    Navigator.of(context).push<void>(
      MaterialPageRoute(builder: (_) => const SiteInformationApprovalsPage()),
    );
  }

  Future<void> _edit() async {
    final submitted = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => SiteEditRequestPage(site: widget.site)),
    );
    if (!mounted || submitted == null) return;
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(
          submitted
              ? _tr('現場情報の申請を受け付けました', 'Site change request recorded')
              : _tr('現場情報の保存結果', 'Site information saved'),
        ),
        content: Text(
          submitted
              ? _tr(
                  '現場データの承認待ちから申請状況を確認できます。',
                  'Check the status in pending site changes.',
                )
              : _tr(
                  '承認待ちの変更はありません。未登録の項目への入力はそのまま反映されます。',
                  'No changes are awaiting approval. Entries in previously blank fields take effect immediately.',
                ),
        ),
        actions: [
          if (submitted)
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext);
                _openInformationRequests();
              },
              child: Text(_tr('申請状況を見る', 'Check request status')),
            ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(_tr('現場詳細へ', 'Back to site details')),
          ),
        ],
      ),
    );
  }

  Widget _photoImage(Future<Uint8List> future, BoxFit fit) {
    const fallback = Center(child: Icon(Icons.broken_image_outlined));
    return FutureBuilder<Uint8List>(
      future: future,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        final bytes = snapshot.data;
        if (bytes == null) return fallback;
        return Image.memory(
          bytes,
          fit: fit,
          errorBuilder: (_, __, ___) => fallback,
        );
      },
    );
  }

  Future<void> _showPhotoPreview(SitePhotoRecord photo, int slot) async {
    final repository = _repository;
    if (repository == null) return;
    final download = repository.downloadPhoto(photo);
    await showTaskPage<void>(
      context: context,
      builder: (dialogContext) => TaskPageFrame(
        insetPadding: const EdgeInsets.all(16),
        child: SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AppBar(
                automaticallyImplyLeading: false,
                title: Text(
                  SkoLanguageController.isEnglish
                      ? 'Site Photo $slot'
                      : SkoLanguageController.trParams("現場写真{value0}", {
                          "value0": slot,
                        }),
                ),
                actions: [
                  if (widget.canManage)
                    IconButton(
                      tooltip: _tr('写真を変更', 'Change Photo'),
                      onPressed: () {
                        Navigator.pop(dialogContext);
                        _pickPhoto(slot);
                      },
                      icon: const Icon(Icons.edit_outlined),
                    ),
                  IconButton(
                    tooltip: _tr('戻る', 'Back'),
                    onPressed: () => Navigator.pop(dialogContext),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              Flexible(
                child: InteractiveViewer(
                  minScale: 1,
                  maxScale: 5,
                  child: _photoImage(download, BoxFit.contain),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _pickPhoto(int slot) async {
    final repository = _repository;
    if (repository == null) return;

    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(Icons.camera_alt_outlined),
              title: Text(_tr('カメラで撮影', 'Take Photo with Camera')),
              onTap: () => Navigator.pop(sheetContext, ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: Text(_tr('写真ライブラリから選択', 'Choose from Photo Library')),
              onTap: () => Navigator.pop(sheetContext, ImageSource.gallery),
            ),
          ],
        ),
      ),
    );
    if (source == null || !mounted) return;

    final image = await _picker.pickImage(
      source: source,
      imageQuality: 88,
      maxWidth: 2200,
    );
    if (image == null) return;
    final bytes = await image.readAsBytes();
    if (!mounted) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          SkoLanguageController.isEnglish
              ? 'Register site photo $slot?'
              : SkoLanguageController.trParams("現場写真{value0}を登録しますか？", {
                  "value0": slot,
                }),
        ),
        content: Text(
          _tr(
            '既存現場の写真変更は承認後に反映されます。',
            'Photo changes for an existing site are applied after approval.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(_tr('戻る', 'Back')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(_tr('確定して送信', 'Confirm and Send')),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    try {
      final pending = await repository.uploadPhoto(
        siteId: widget.site.id,
        slot: slot,
        bytes: bytes,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            pending
                ? _tr('写真変更を承認待ちで送信しました', 'Photo change sent for approval')
                : _tr('現場写真を登録しました', 'Site photo registered'),
          ),
        ),
      );
      await _loadPhotos();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '${_tr('写真を送信できませんでした', 'Could not send photo')}: $error',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final site = widget.site;
    return Scaffold(
      appBar: AppBar(
        title: Text(_tr('現場詳細', 'Site Details')),
        actions: [
          IconButton(
            tooltip: _tr('現場データの承認待ち', 'Pending site changes'),
            onPressed: _openInformationRequests,
            icon: const Icon(Icons.fact_check_outlined),
          ),
          IconButton(
            tooltip: _tr(
              '下請け会社・取引会社に共有',
              "Share with subcontractors / clients",
            ),
            onPressed: _share,
            icon: const Icon(Icons.ios_share_outlined),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(12, 6, 12, 18),
        children: [
          if (site.creatorName.isNotEmpty)
            InkWell(
              onTap: _showCreator,
              borderRadius: BorderRadius.circular(8),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Row(
                  children: [
                    const Icon(Icons.person_outline, size: 17),
                    const SizedBox(width: 6),
                    Text(
                      _tr('登録者 ', 'Registrant '),
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Expanded(
                      child: Text(
                        site.creatorName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                    const Icon(Icons.chevron_right, size: 17),
                  ],
                ),
              ),
            ),
          Text(
            site.formalName.isNotEmpty ? site.formalName : site.name,
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w900,
              fontSize: 16,
              height: 1.1,
            ),
          ),
          const SizedBox(height: 4),
          LayoutBuilder(
            builder: (context, constraints) {
              final gap = 8.0;
              final itemWidth = constraints.maxWidth >= 360
                  ? (constraints.maxWidth - gap) / 2
                  : constraints.maxWidth;
              final items = <Widget>[
                _compactDetail(
                  width: itemWidth,
                  icon: Icons.apartment_outlined,
                  label: _tr('現場名', 'Site Name'),
                  value: site.name,
                ),
                _compactDetail(
                  width: itemWidth,
                  icon: Icons.business_outlined,
                  label: _tr('取引先', "Client"),
                  value: site.customerName,
                  onTap: site.customerName.isEmpty
                      ? null
                      : () => _openMap(site.customerName),
                ),
                _compactDetail(
                  width: itemWidth,
                  icon: Icons.info_outline,
                  label: _tr('状態', 'Status'),
                  value: site.status.label,
                ),
                _compactDetail(
                  width: itemWidth,
                  icon: Icons.text_fields_outlined,
                  label: _tr('現場正式名称', "Official site name"),
                  value: site.formalName,
                ),
                _compactDetail(
                  width: itemWidth,
                  icon: Icons.person_pin_outlined,
                  label: _tr('担当者', 'Person in Charge'),
                  value: site.managerName,
                ),
                _compactDetail(
                  width: itemWidth,
                  icon: Icons.badge_outlined,
                  label: _tr('現場責任者', "Site supervisor"),
                  value: site.representativeName,
                ),
                _compactDetail(
                  width: itemWidth,
                  icon: Icons.phone_outlined,
                  label: _tr('責任者電話番号', "Supervisor phone number"),
                  value: site.representativePhone,
                  onTap: site.representativePhone.isEmpty
                      ? null
                      : () => _call(site.representativePhone),
                ),
                _compactDetail(
                  width: itemWidth,
                  icon: Icons.location_on_outlined,
                  label: _tr('現場住所', 'Site Address'),
                  value: site.address,
                  onTap: site.address.isEmpty
                      ? null
                      : () => _openMap(site.address),
                ),
                _compactDetail(
                  width: itemWidth,
                  icon: Icons.train_outlined,
                  label: _tr('最寄りの駅', 'Nearest Station'),
                  value: site.nearestStation,
                  onTap: site.nearestStation.isEmpty
                      ? null
                      : () => _openMap(site.nearestStation),
                ),
                _compactDetail(
                  width: itemWidth,
                  icon: Icons.event_available_outlined,
                  label: _tr('開始日', 'Start Date'),
                  value: site.startDate,
                ),
                _compactDetail(
                  width: itemWidth,
                  icon: Icons.event_busy_outlined,
                  label: _tr('終了日', 'End Date'),
                  value: site.endDate,
                ),
                _compactDetail(
                  width: constraints.maxWidth,
                  icon: Icons.notes_outlined,
                  label: _tr('備考', 'Notes'),
                  value: site.notes,
                  maxLines: 2,
                ),
              ];

              return Wrap(spacing: gap, runSpacing: 6, children: items);
            },
          ),
          if (site.createdAt.isNotEmpty ||
              (site.updatedAt.isNotEmpty && site.updatedAt != site.createdAt))
            Text(
              [
                if (site.createdAt.isNotEmpty)
                  (SkoLanguageController.isEnglish
                      ? 'Registered: ${site.createdAt}'
                      : '登録日: ${site.createdAt}'),
                if (site.updatedAt.isNotEmpty &&
                    site.updatedAt != site.createdAt)
                  (SkoLanguageController.isEnglish
                      ? 'Last updated: ${site.updatedAt}'
                      : '最終更新日: ${site.updatedAt}'),
              ].join('　'),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 10),
            ),
          const SizedBox(height: 10),
          if (_loadingPhotos)
            const Center(child: CircularProgressIndicator())
          else if (_photos.isNotEmpty || widget.canManage) ...[
            Text(
              _tr('現場写真', 'Site Photos'),
              style: Theme.of(
                context,
              ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                for (var slot = 1; slot <= 3; slot++) ...[
                  Expanded(child: _photoCard(slot)),
                  if (slot < 3) const SizedBox(width: 6),
                ],
              ],
            ),
            const SizedBox(height: 8),
          ],
          if (widget.canManage && _repository != null && site.id.isNotEmpty)
            ListTile(
              leading: const Icon(Icons.swap_horiz),
              title: Text(_tr('出勤共有の方向', 'Attendance Sharing Direction')),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(context).push<void>(
                MaterialPageRoute(
                  builder: (_) => SiteAttendanceDirectionPage(
                    siteId: site.id,
                    siteName: site.formalName.isEmpty
                        ? site.name
                        : site.formalName,
                    siteAddress: site.address,
                    repository: _repository,
                  ),
                ),
              ),
            ),
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 38,
                  child: FilledButton.icon(
                    onPressed: _share,
                    icon: const Icon(Icons.ios_share_outlined, size: 17),
                    label: Text(_tr('共有', 'Share'), maxLines: 1),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: SizedBox(
                  height: 38,
                  child: OutlinedButton.icon(
                    onPressed: _edit,
                    icon: const Icon(Icons.edit_outlined, size: 17),
                    label: Text(_tr('編集／登録', 'Edit / Register'), maxLines: 1),
                  ),
                ),
              ),
            ],
          ),
          if (widget.canManage &&
              widget.site.status != SiteStatus.completed) ...[
            const SizedBox(height: 6),
            SizedBox(
              height: 38,
              child: OutlinedButton.icon(
                onPressed: _requestComplete,
                icon: const Icon(Icons.archive_outlined, size: 17),
                label: Text(
                  _tr('現場終了を承認申請', 'Request Site Completion'),
                  maxLines: 1,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _photoCard(int slot) {
    SitePhotoRecord? photo;
    for (final item in _photos) {
      if (item.slot == slot) {
        photo = item;
        break;
      }
    }
    return AspectRatio(
      aspectRatio: 1.55,
      child: InkWell(
        onTap: photo == null
            ? (widget.canManage ? () => _pickPhoto(slot) : null)
            : () => _showPhotoPreview(photo!, slot),
        child: Container(
          decoration: BoxDecoration(
            border: Border.all(color: Theme.of(context).dividerColor),
            borderRadius: BorderRadius.circular(12),
          ),
          clipBehavior: Clip.antiAlias,
          child: photo == null
              ? Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.add_a_photo_outlined),
                    const SizedBox(height: 4),
                    Text(
                      SkoLanguageController.isEnglish
                          ? 'Photo $slot'
                          : SkoLanguageController.trParams("写真{value0}", {
                              "value0": slot,
                            }),
                    ),
                  ],
                )
              : _photoImage(
                  _photoThumbnails.putIfAbsent(
                    photo.storagePath,
                    () => _repository!.downloadPhoto(photo!),
                  ),
                  BoxFit.cover,
                ),
        ),
      ),
    );
  }

  Widget _compactDetail({
    required double width,
    required IconData icon,
    required String label,
    required String value,
    VoidCallback? onTap,
    int maxLines = 1,
  }) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) return const SizedBox.shrink();

    return SizedBox(
      width: width,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          decoration: BoxDecoration(
            border: Border.all(color: Theme.of(context).dividerColor),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, size: 16),
              const SizedBox(width: 6),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      SkoLanguageController.tr(label),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      trimmed,
                      maxLines: maxLines,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        height: 1.1,
                      ),
                    ),
                  ],
                ),
              ),
              if (onTap != null) ...[
                const SizedBox(width: 4),
                const Icon(Icons.open_in_new, size: 14),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class SiteEditRequestPage extends StatefulWidget {
  const SiteEditRequestPage({
    super.key,
    required this.site,
    this.onSubmit,
    this.loadTradeCompanies,
    this.loadManagers,
  });
  final Future<void> Function(Map<String, String> values)? onSubmit;
  final Future<List<SiteTradeCompanyOption>> Function()? loadTradeCompanies;
  final Future<List<SiteManagerOption>> Function()? loadManagers;
  final SiteRecord site;

  @override
  State<SiteEditRequestPage> createState() => _SiteEditRequestPageState();
}

class _SiteEditRequestPageState extends State<SiteEditRequestPage> {
  final _repository = SiteCloudRepository.maybeCreate();

  String _tr(String ja, String en) => SkoLanguageController.isEnglish ? en : ja;

  late final TextEditingController _name;
  late final TextEditingController _formalName;
  late final TextEditingController _representative;
  late final TextEditingController _phone;
  late final TextEditingController _address;
  late final TextEditingController _station;
  late final TextEditingController _startDate;
  late final TextEditingController _endDate;
  late final TextEditingController _notes;

  List<SiteTradeCompanyOption> _tradeCompanies = const [];
  List<SiteManagerOption> _managers = const [];
  String? _customerId;
  String? _managerWorkerId;
  late SiteStatus _status;
  bool _loadingOptions = true;
  String? _optionError;
  bool _submitting = false;
  bool _returning = false;
  String? _submitError;

  @override
  void initState() {
    super.initState();
    final site = widget.site;
    _name = TextEditingController(text: site.name);
    _formalName = TextEditingController(text: site.formalName);
    _representative = TextEditingController(text: site.representativeName);
    _phone = TextEditingController(text: site.representativePhone);
    _address = TextEditingController(text: site.address);
    _station = TextEditingController(text: site.nearestStation);
    _startDate = TextEditingController(text: site.startDate);
    _endDate = TextEditingController(text: site.endDate);
    _notes = TextEditingController(text: site.notes);
    _customerId = site.customerId.isEmpty ? null : site.customerId;
    _managerWorkerId = site.managerWorkerId.isEmpty
        ? null
        : site.managerWorkerId;
    _status = site.status;
    _loadOptions();
  }

  Future<void> _loadOptions() async {
    final repository = _repository;
    if (repository == null &&
        (widget.loadTradeCompanies == null || widget.loadManagers == null)) {
      if (!mounted) return;
      setState(() {
        _loadingOptions = false;
        _optionError = _tr(
          '取引会社・担当者を読み込めませんでした',
          "Could not load clients or contacts",
        );
      });
      return;
    }
    try {
      final tradeCompanies =
          await (widget.loadTradeCompanies?.call() ??
              repository!.loadCustomerTradeCompanies());
      final managers =
          await (widget.loadManagers?.call() ?? repository!.loadSiteManagers());

      final seenCustomers = <String>{};
      final customerItems = [
        for (final item in tradeCompanies)
          if (seenCustomers.add(item.customerId)) item,
      ];
      if (_customerId != null &&
          !customerItems.any((item) => item.customerId == _customerId) &&
          widget.site.customerName.isNotEmpty) {
        customerItems.insert(
          0,
          SiteTradeCompanyOption(
            tradeCompanyId: '',
            customerId: _customerId!,
            name: widget.site.customerName,
          ),
        );
      }

      final managerItems = <SiteManagerOption>[...managers];
      if (_managerWorkerId != null &&
          !managerItems.any((item) => item.workerId == _managerWorkerId) &&
          widget.site.managerName.isNotEmpty) {
        managerItems.insert(
          0,
          SiteManagerOption(
            workerId: _managerWorkerId!,
            name: widget.site.managerName,
          ),
        );
      }

      if (!mounted) return;
      setState(() {
        _tradeCompanies = customerItems;
        _managers = managerItems;
        _loadingOptions = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loadingOptions = false;
        _optionError = error.toString();
      });
    }
  }

  @override
  void dispose() {
    for (final controller in [
      _name,
      _formalName,
      _representative,
      _phone,
      _address,
      _station,
      _startDate,
      _endDate,
      _notes,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  String _dbStatus(SiteStatus value) =>
      value == SiteStatus.preparing ? 'preparation' : value.name;

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_submitting,
      child: Scaffold(
        appBar: AppBar(title: Text(_tr('現場 編集／登録', 'Edit / Register Site'))),
        body: _loadingOptions
            ? const Center(child: CircularProgressIndicator())
            : ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  if (_optionError != null) ...[
                    Text(
                      _optionError!,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                  _field(_name, _tr('現場名', 'Site Name')),
                  DropdownButtonFormField<String>(
                    initialValue: _customerId,
                    decoration: InputDecoration(
                      labelText: _tr('取引先', "Client"),
                      border: const OutlineInputBorder(),
                    ),
                    items: [
                      for (final item in _tradeCompanies)
                        DropdownMenuItem(
                          value: item.customerId,
                          child: Text(item.name),
                        ),
                    ],
                    onChanged: _submitting || _returning
                        ? null
                        : (value) => setState(() => _customerId = value),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<SiteStatus>(
                    initialValue: _status,
                    decoration: InputDecoration(
                      labelText: _tr('状態', 'Status'),
                      border: const OutlineInputBorder(),
                    ),
                    items: [
                      for (final value in SiteStatus.values)
                        DropdownMenuItem(
                          value: value,
                          child: Text(value.label),
                        ),
                    ],
                    onChanged: _submitting || _returning
                        ? null
                        : (value) => setState(() => _status = value ?? _status),
                  ),
                  const SizedBox(height: 12),
                  _field(_formalName, _tr('現場正式名称', "Official site name")),
                  DropdownButtonFormField<String>(
                    initialValue: _managerWorkerId ?? '',
                    decoration: InputDecoration(
                      labelText: _tr('担当者', 'Person in Charge'),
                      border: const OutlineInputBorder(),
                    ),
                    items: [
                      DropdownMenuItem<String>(
                        value: '',
                        child: Text(_tr('未設定', 'Not set')),
                      ),
                      for (final item in _managers)
                        DropdownMenuItem<String>(
                          value: item.workerId,
                          child: Text(item.name),
                        ),
                    ],
                    onChanged: _submitting || _returning
                        ? null
                        : (value) => setState(
                            () => _managerWorkerId =
                                (value == null || value.isEmpty) ? null : value,
                          ),
                  ),
                  const SizedBox(height: 12),
                  _field(_representative, _tr('現場責任者', "Site supervisor")),
                  _field(
                    _phone,
                    _tr('責任者電話番号', "Supervisor phone number"),
                    keyboardType: TextInputType.phone,
                  ),
                  _field(_address, _tr('現場住所', 'Site Address')),
                  _field(_station, _tr('最寄りの駅', 'Nearest Station')),
                  _field(_startDate, _tr('開始日', 'Start Date')),
                  _field(_endDate, _tr('終了日', 'End Date')),
                  _field(_notes, _tr('備考', 'Notes'), maxLines: 3),
                  if (_submitError != null) ...[
                    Text(
                      _submitError!,
                      key: const Key('site-edit-submit-error'),
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                  const SizedBox(height: 6),
                  FilledButton.icon(
                    onPressed: _submitting || _returning ? null : _submit,
                    icon: const Icon(Icons.check),
                    label: Text(
                      _submitting
                          ? _tr('送信中…', 'Sending…')
                          : _tr('変更内容を確認', 'Review Changes'),
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  Future<void> _submit() async {
    if (_submitting || _returning) return;
    if (_name.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(_tr('現場名を入力してください', 'Enter a site name'))),
      );
      return;
    }
    if (_customerId == null || _customerId!.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _tr(
              '連携会社登録にある取引会社から選択してください',
              "Select a client from Linked companies",
            ),
          ),
        ),
      );
      return;
    }
    final values = <String, String>{
      'name': _name.text.trim(),
      'customer_id': _customerId!,
      'status': _dbStatus(_status),
      'formal_name': _formalName.text.trim(),
      'manager_worker_id': _managerWorkerId ?? '',
      'representative_name': _representative.text.trim(),
      'representative_phone': _phone.text.trim(),
      'address': _address.text.trim(),
      'nearest_station': _station.text.trim(),
      'starts_at': _startDate.text.trim(),
      'ends_at': _endDate.text.trim(),
      'notes': _notes.text.trim(),
    };
    setState(() {
      _submitting = true;
      _submitError = null;
    });
    var pending = true;
    try {
      var decisionMade = false;
      void decide(BuildContext dialogContext, bool approved) {
        if (decisionMade) return;
        decisionMade = true;
        Navigator.pop(dialogContext, approved);
      }

      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(
            _tr('現場情報の変更を申請しますか？', 'Request changes to site information?'),
          ),
          content: Text(
            _tr(
              '登録済みの現場情報は承認後に反映されます。',
              'Changes to registered site information are applied after approval.',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => decide(dialogContext, false),
              child: Text(_tr('戻る', 'Back')),
            ),
            FilledButton(
              onPressed: () => decide(dialogContext, true),
              child: Text(_tr('確定して申請', 'Confirm and Submit')),
            ),
          ],
        ),
      );
      if (confirmed != true || !mounted) return;
      final onSubmit = widget.onSubmit;
      if (onSubmit != null) {
        await onSubmit(values);
      } else {
        final repository = _repository;
        if (repository == null) {
          throw StateError('接続を確認してください。');
        }
        pending = await repository.submitInformationChange(
          siteId: widget.site.id,
          values: values,
        );
      }
      if (!mounted) return;
      setState(() => _returning = true);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _submitError = _tr(
          '申請結果を確認できませんでした。入力内容は残っています。重複送信を避けるため、再送前に申請状況をご確認ください。',
          'The result could not be confirmed. Your input is retained. Check the request status before retrying to avoid duplicate submissions.',
        );
      });
    } finally {
      if (mounted) {
        setState(() => _submitting = false);
        if (_returning) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) Navigator.of(context).pop(pending);
          });
        }
      }
    }
  }

  Widget _field(
    TextEditingController controller,
    String label, {
    int maxLines = 1,
    TextInputType? keyboardType,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: TextField(
      enabled: !_submitting && !_returning,
      controller: controller,
      maxLines: maxLines,
      keyboardType: keyboardType,
      decoration: InputDecoration(
        labelText: SkoLanguageController.tr(label),
        border: const OutlineInputBorder(),
      ),
    ),
  );
}
