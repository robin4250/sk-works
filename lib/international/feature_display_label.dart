import 'language_controller.dart';

final _cjkFeatureLabel = RegExp(
  r'[\u1100-\u11ff\u3040-\u30ff\u3130-\u318f\u3400-\u9fff\uac00-\ud7af\uf900-\ufaff]',
);

/// Keeps saved names intact while showing an English feature name in English.
String featureDisplayLabel(String savedLabel, {required String defaultLabel}) {
  if (SkoLanguageController.isEnglish &&
      _cjkFeatureLabel.hasMatch(savedLabel)) {
    return SkoLanguageController.tr(defaultLabel);
  }
  return savedLabel.trim().isEmpty
      ? SkoLanguageController.tr(defaultLabel)
      : savedLabel;
}
