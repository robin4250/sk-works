import '../../international/language_controller.dart';

String warehouseText87(String ja, String en) =>
    SkoLanguageController.isEnglish ? en : ja;

/// The warehouse is independent of the released monetary-document archive.
class DocumentWarehouseHelp87 {
  static String get title => SkoLanguageController.isEnglish
      ? 'Private document templates and employee documents'
      : '非公開のひな型・従業員書類';
  static String get body => SkoLanguageController.isEnglish
      ? 'Add a PDF template, select an employee, enter authorized information and review it, then save privately. Share a saved version with the named employee only through an explicit share action. Printing uses the saved flattened PDF. Text and stamp positions use paper points, independently of pinch zoom. Replacing a template creates a new version and never changes existing employee documents. Trash is restorable. Orders and acknowledgements remain in their existing lists. Template access does not grant access to payroll or every employee draft. A session, company or permission change clears open document data; reopen to verify current access.'
      : 'PDFひな型を追加→従業員を選択→許可された登録情報を入力・確認→非公開で保存します。対象本人への共有は保存した版を明示的に選びます。印刷は保存済みの完成PDFを使います。文字・印鑑の位置は用紙座標で保持し、ピンチ倍率で変わりません。差し替えは新しい版となり、過去の従業員書類を変更しません。ゴミ箱から復元できます。既存の注文書・請書は元の一覧に残ります。倉庫権限だけで給与や全員の下書きは開けません。ログイン・会社・権限の変更時は表示データを破棄し、開き直して確認します。';
}
