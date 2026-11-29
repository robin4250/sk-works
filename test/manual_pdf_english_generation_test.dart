import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:sk_works/features/help/manual_content.dart';
import 'package:sk_works/features/help/manual_pdf_service.dart';
import 'package:sk_works/features/help/manual_version.dart';
import 'package:sk_works/international/language_controller.dart';
import 'package:sk_works/international/language_pack_registry.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final fontPath = Platform.environment['SKO_PDF_FONT_PATH'];
  final hasFont = fontPath != null && File(fontPath).existsSync();

  test(
    'English manuals retain every translated section and valid A4 links',
    () async {
      final original = SkoLanguageController.pack.value;
      addTearDown(() => SkoLanguageController.pack.value = original);
      SkoLanguageController.pack.value = LanguagePackRegistry.resolve('en');
      final font = pw.Font.ttf(
        ByteData.sublistView(await File(fontPath!).readAsBytes()),
      );
      final output =
          Platform.environment['SKO_PDF_OUTPUT_DIR'] ??
          (await Directory.systemTemp.createTemp('sko-english-manuals-')).path;
      await Directory(output).create(recursive: true);
      final cases = <String, ManualRole?>{
        'general': ManualRole.general,
        'viewer': ManualRole.viewer,
        'sub_admin': ManualRole.subAdmin,
        'admin': ManualRole.admin,
        'pamphlet': null,
      };
      String normalize(String value) => value.replaceAll(RegExp(r'\s+'), '');
      for (final entry in cases.entries) {
        final sections = entry.value == null
            ? ManualContent.pamphlet
            : ManualContent.forRole(entry.value!);
        final bytes = entry.value == null
            ? await ManualPdfService.buildPamphlet(
                regularFont: font,
                boldFont: font,
              )
            : await ManualPdfService.buildRoleManual(
                entry.value!,
                regularFont: font,
                boldFont: font,
              );
        final file = File('$output/manual_english_${entry.key}.pdf');
        await file.writeAsBytes(bytes);
        final result = await Process.run('python', [
          '-c',
          r'''
import fitz,json,sys
pdf=fitz.open(sys.argv[1])
print(json.dumps([{'width':p.rect.width,'height':p.rect.height,'text':p.get_text(),'targets':[x.get('page',-1) for x in p.get_links()],'spans':[{'text':s['text'],'bbox':s['bbox']} for b in p.get_text('dict')['blocks'] for l in b.get('lines',[]) for s in l['spans']]} for p in pdf]))
''',
          file.path,
        ]);
        expect(result.exitCode, 0, reason: result.stderr.toString());
        final pages = (jsonDecode(result.stdout.toString()) as List<dynamic>)
            .cast<Map<String, dynamic>>();
        final allText = normalize(pages.map((page) => page['text']).join(' '));
        // A paragraph may continue on the next A4 page. Strip only the exact
        // known running title/footer for narrative comparison; keep allText
        // intact for language/metadata checks and retain every body character.
        final runningTitle = entry.value == null
            ? SkoLanguageController.tr('SKO ベータ版パンフレット')
            : SkoLanguageController.trParams('SKO {role}用説明書', {
                'role': SkoLanguageController.tr(
                  ManualContent.roleLabel(entry.value!),
                ),
              });
        final footer = SkoLanguageController.trParams(
          'SKO v{version} / ベータ版 / {date}',
          {
            'version': ManualVersion.appVersion,
            'date': ManualVersion.revisionDate,
          },
        );
        final narrative = allText
            .replaceAll(normalize(runningTitle), '')
            .replaceAll(
              RegExp('${RegExp.escape(normalize(footer))}\\d+/\\d+'),
              '',
            );
        expect(allText, contains('SKO'));
        expect(allText, contains('Beta'));
        expect(
          RegExp(r'[ぁ-んァ-ヶ一-龠]').hasMatch(allText),
          isFalse,
          reason: '${entry.key} contains untranslated manual text',
        );
        for (final section in sections) {
          for (final source in [
            section.title,
            section.summary,
            section.buttonLabel,
            section.support,
            ...section.steps,
          ]) {
            final translated = SkoLanguageController.tr(source);
            expect(
              narrative,
              contains(normalize(translated)),
              reason: '${entry.key} omitted translated content: $source',
            );
          }
        }
        expect(
          pages.fold<int>(
            0,
            (sum, page) => sum + (page['targets'] as List<dynamic>).length,
          ),
          greaterThanOrEqualTo(sections.length * 2),
        );
        for (final page in pages) {
          expect(page['width'] as num, closeTo(595.2756, .02));
          expect(page['height'] as num, closeTo(841.8898, .02));
          for (final target in (page['targets'] as List<dynamic>).cast<int>()) {
            expect(target, inInclusiveRange(0, pages.length - 1));
          }
          for (final span
              in (page['spans'] as List<dynamic>)
                  .cast<Map<String, dynamic>>()) {
            final box = (span['bbox'] as List<dynamic>).cast<num>();
            expect(box[0], greaterThanOrEqualTo(35));
            expect(box[1], greaterThanOrEqualTo(35));
            expect(box[2], lessThanOrEqualTo(560.3));
            expect(
              box[3],
              lessThanOrEqualTo(806.9),
              reason: '${entry.key} text outside A4 margins: ${span['text']}',
            );
          }
        }
      }
      expect(
        ManualPdfService.fileNameForRole(ManualRole.general),
        'SKO_Beta_Standard_user_Manual.pdf',
      );
      expect(ManualPdfService.pamphletFileName, 'SKO_Beta_Brochure.pdf');
      expect(
        ManualPdfService.fileNameForChapter(ManualContent.general.first),
        isNot(contains('ベータ版')),
      );
    },
    skip: !hasFont
        ? 'Set SKO_PDF_FONT_PATH to a local TTF for PDF rendering.'
        : false,
  );
}
