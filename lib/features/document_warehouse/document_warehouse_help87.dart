import '../../international/language_controller.dart';

String warehouseText87(String ja, String en) =>
    SkoLanguageController.isEnglish ? en : ja;

/// The warehouse is independent of the released monetary-document archive.
class DocumentWarehouseHelp87 {
  static String get title => SkoLanguageController.isEnglish
      ? 'Private document templates and employee documents'
      : '非公開のひな型・従業員書類';
  static String get body => SkoLanguageController.isEnglish
      ? 'Add a PDF template, select an employee, enter authorized information and review it, then save privately. Share a saved version with the named employee only through an explicit share action. Blank or partially completed fields can be saved, reopened, reviewed as PDF and printed for handwriting. Cleared values stay blank; entered invalid values must be corrected. Use Change company information to edit the company name, address, representative, phone, fax and postal code printed in this document, without updating company data. Printing uses the current document contents. This does not confirm an order or approve a business transaction. Text and stamp positions use paper points, independently of pinch zoom. Replacing a template creates a new version and never changes existing employee documents. Trash is restorable. Orders and acknowledgements remain in their existing lists. Template access does not grant access to payroll or every employee draft. A session, company or permission change clears open document data; reopen to verify current access. Register and choose stamps in Warehouse stamps. Open Level / background from a stamp menu to compare Before / crop area with After adjustment side by side or vertically. Use the blue line to judge the angle and the checkerboard to check transparency. Release the angle slider to update the preview. Save with Replace with adjusted PNG. A star pins a favorite first on this device. Rename and remove stamps from their menu; restore removed stamps from the removed-stamps button. Existing documents keep their original stamp.'
      : 'PDFひな型を追加→従業員を選択→許可された登録情報を入力・確認→非公開で保存します。対象本人への共有は保存した版を明示的に選びます。空欄・入力途中でも保存、再表示、PDF確認、印刷ができ、印刷後に直筆で記入できます。消した初期値は空欄のまま保持します。入力済みの形式違反は修正してください。「会社情報を変更」でこの書類内の会社名・住所・氏名／代表者名・電話番号・FAX・郵便番号を変更できます。会社データは変更しません。印刷は現在の入力内容を使い、発注確定・承認などは行いません。文字・印鑑の位置は用紙座標で保持し、ピンチ倍率で変わりません。差し替えは新しい版となり、過去の従業員書類を変更しません。ゴミ箱から復元できます。既存の注文書・請書は元の一覧に残ります。倉庫権限だけで給与や全員の下書きは開けません。ログイン・会社・権限の変更時は表示データを破棄し、開き直して確認します。 印鑑は「倉庫の印鑑」から登録・選択します。各印鑑のメニューから「水平・背景調整」を開くと、元画像と調整後を左右または上下で比較できます。青線を目安に角度を調整し、透明部分は市松模様で確認します。角度の操作を終えるとプレビューが更新されます。「調整したPNGに入れ替える」で保存します。☆はこの端末の先頭固定です。名前変更と削除は印鑑のメニューから、復元は右上の削除済みの印鑑から操作できます。過去の書類の印影は変更しません。';
}
