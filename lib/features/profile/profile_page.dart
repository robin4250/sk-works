import 'profile_signature_card139.dart';
import 'profile_signature_access139.dart';
import 'profile_header140.dart';
import 'profile_cover_repository137.dart';
import 'profile_photo_crop_image141.dart';
import 'profile_photo_crop_page141.dart';

import 'package:flutter/foundation.dart';

import 'profile_content_layout137.dart';
import '../../branding/company_logo_text113.dart';

import 'dart:async';
// ignore_for_file: prefer_interpolation_to_compose_strings

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:url_launcher/url_launcher.dart';

import '../auth/auth_error_message.dart';
import '../auth/secondary_reset_session_guard.dart';
import '../auth/app_auth_mutation_gateway.dart';
import '../account_deletion/account_deletion_page.dart';
import '../help/manual_content.dart';
import '../help/manual_library_page.dart';
import '../notifications/notification_bell.dart';
import '../../international/language_controller.dart';
import '../people/personnel_family_member.dart';
import '../people/own_document_registration_page.dart';
import '../qualifications/own_qualification_registration_page.dart';
import 'profile_repository.dart';
import 'personal_profile_fields_page.dart';
import '../../data/supabase_backend.dart';
import 'personal_details_page.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key, required this.role});

  final ManualRole role;

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  final _repository = ProfileRepository.maybeCreate();
  final _picker = ImagePicker();
  SupabaseProfileSignatureAccess139? _signatureAccess139;
  Widget _ownSignature139(String companyId) {
    final client = SupabaseBackend.client;
    if (_signatureAccess139 == null ||
        _signatureAccess139!.companyId != companyId ||
        !identical(_signatureAccess139!.client, client)) {
      _signatureAccess139 = SupabaseProfileSignatureAccess139(
        client,
        companyId,
      );
    }
    return ProfileSignatureCard139(
      key: ValueKey('profile-signature139-$companyId'),
      access: _signatureAccess139!,
    );
  }

  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _personalSkoId = TextEditingController();
  final _personnelName = TextEditingController();
  final _personnelRole = TextEditingController();
  final _personnelPhone = TextEditingController();
  final _personnelAddress = TextEditingController();
  final _emergencyName = TextEditingController();
  final _emergencyRelation = TextEditingController();
  final _emergencyPhone = TextEditingController();
  final _emergencyAddress = TextEditingController();
  final _familyComposition = TextEditingController();
  List<EditableFamilyMember> _familyMembers = <EditableFamilyMember>[];
  String _bloodType = '';
  String? _workerId;
  String _employeeNumber = '';
  String _department = '';
  String _hireDate = '';

  final _profileHeaderKey141 = GlobalKey();
  MemoryImage? _cover137;
  bool _coverBusy137 = false;
  int _coverGeneration137 = 0;

  ProfileData? _data;
  bool _loading = true;
  bool _saving = false;
  String? _error;
  String? _personnelError;
  int _loadRevision = 0;

  SecondaryResetSessionGuard? _pageSessionGuard;
  bool _pageSessionInvalidated = false;

  bool _pageSessionObservedInvalid = false;

  bool get _pageSessionCurrent {
    if (_pageSessionInvalidated || _pageSessionObservedInvalid) return false;
    if (_pageSessionGuard?.isCurrent != true) {
      // A build/request that observes a silent session change retires this State.
      // Even a later silent return to the original SID must not reveal old rows.
      _pageSessionObservedInvalid = true;
      return false;
    }
    return true;
  }

  void _bindPageSession() {
    final repository = _repository;
    if (repository == null) {
      _pageSessionInvalidated = true;
      return;
    }
    try {
      _pageSessionGuard = SecondaryResetSessionGuard(
        currentSession: () => repository.currentSession,
        changes: repository.authChanges,
        onInvalidated: _invalidatePageSession,
      );
    } catch (_) {
      _pageSessionInvalidated = true;
    }
  }

  void _invalidatePageSession() {
    if (!mounted || _pageSessionInvalidated) return;
    setState(() {
      _pageSessionInvalidated = true;
      _loadRevision++;
      _data = null;
      _coverGeneration137++;
      final previousCover = _cover137;
      _cover137 = null;
      if (previousCover != null) unawaited(previousCover.evict());
      _workerId = null;
      _employeeNumber = '';
      _department = '';
      _hireDate = '';
      _bloodType = '';
      _familyMembers = <EditableFamilyMember>[];
      for (final controller in [
        _name,
        _phone,
        _personalSkoId,
        _personnelName,
        _personnelRole,
        _personnelPhone,
        _personnelAddress,
        _emergencyName,
        _emergencyRelation,
        _emergencyPhone,
        _emergencyAddress,
        _familyComposition,
      ]) {
        controller.clear();
      }
      _personnelError = null;
      _loading = false;
      _error = null;
    });
  }

  Widget _sessionChangedPage() => Scaffold(
    appBar: AppBar(
      title: CompanyLogoText113(
        SkoLanguageController.isEnglish
            ? 'Session changed'
            : SkoLanguageController.tr("ログイン状態が変わりました"),
      ),
    ),
    body: Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: CompanyLogoText113(
          SkoLanguageController.isEnglish
              ? 'Close this page and reopen it from your current account.'
              : SkoLanguageController.tr("この画面を閉じて、現在のアカウントから開き直してください。"),
          textAlign: TextAlign.center,
        ),
      ),
    ),
  );

  @override
  void initState() {
    super.initState();
    _bindPageSession();
    if (_pageSessionCurrent) {
      _load();
      _loadCover137();
    }
  }

  @override
  void dispose() {
    _coverGeneration137++;
    final cover = _cover137;
    if (cover != null) unawaited(cover.evict());
    unawaited(_pageSessionGuard?.close());
    _name.dispose();
    _phone.dispose();
    _personalSkoId.dispose();
    _personnelName.dispose();
    _personnelRole.dispose();
    _personnelPhone.dispose();
    _personnelAddress.dispose();
    _emergencyName.dispose();
    _emergencyRelation.dispose();
    _emergencyPhone.dispose();
    _emergencyAddress.dispose();
    _familyComposition.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    if (!_pageSessionCurrent) {
      _invalidatePageSession();
      return;
    }
    final repository = _repository;
    if (repository == null) {
      setState(() {
        _loading = false;
        _error = SkoLanguageController.isEnglish
            ? 'Profile is unavailable.'
            : 'プロフィールを利用できません。';
      });
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });

    final revision = ++_loadRevision;
    final client = SupabaseBackend.client;
    final initialIdentity = SecondaryResetSessionGuard.identityOf(
      client.auth.currentSession,
    );
    SecondaryResetSessionGuard? guard;
    final owner = AppAuthMutationGateway.forClient(client);
    try {
      guard = SecondaryResetSessionGuard(
        currentSession: () => client.auth.currentSession,
        changes: client.auth.onAuthStateChange,
      );
      final epoch = await owner.externalFlowAdmission();
      if (epoch == null) throw StateError('ログイン状態を確認してください。');
      final data = await repository.load();
      Map<String, dynamic>? personnel;
      String? personnelError;
      if (data.companyAvailable && data.companyId.isNotEmpty) {
        try {
          personnel = await repository.loadPersonnelProfile();
        } catch (_) {
          personnelError = '会社の従業員情報を取得できません。個人情報とは別に再読み込みしてください。';
        }
      } else if (!data.companyAvailable) {
        personnelError = '会社情報を取得できません。個人情報は引き続き利用できます。';
      }
      await guard.checkAfterQueuedEvents();
      if (!_pageSessionCurrent ||
          !mounted ||
          revision != _loadRevision ||
          !owner.isExternalFlowCurrent(epoch) ||
          initialIdentity !=
              SecondaryResetSessionGuard.identityOf(
                client.auth.currentSession,
              )) {
        return;
      }
      _name.text = data.displayName;
      _phone.text = ProfileRepository.domesticJapanesePhoneValue(data.phone);
      _personalSkoId.text = data.personalSkoId;
      _workerId = personnel?['worker_id']?.toString();
      _employeeNumber = personnel?['employee_number']?.toString() ?? '';
      _department = personnel?['department']?.toString() ?? '';
      _hireDate = personnel?['hire_date']?.toString() ?? '';
      _personnelName.text = personnel?['name']?.toString() ?? data.displayName;
      _personnelRole.text = personnel?['role']?.toString() ?? '';
      _personnelPhone.text = ProfileRepository.domesticJapanesePhoneValue(
        personnel?['phone']?.toString() ?? data.phone,
      );
      _personnelAddress.text = personnel?['address']?.toString() ?? '';
      _bloodType = personnel?['blood_type']?.toString() ?? '';
      _emergencyName.text = personnel?['emergency_name']?.toString() ?? '';
      _emergencyRelation.text =
          personnel?['emergency_relation']?.toString() ?? '';
      _emergencyPhone.text = ProfileRepository.domesticJapanesePhoneValue(
        personnel?['emergency_phone']?.toString() ?? '',
      );
      _emergencyAddress.text =
          personnel?['emergency_address']?.toString() ?? '';
      _familyComposition.text =
          personnel?['family_composition']?.toString() ?? '';
      final familyRaw = personnel?['family_members'];
      _familyMembers = familyRaw is List
          ? [
              for (final item in familyRaw)
                if (item is Map)
                  EditableFamilyMember.fromValue(
                    PersonnelFamilyMember.fromJson(
                      Map<String, dynamic>.from(item),
                    ),
                  ),
            ]
          : <EditableFamilyMember>[];
      setState(() {
        _data = data;
        _personnelError = personnelError;
        _loading = false;
      });
    } catch (_) {
      if (!_pageSessionCurrent || !mounted || revision != _loadRevision) return;
      setState(() {
        _loading = false;
        _error = 'プロフィールを取得できません。ログイン状態を確認して再読み込みしてください。';
      });
    } finally {
      await guard?.close();
    }
  }

  Future<void> _changePersonalSkoId() async {
    final repository = _repository;
    if (repository == null) return;
    setState(() => _saving = true);
    try {
      final id = await repository.changePersonalSkoId(_personalSkoId.text);
      if (!mounted) return;
      _personalSkoId.text = id;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: CompanyLogoText113(
            SkoLanguageController.isEnglish
                ? 'Personal SKO ID updated'
                : SkoLanguageController.tr("個人SKO IDを変更しました"),
          ),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: CompanyLogoText113(error.toString())));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _save() async {
    final repository = _repository;
    if (repository == null) return;
    if (_name.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: CompanyLogoText113(SkoLanguageController.tr("氏名を入力してください")),
        ),
      );
      return;
    }

    final rawPhone = _phone.text.trim();
    final currentAuthPhone = repository.currentAuthPhone ?? '';

    if (rawPhone.isEmpty && currentAuthPhone.isNotEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: CompanyLogoText113(
            SkoLanguageController.tr("ログインIDの電話番号は空にできません"),
          ),
        ),
      );
      return;
    }

    if (rawPhone.isNotEmpty &&
        !ProfileRepository.isSupportedJapaneseMobileValue(rawPhone)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: CompanyLogoText113(
            SkoLanguageController.tr("070 / 080 / 090から始まる携帯電話番号を入力してください"),
          ),
        ),
      );
      return;
    }

    setState(() => _saving = true);
    try {
      final normalizedInput = rawPhone.isEmpty
          ? ''
          : ProfileRepository.normalizeJapanesePhoneValue(rawPhone);
      final normalizedCurrent = currentAuthPhone.isEmpty
          ? ''
          : ProfileRepository.normalizeJapanesePhoneValue(currentAuthPhone);

      if (normalizedInput.isNotEmpty && normalizedInput != normalizedCurrent) {
        final requestedPhone = await repository.requestPhoneChange(rawPhone);
        if (!mounted) return;

        final code = await _requestPhoneOtp(requestedPhone);
        if (code == null) {
          if (!mounted) return;
          setState(() => _saving = false);
          return;
        }

        await repository.verifyPhoneChange(phone: requestedPhone, code: code);
      }

      await repository.save(displayName: _name.text, phone: normalizedInput);
      await _load();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: CompanyLogoText113(
            SkoLanguageController.isEnglish
                ? 'Profile saved'
                : SkoLanguageController.tr("プロフィールを保存しました"),
          ),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      final message = error is Exception
          ? friendlyAuthErrorMessage(error.toString())
          : error.toString();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: CompanyLogoText113(
            SkoLanguageController.trParams("保存できませんでした: {value0}", {
              "value0": message,
            }),
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _savePersonnel() async {
    final repository = _repository;
    final workerId = _workerId;
    if (repository == null || workerId == null || workerId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: CompanyLogoText113(SkoLanguageController.tr("社員情報を確認できません")),
        ),
      );
      return;
    }
    if (_personnelName.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: CompanyLogoText113(SkoLanguageController.tr("名前を入力してください")),
        ),
      );
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: CompanyLogoText113(SkoLanguageController.tr("社員個人情報を保存しますか？")),
        content: CompanyLogoText113(
          SkoLanguageController.tr(
            "未登録の個人情報はそのまま登録されます。登録済み情報の変更は1〜3名で登録した承認者の承認後に反映されます。",
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: CompanyLogoText113(SkoLanguageController.tr('戻る')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: CompanyLogoText113(SkoLanguageController.tr('確定して保存')),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    setState(() => _saving = true);
    try {
      final result = await repository.savePersonnelProfile(
        workerId: workerId,
        payload: {
          'name': _personnelName.text.trim(),
          'kind': 'employee',
          'blood_type': _bloodType,
          'role': _personnelRole.text.trim(),
          'phone': _personnelPhone.text.trim(),
          'address': _personnelAddress.text.trim(),
          'emergency_name': _emergencyName.text.trim(),
          'emergency_relation': _emergencyRelation.text.trim(),
          'emergency_phone': _emergencyPhone.text.trim(),
          'emergency_address': _emergencyAddress.text.trim(),
          'family_composition': _familyComposition.text.trim(),
          'family_members': [
            for (final member in _familyMembers) member.toValue().toJson(),
          ],
        },
      );
      if (!mounted) return;
      final pending = result['requires_approval'] == true;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: CompanyLogoText113(
            pending
                ? SkoLanguageController.tr("変更申請を送信しました。登録済み承認者の承認後に反映されます。")
                : SkoLanguageController.tr("社員個人情報を保存しました"),
          ),
        ),
      );
      if (!pending) await _load();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: CompanyLogoText113(
            SkoLanguageController.trParams("社員個人情報を保存できませんでした: {value0}", {
              "value0": error,
            }),
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<String?> _requestPhoneOtp(String phone) async {
    final controller = TextEditingController();
    final result = await showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        title: CompanyLogoText113(SkoLanguageController.tr("電話番号のSMS確認")),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            CompanyLogoText113(
              SkoLanguageController.trParams(
                "新しい電話番号 {value0} に届いた6桁コードを入力してください。",
                {"value0": phone},
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: controller,
              autofocus: true,
              keyboardType: TextInputType.number,
              maxLength: 6,
              decoration: InputDecoration(
                labelText: SkoLanguageController.tr("承認コード"),
                prefixIcon: Icon(Icons.sms_outlined),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () async {
              try {
                await _repository?.resendPhoneChange(phone);
                if (!mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: CompanyLogoText113(
                      SkoLanguageController.tr("SMSを再送しました"),
                    ),
                  ),
                );
              } catch (error) {
                if (!mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: CompanyLogoText113(
                      friendlyAuthErrorMessage(error.toString()),
                    ),
                  ),
                );
              }
            },
            child: CompanyLogoText113(SkoLanguageController.tr("SMS再送")),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: CompanyLogoText113(SkoLanguageController.tr('キャンセル')),
          ),
          FilledButton(
            onPressed: () {
              final code = controller.text.replaceAll(RegExp(r'\D'), '');
              if (code.length != 6) return;
              Navigator.of(dialogContext).pop(code);
            },
            child: CompanyLogoText113(SkoLanguageController.tr('確認')),
          ),
        ],
      ),
    );
    controller.dispose();
    return result;
  }

  Future<void> _openGoogleMap(String address) async {
    final query = address.trim();
    if (query.isEmpty) return;
    final uri = Uri.https('www.google.com', '/maps/search/', {
      'api': '1',
      'query': query,
    });
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication) &&
        mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: CompanyLogoText113(
            SkoLanguageController.tr("Googleマップを開けませんでした"),
          ),
        ),
      );
    }
  }

  Future<void> _loadCover137() async {
    if (!SupabaseBackend.isInitialized || !_pageSessionCurrent) return;
    final generation = ++_coverGeneration137;
    try {
      final bytes = await ProfileCoverRepository137(SupabaseBackend.client)
          .load();
      if (!mounted ||
          !_pageSessionCurrent ||
          generation != _coverGeneration137 ||
          bytes == null) {
        return;
      }
      setState(() => _cover137 = MemoryImage(bytes));
    } catch (_) {
      // Cover availability must not block the person's profile or forms.
    }
  }

  Future<void> _pickCover137() async {
    if (_coverBusy137 ||
        _saving ||
        !_pageSessionCurrent ||
        !SupabaseBackend.isInitialized) {
      return;
    }
    final frame = _profileHeaderKey141.currentContext?.size;
    if (frame == null || frame.isEmpty) return;
    setState(() => _coverBusy137 = true);
    final generation = ++_coverGeneration137;
    bool current() =>
        mounted && _pageSessionCurrent && generation == _coverGeneration137;
    try {
      final photo = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 75,
        maxWidth: 1600,
        maxHeight: 1600,
      );
      if (photo == null || !current()) return;
      if (await photo.length() > 12 * 1024 * 1024) {
        throw const FormatException('画像は12MB以下のものを選んでください。');
      }
      await _pageSessionGuard!.checkAfterQueuedEvents();
      if (!mounted || !_pageSessionCurrent) return;
      final source = await photo.readAsBytes();
      if (!current()) return;
      final prepared = await compute(prepareProfileCrop141, source);
      await _pageSessionGuard!.checkAfterQueuedEvents();
      if (!current()) return;
      if (!mounted) return;
      final jpeg = await Navigator.of(context).push<Uint8List>(
        MaterialPageRoute(
          builder: (_) => ProfilePhotoCropPage141(
            image: prepared,
            aspectRatio: frame.width / frame.height,
            avatar: false,
          ),
        ),
      );
      await _pageSessionGuard!.checkAfterQueuedEvents();
      if (jpeg == null || !current()) return;
      await ProfileCoverRepository137(SupabaseBackend.client)
          .save(jpeg, isCurrent: current);
      if (!mounted || !current()) return;
      final previous = _cover137;
      setState(() => _cover137 = MemoryImage(jpeg));
      if (previous != null) unawaited(previous.evict());
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            SkoLanguageController.isEnglish
                ? 'Cover photo saved.'
                : '背景写真を保存しました。',
          ),
        ),
      );
    } catch (_) {
      if (!mounted || !current()) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            SkoLanguageController.isEnglish
                ? 'Could not save this photo. Choose a JPEG or PNG photo and try again.'
                : '背景写真を保存できませんでした。JPEG・PNGの写真を選び直してください。',
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _coverBusy137 = false);
    }
  }

  Future<void> _pickPhoto() async {
    final repository = _repository;
    if (repository == null || _saving || _coverBusy137 || !_pageSessionCurrent) {
      return;
    }
    setState(() => _saving = true);
    try {
      await _pageSessionGuard!.checkAfterQueuedEvents();
      final photo = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 88,
        maxWidth: 1200,
        maxHeight: 1200,
      );
      await _pageSessionGuard!.checkAfterQueuedEvents();
      if (photo == null || !mounted || !_pageSessionCurrent) return;
      if (await photo.length() > 12 * 1024 * 1024) {
        throw const FormatException('画像は12MB以下のものを選んでください。');
      }
      await _pageSessionGuard!.checkAfterQueuedEvents();
      if (!mounted || !_pageSessionCurrent) return;
      final source = await photo.readAsBytes();
      await _pageSessionGuard!.checkAfterQueuedEvents();
      if (!mounted || !_pageSessionCurrent) return;
      final prepared = await compute(prepareProfileCrop141, source);
      await _pageSessionGuard!.checkAfterQueuedEvents();
      if (!mounted || !_pageSessionCurrent) return;
      if (!mounted) return;
      final jpeg = await Navigator.of(context).push<Uint8List>(
        MaterialPageRoute(
          builder: (_) => ProfilePhotoCropPage141(
            image: prepared,
            aspectRatio: 1,
            avatar: true,
          ),
        ),
      );
      await _pageSessionGuard!.checkAfterQueuedEvents();
      if (jpeg == null || !mounted || !_pageSessionCurrent) return;
      await repository.uploadAvatar(
        bytes: jpeg,
        filename: 'profile.jpg',
        isCurrent: () => mounted && _pageSessionCurrent && _saving,
      );
      await _pageSessionGuard!.checkAfterQueuedEvents();
      if (!mounted || !_pageSessionCurrent) return;
      await _load();
      if (!mounted || !_pageSessionCurrent) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: CompanyLogoText113(
            SkoLanguageController.tr("プロフィール写真を更新しました"),
          ),
        ),
      );
    } catch (_) {
      if (!mounted || !_pageSessionCurrent) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            SkoLanguageController.isEnglish
                ? 'Could not save this photo. Choose another photo.'
                : '写真を保存できませんでした。別の写真を選んでください。',
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Widget _profileFamilyMemberCard(int index) {
    final member = _familyMembers[index];
    final birth = member.birthDate;
    final age = member.toValue().ageOn();

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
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
                      labelText: SkoLanguageController.tr('氏名'),
                    ),
                    onChanged: (value) => member.name = value,
                  ),
                ),
                IconButton(
                  tooltip: SkoLanguageController.tr("家族情報を削除"),
                  onPressed: _saving
                      ? null
                      : () => setState(() => _familyMembers.removeAt(index)),
                  icon: const Icon(Icons.remove_circle_outline),
                ),
              ],
            ),
            const SizedBox(height: 8),
            TextFormField(
              initialValue: member.relation,
              enabled: !_saving,
              decoration: InputDecoration(
                labelText: SkoLanguageController.tr("続柄（夫・妻・子・扶養家族など）"),
              ),
              onChanged: (value) => member.relation = value,
            ),
            const SizedBox(height: 8),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.cake_outlined),
              title: CompanyLogoText113(SkoLanguageController.tr('誕生日')),
              subtitle: CompanyLogoText113(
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
              title: CompanyLogoText113(SkoLanguageController.tr('扶養家族として登録')),
              subtitle: CompanyLogoText113(
                SkoLanguageController.tr("社会保険等で扶養対象として扱う場合にON"),
              ),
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

  @override
  Widget build(BuildContext context) {
    if (!_pageSessionCurrent) return _sessionChangedPage();
    SkoLanguageController.watch(context);
    final data = _data;

    return Scaffold(
      appBar: AppBar(
        title: CompanyLogoText113(
          SkoLanguageController.tr('プロフィール'),
          style: const TextStyle(fontWeight: FontWeight.w900),
        ),
        actions: const [SkoNotificationBell()],
      ),
      body: SafeArea(
        child: ProfileContentLayout137(
          children: [
            ProfileHeader140(
              key: _profileHeaderKey141,
              cover: _cover137,
              avatar: data?.avatarUrl == null
                  ? null
                  : NetworkImage(data!.avatarUrl!),
            ),
            const SizedBox(height: 20),
            if (_loading) const Center(child: CircularProgressIndicator()),
            if (_error != null)
              Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      CompanyLogoText113(
                        SkoLanguageController.trError(_error!),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 16),
                      FilledButton.icon(
                        onPressed: _load,
                        icon: const Icon(Icons.refresh),
                        label: CompanyLogoText113(
                          SkoLanguageController.tr('再読み込み'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            if (!_loading && _error == null) ...[
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      ProfileAccountHeading140(
                        busy: _coverBusy137,
                        onChangeAvatar:
                            _loading ||
                                _error != null ||
                                _saving ||
                                _coverBusy137
                            ? null
                            : _pickPhoto,
                        onChangeCover:
                            _loading ||
                                _error != null ||
                                _saving ||
                                _coverBusy137
                            ? null
                            : _pickCover137,
                      ),
                      const SizedBox(height: 16),
                      TextField(
                        controller: _name,
                        enabled: !_saving,
                        decoration: InputDecoration(
                          labelText: SkoLanguageController.tr('氏名'),
                          prefixIcon: Icon(Icons.person_outline),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _phone,
                        enabled: !_saving,
                        keyboardType: TextInputType.phone,
                        decoration: InputDecoration(
                          labelText: SkoLanguageController.tr('電話番号'),
                          prefixIcon: Icon(Icons.phone_outlined),
                        ),
                      ),
                      if ((data?.email ?? '').isNotEmpty) ...[
                        const SizedBox(height: 12),
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: const Icon(Icons.email_outlined),
                          title: CompanyLogoText113(
                            SkoLanguageController.tr('メールアドレス'),
                          ),
                          subtitle: CompanyLogoText113(data!.email),
                        ),
                      ],
                      if ((data?.companyName ?? '').isNotEmpty) ...[
                        const Divider(),
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: const Icon(Icons.business_outlined),
                          title: CompanyLogoText113(
                            SkoLanguageController.tr('所属会社'),
                          ),
                          subtitle: CompanyLogoText113(data!.companyName),
                        ),
                      ],
                      const Divider(),
                      TextField(
                        controller: _personalSkoId,
                        enabled: !_saving,
                        textCapitalization: TextCapitalization.characters,
                        decoration: InputDecoration(
                          labelText: SkoLanguageController.tr('個人SKO ID'),
                          helperText: SkoLanguageController.tr(
                            "プロフィールから変更できます。SKO-に続けて英数字4〜20文字。",
                          ),
                          prefixIcon: const Icon(Icons.alternate_email),
                          suffixIcon: IconButton(
                            tooltip: SkoLanguageController.tr("個人SKO IDを変更"),
                            onPressed: _saving ? null : _changePersonalSkoId,
                            icon: const Icon(Icons.check_circle_outline),
                          ),
                        ),
                      ),
                      if ((data?.companyId ?? '').isNotEmpty) ...[
                        const Divider(),
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: const Icon(Icons.badge_outlined),
                          title: CompanyLogoText113(
                            SkoLanguageController.tr('SKO会社ID'),
                          ),
                          subtitle: SelectableText(data!.companyId),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
            if (!_loading &&
                _error == null &&
                data?.companyAvailable == true &&
                data!.companyId.isNotEmpty)
              _ownSignature139(data.companyId),
            const SizedBox(height: 16),
            if (!_loading && _error == null)
              Card(
                child: ListTile(
                  leading: const Icon(Icons.list_alt_outlined),
                  title: CompanyLogoText113(
                    SkoLanguageController.isEnglish ? 'Profile fields' : '自由項目',
                  ),
                  subtitle: CompanyLogoText113(
                    SkoLanguageController.isEnglish
                        ? 'Up to 3 fields · private or shared with friends'
                        : '3枠・項目ごとに非公開／友達に公開',
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: _saving
                      ? null
                      : () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const PersonalProfileFieldsPage(),
                          ),
                        ),
                ),
              ),
            const SizedBox(height: 16),
            Card(
              key: const Key('profile-personal-details-section'),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    CompanyLogoText113(
                      SkoLanguageController.tr('個人情報'),
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 12),
                    const PersonalDetailsPage(embedded: true),
                  ],
                ),
              ),
            ),
            if (!_loading && _error == null) ...[
              if (_personnelError != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: CompanyLogoText113(
                    _personnelError!,
                    key: const Key('profile-company-unavailable'),
                  ),
                ),
              const SizedBox(height: 16),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      CompanyLogoText113(
                        SkoLanguageController.tr('社員個人情報'),
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      for (final detail in [
                        ('社員番号', _employeeNumber),
                        ('所属', _department),
                        ('入社日', _hireDate.replaceAll('-', '/')),
                      ])
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          dense: true,
                          title: CompanyLogoText113(
                            SkoLanguageController.tr(detail.$1),
                          ),
                          subtitle: CompanyLogoText113(
                            detail.$2.isEmpty
                                ? SkoLanguageController.tr("未登録")
                                : detail.$2,
                          ),
                        ),
                      ExpansionTile(
                        tilePadding: EdgeInsets.zero,
                        initiallyExpanded: false,
                        title: CompanyLogoText113(
                          SkoLanguageController.tr('説明'),
                        ),
                        children: [
                          CompanyLogoText113(
                            SkoLanguageController.tr(
                              "社員番号・所属・入社日は社員データに登録された情報です。変更は社員データから行います。",
                            ),
                          ),
                          const SizedBox(height: 6),
                          CompanyLogoText113(
                            SkoLanguageController.tr(
                              "未登録は直接保存できます。登録済み情報の変更は1〜3名で登録した承認者の承認後に反映されます。",
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      TextField(
                        controller: _personnelName,
                        enabled: !_saving,
                        decoration: InputDecoration(
                          labelText: SkoLanguageController.tr('名前'),
                        ),
                      ),
                      const SizedBox(height: 10),
                      DropdownButtonFormField<String>(
                        initialValue: _bloodType.isEmpty ? null : _bloodType,
                        decoration: InputDecoration(
                          labelText: SkoLanguageController.tr('血液型'),
                        ),
                        items: [
                          DropdownMenuItem(
                            value: 'A',
                            child: CompanyLogoText113(
                              SkoLanguageController.tr("A型"),
                            ),
                          ),
                          DropdownMenuItem(
                            value: 'B',
                            child: CompanyLogoText113(
                              SkoLanguageController.tr("B型"),
                            ),
                          ),
                          DropdownMenuItem(
                            value: 'O',
                            child: CompanyLogoText113(
                              SkoLanguageController.tr("O型"),
                            ),
                          ),
                          DropdownMenuItem(
                            value: 'AB',
                            child: CompanyLogoText113(
                              SkoLanguageController.tr("AB型"),
                            ),
                          ),
                          DropdownMenuItem(
                            value: '不明',
                            child: CompanyLogoText113(
                              SkoLanguageController.tr("不明"),
                            ),
                          ),
                        ],
                        onChanged: _saving
                            ? null
                            : (value) =>
                                  setState(() => _bloodType = value ?? ''),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: _personnelRole,
                        enabled: !_saving,
                        decoration: InputDecoration(
                          labelText: SkoLanguageController.tr('職種'),
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: _personnelPhone,
                        enabled: !_saving,
                        keyboardType: TextInputType.phone,
                        decoration: InputDecoration(
                          labelText: SkoLanguageController.tr('社員台帳の電話番号'),
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: _personnelAddress,
                        enabled: !_saving,
                        decoration: InputDecoration(
                          labelText: SkoLanguageController.tr('住所'),
                          suffixIcon: IconButton(
                            tooltip: SkoLanguageController.isEnglish
                                ? 'Open in Google Maps'
                                : SkoLanguageController.tr("Googleマップで開く"),
                            onPressed: _personnelAddress.text.trim().isEmpty
                                ? null
                                : () => _openGoogleMap(_personnelAddress.text),
                            icon: const Icon(Icons.map_outlined),
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      CompanyLogoText113(
                        SkoLanguageController.tr('緊急連絡先'),
                        style: TextStyle(fontWeight: FontWeight.w900),
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        controller: _emergencyName,
                        enabled: !_saving,
                        decoration: InputDecoration(
                          labelText: SkoLanguageController.tr('氏名'),
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: _emergencyRelation,
                        enabled: !_saving,
                        decoration: InputDecoration(
                          labelText: SkoLanguageController.tr('続柄'),
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: _emergencyPhone,
                        enabled: !_saving,
                        keyboardType: TextInputType.phone,
                        decoration: InputDecoration(
                          labelText: SkoLanguageController.tr('電話番号'),
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: _emergencyAddress,
                        enabled: !_saving,
                        decoration: InputDecoration(
                          labelText: SkoLanguageController.tr('住所'),
                          suffixIcon: IconButton(
                            tooltip: SkoLanguageController.tr("Googleマップで開く"),
                            onPressed: _emergencyAddress.text.trim().isEmpty
                                ? null
                                : () => _openGoogleMap(_emergencyAddress.text),
                            icon: const Icon(Icons.map_outlined),
                          ),
                        ),
                      ),
                      const SizedBox(height: 18),
                      CompanyLogoText113(
                        SkoLanguageController.tr('家族・扶養情報'),
                        style: TextStyle(fontWeight: FontWeight.w900),
                      ),
                      const SizedBox(height: 6),
                      CompanyLogoText113(
                        SkoLanguageController.tr(
                          "社員一覧には表示しません。社会保険等の本人手続きで使う個別情報です。",
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: _familyComposition,
                        enabled: !_saving,
                        decoration: InputDecoration(
                          labelText: SkoLanguageController.tr('家族構成'),
                        ),
                      ),
                      const SizedBox(height: 10),
                      for (var i = 0; i < _familyMembers.length; i++)
                        _profileFamilyMemberCard(i),
                      OutlinedButton.icon(
                        onPressed: _saving
                            ? null
                            : () => setState(
                                () =>
                                    _familyMembers.add(EditableFamilyMember()),
                              ),
                        icon: const Icon(Icons.person_add_alt_1_outlined),
                        label: CompanyLogoText113(
                          SkoLanguageController.isEnglish
                              ? 'Add spouse, child, or dependent'
                              : SkoLanguageController.tr("配偶者・子供・扶養家族を追加"),
                        ),
                      ),
                      const SizedBox(height: 14),
                      FilledButton.icon(
                        onPressed: _saving ? null : _savePersonnel,
                        icon: const Icon(Icons.badge_outlined),
                        label: CompanyLogoText113(
                          SkoLanguageController.tr('社員個人情報を保存'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Card(
                child: Column(
                  children: [
                    ListTile(
                      leading: const CircleAvatar(
                        child: Icon(Icons.badge_outlined),
                      ),
                      title: CompanyLogoText113(
                        SkoLanguageController.tr("資格"),
                        style: TextStyle(fontWeight: FontWeight.w900),
                      ),
                      subtitle: CompanyLogoText113(
                        SkoLanguageController.tr("自分の資格一覧・資格登録"),
                      ),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) =>
                              const OwnQualificationRegistrationPage(),
                        ),
                      ),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const CircleAvatar(
                        child: Icon(Icons.description_outlined),
                      ),
                      title: CompanyLogoText113(
                        SkoLanguageController.tr("書類"),
                        style: TextStyle(fontWeight: FontWeight.w900),
                      ),
                      subtitle: CompanyLogoText113(
                        SkoLanguageController.tr("自分の登録済み書類・書類登録"),
                      ),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const OwnDocumentRegistrationPage(),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Card(
                color: Theme.of(context).colorScheme.primaryContainer,
                child: ListTile(
                  leading: const CircleAvatar(
                    child: Icon(Icons.menu_book_outlined),
                  ),
                  title: CompanyLogoText113(
                    SkoLanguageController.tr("使い方・説明書"),
                    style: TextStyle(fontWeight: FontWeight.w900),
                  ),
                  subtitle: CompanyLogoText113(
                    SkoLanguageController.trParams(
                      "{value0}用説明書とSKOパンフレットを閲覧・印刷できます",
                      {"value0": ManualContent.roleLabel(widget.role)},
                    ),
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => ManualLibraryPage(role: widget.role),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Card(
                child: ListTile(
                  leading: const Icon(Icons.person_remove_outlined),
                  title: CompanyLogoText113(
                    SkoLanguageController.tr('アカウント削除の案内'),
                  ),
                  subtitle: CompanyLogoText113(
                    SkoLanguageController.tr('受付状況と業務記録の保護について'),
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const AccountDeletionPage(),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: _saving ? null : _save,
                icon: const Icon(Icons.save_outlined),
                label: CompanyLogoText113(
                  SkoLanguageController.isEnglish
                      ? (_saving ? 'Saving...' : 'Save Profile')
                      : (_saving
                            ? SkoLanguageController.tr("保存中...")
                            : SkoLanguageController.tr("プロフィールを保存")),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
