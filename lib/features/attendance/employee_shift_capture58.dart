import 'package:flutter/material.dart';

/// A display choice only. Capture/storage/source/roster authority stays on server.
enum EmployeeShiftKind58 { day, night }

class EmployeeShiftCaptureCapability58 {
  const EmployeeShiftCaptureCapability58({
    required this.companyId,
    required this.nightCapture,
  });
  final String companyId;
  final bool nightCapture;

  factory EmployeeShiftCaptureCapability58.parse(
    Object? data,
    String companyId,
  ) {
    if (data is! Map ||
        data['schema'] != 1 ||
        data['company_id'] != companyId ||
        data['night_verification_mode'] != 'location_photo' ||
        data['max_occurrence'] != 1 ||
        data['night_capture'] is! bool) {
      throw StateError('勤務区分の設定を確認できません / Shift settings unavailable');
    }
    return EmployeeShiftCaptureCapability58(
      companyId: companyId,
      nightCapture: data['night_capture'] == true,
    );
  }

  Map<String, Object> clockInMetadata(
    EmployeeShiftKind58 kind, {
    required String verificationMode,
    required bool hasOpenShift,
  }) {
    if (kind == EmployeeShiftKind58.night &&
        (!nightCapture ||
            verificationMode != 'location_photo' ||
            hasOpenShift)) {
      throw StateError(
        '日勤を退勤後、位置情報＋写真で夜勤を開始してください / '
        'Finish the current shift, then start night work with location and photo',
      );
    }
    return {'work_category': kind.name, 'shift_occurrence': 1};
  }
}

/// The employee capture page consumes this only after a verified capability.
/// Changing to night requests explicit photo capture; it never schedules GPS auto.
class EmployeeShiftChoice58 extends StatelessWidget {
  const EmployeeShiftChoice58({
    super.key,
    required this.capability,
    required this.value,
    required this.onChanged,
    this.enabled = true,
    this.english = false,
  });
  final EmployeeShiftCaptureCapability58 capability;
  final EmployeeShiftKind58 value;
  final ValueChanged<EmployeeShiftKind58> onChanged;
  final bool enabled;
  final bool english;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      SegmentedButton<EmployeeShiftKind58>(
        segments: [
          ButtonSegment(
            value: EmployeeShiftKind58.day,
            icon: const Icon(Icons.wb_sunny_outlined),
            label: Text(english ? 'Day shift' : '日勤'),
          ),
          ButtonSegment(
            value: EmployeeShiftKind58.night,
            enabled: capability.nightCapture,
            icon: const Icon(Icons.nightlight_outlined),
            label: Text(english ? 'Night shift' : '夜勤'),
          ),
        ],
        selected: {value},
        onSelectionChanged: enabled
            ? (selection) => onChanged(selection.single)
            : null,
      ),
      if (value == EmployeeShiftKind58.night)
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Text(
            english
                ? 'The work date is the date you start. Use location and photo; '
                      'the following morning’s checkout stays with this shift.'
                : '出勤した日を勤務日として、位置情報＋写真で登録します。翌朝の退勤もこの夜勤に紐づきます。',
          ),
        ),
    ],
  );
}
