import 'basis_template_contract89.dart';

abstract interface class BasisTemplateGateway89 {
  String get companyId;
  bool currentForTemplate(TemplateWorkspace89 value);
  bool currentForTemplatePreview(TemplatePreview89 value);
  Future<TemplateWorkspace89> loadTemplate(String month);
  Future<TemplateSaveReceipt89> saveTemplate(
    TemplateWorkspace89 current, {
    required bool enabled,
    required List<String> catalogIds,
    required List<String> excludedWorkerIds,
  });
  Future<TemplatePreview89> previewTemplate(
    List<String> months,
    List<String> workerIds,
  );
  Future<TemplateApplyReceipt89> applyTemplate(TemplatePreview89 preview);
}
