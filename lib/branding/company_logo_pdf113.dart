import 'package:pdf/widgets.dart' as pw;

import 'company_logo113.dart';

/// Display-only corporate mark. Other names use the original PDF text widget.
class CompanyLogoPdf113 {
  static final _images = Expando<Map<String,pw.MemoryImage>>();
  static double extraWidth(String value, double fontSize) =>
      (CompanyLogo113.applies(value) ? CompanyLogo113.pattern(value).allMatches(value).length : 0) * fontSize * 1.25;

  static pw.Widget text(String value, {
    pw.TextStyle? style, pw.TextAlign? textAlign, pw.TextDirection? textDirection,
    bool? softWrap, bool tightBounds = false, double textScaleFactor = 1,
    int? maxLines, pw.TextOverflow? overflow, pw.Hyphenation? hyphenation,
    pw.LineSplitter? lineSplitter,
  }) {
    final logos = CompanyLogo113.matching(value).toList(growable: false);
    if (logos.isEmpty) {
      return pw.Text(value, style: style, textAlign: textAlign,
        textDirection: textDirection, softWrap: softWrap, tightBounds: tightBounds,
        textScaleFactor: textScaleFactor, maxLines: maxLines, overflow: overflow,
        hyphenation: hyphenation, lineSplitter: lineSplitter);
    }
    return pw.LayoutBuilder(builder: (context, constraints) {
      final size = style?.fontSize ?? pw.Theme.of(context).defaultTextStyle.fontSize ?? 12;
      final images = _images[context.document] ??= <String,pw.MemoryImage>{};
      final children = <pw.InlineSpan>[];
      var start = 0;
      for (final match in RegExp(logos.map((e) => RegExp.escape(e.name)).join('|')).allMatches(value)) {
        if (match.start > start) children.add(pw.TextSpan(text: value.substring(start, match.start)));
        final logo = logos.firstWhere((e) => e.name == match.group(0));
        final image = images[logo.companyId] ??= pw.MemoryImage(logo.bytes!);
        children.add(pw.WidgetSpan(
          child: pw.Padding(padding: pw.EdgeInsets.only(right: size * .25),
            child: pw.Image(image, width: size, height: size)),
        ));
        children.add(pw.TextSpan(text: match.group(0)));
        start = match.end;
      }
      if (start < value.length) children.add(pw.TextSpan(text: value.substring(start)));
      return pw.RichText(text: pw.TextSpan(style: style, children: children),
        textAlign: textAlign, textDirection: textDirection, softWrap: softWrap,
        tightBounds: tightBounds, textScaleFactor: textScaleFactor, maxLines: maxLines,
        overflow: overflow ?? pw.TextOverflow.visible, hyphenation: hyphenation,
        lineSplitter: lineSplitter);
    });
  }
}
