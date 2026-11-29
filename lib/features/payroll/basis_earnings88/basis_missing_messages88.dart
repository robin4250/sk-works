import '../../../international/language_controller.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

String basisMissingMessage88(String code) {
  final en = SkoLanguageController.isEnglish;
  return switch (code) {
    'basis_day_hours_missing' =>
      en
          ? 'Register scheduled daily hours in Conversion conditions.'
          : '「換算条件」で1日の所定労働時間を登録してください。',
    'basis_month_average_hours_missing' =>
      en
          ? 'Register annual-average monthly scheduled hours in Conversion conditions.'
          : '「換算条件」で月額を時間換算する年平均の月所定労働時間を登録してください。',
    'basis_month_calendar_year_mismatch' =>
      en
          ? 'Check the scheduled-hours year in Conversion conditions.'
          : '「換算条件」で所定時間の対象年を確認してください。',
    'basis_hour_quantity_source_missing' ||
    'basis_hour_coverage_missing' ||
    'basis_hour_coverage_source_mismatch' =>
      en
          ? 'Check the ordinary-hours source and paid leave / night coverage in Conversion conditions.'
          : '「換算条件」で通常支給時間の数量元と、有給・夜勤を含む範囲を確認してください。',
    'basis_night_shift_hours_missing' || 'basis_month_night_coverage_missing' =>
      en
          ? 'Register scheduled night hours and whether they are already paid in Conversion conditions.'
          : '「換算条件」で夜勤の所定時間と支給済み範囲を登録してください。',
    'basis_hour_coverage_insufficient' =>
      en
          ? 'Ordinary paid hours do not cover the declared night-work and paid-leave hours. Verify the hours and coverage.'
          : '通常支給時間に夜勤・有給の対象時間が足りません。時間数と対象範囲を確認してください。',
    'basis_hour_coverage_mismatch' =>
      en
          ? 'Recorded night-work hours differ from the configured shift hours. Verify attendance and scheduled night-shift hours in Conversion conditions.'
          : '記録済みの夜勤時間と設定した勤務時間が一致しません。勤怠の夜勤時間と「換算条件」の夜勤所定時間を確認してください。',
    'basis_future_origin_missing' =>
      en
          ? 'A later work month does not contain this item. Review the saved conditions for each work month; items are not copied automatically.'
          : '後の勤務月の設定に、この項目がありません。勤務月ごとの設定を確認してください。自動コピーは行いません。',
    'basis_trade_source_unsupported' =>
      en
          ? 'This payment source cannot be reclassified here. Keep using its existing allowance statement.'
          : 'この支給元は、ここでの基本給算入に対応していません。既存の手当明細をそのまま利用してください。',
    'basis_target_busy_retry' || 'basis_registry_busy_retry' =>
      en
          ? 'Another update is in progress. Wait briefly, then reload the saved state before trying again.'
          : '別の更新処理が進行中です。少し待ってから保存済みの状態を再読み込みしてください。',
    'basis_regular_hours_incomplete' || 'basis_manual_hours_missing' =>
      en
          ? 'Verify and enter ordinary paid hours for this work month.'
          : '対象月の通常支給時間を確認・入力してください。',
    'basis_catalog_missing' ||
    'basis_catalog_unit_mismatch' ||
    'basis_catalog_inactive' =>
      en
          ? 'Verify the active company item and matching unit in Company item names.'
          : '「会社の項目名」で有効な項目と単位の対応を確認してください。',
    _ =>
      en
          ? 'Review the conditions and quantity for this month; unset values are not zero.'
          : '対象月の換算条件と数量を確認してください。未設定を0として計算しません。',
  };
}

String? basisKnownFailureMessage88(Object error) {
  if (error is! PostgrestException) return null;
  const known = {
    'basis_day_hours_missing',
    'basis_month_average_hours_missing',
    'basis_month_calendar_year_mismatch',
    'basis_hour_quantity_source_missing',
    'basis_hour_coverage_missing',
    'basis_night_shift_hours_missing',
    'basis_month_night_coverage_missing',
    'basis_regular_hours_incomplete',
    'basis_manual_hours_missing',
    'basis_hour_coverage_source_mismatch',
    'basis_catalog_missing',
    'basis_catalog_unit_mismatch',
    'basis_catalog_inactive',
    'basis_hour_coverage_insufficient',
    'basis_hour_coverage_mismatch',
    'basis_trade_source_unsupported',
    'basis_target_busy_retry',
    'basis_registry_busy_retry',
    'basis_future_origin_missing',
  };
  return known.contains(error.message)
      ? basisMissingMessage88(error.message)
      : null;
}
