import 'package:flutter/material.dart';

import 'company_logo113.dart';

/// Adds the corporate mark only to the exact registered company name.
/// No stored value, copy text, translation, or company identity is changed.
class CompanyLogoText113 extends StatelessWidget {
  const CompanyLogoText113(
    String this.data, {
    super.key, this.style, this.strutStyle, this.textAlign, this.textDirection,
    this.locale, this.softWrap, this.overflow, this.textScaler, this.maxLines,
    this.semanticsLabel, this.semanticsIdentifier, this.textWidthBasis,
    this.textHeightBehavior, this.selectionColor,
  }) : textSpan = null;
  const CompanyLogoText113.rich(
    InlineSpan this.textSpan, {
    super.key, this.style, this.strutStyle, this.textAlign, this.textDirection,
    this.locale, this.softWrap, this.overflow, this.textScaler, this.maxLines,
    this.semanticsLabel, this.semanticsIdentifier, this.textWidthBasis,
    this.textHeightBehavior, this.selectionColor,
  }) : data = null;
  final String? data;
  final InlineSpan? textSpan;
  final TextStyle? style;
  final StrutStyle? strutStyle;
  final TextAlign? textAlign;
  final TextDirection? textDirection;
  final Locale? locale;
  final bool? softWrap;
  final TextOverflow? overflow;
  final TextScaler? textScaler;
  final int? maxLines;
  final String? semanticsLabel, semanticsIdentifier;
  final TextWidthBasis? textWidthBasis;
  final TextHeightBehavior? textHeightBehavior;
  final Color? selectionColor;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<int>(
    valueListenable: CompanyLogo113.changes, builder: (context, _, child) => _build(context));

  Widget _build(BuildContext context) {
    final source = textSpan ?? TextSpan(text: data);
    final plain = data ?? source.toPlainText(includeSemanticsLabels: false);
    final scaler = textScaler ?? MediaQuery.textScalerOf(context);
    final defaultSize = style?.fontSize ?? DefaultTextStyle.of(context).style.fontSize ?? 14;
    InlineSpan decorate(InlineSpan span, double inheritedSize) {
      if (span is! TextSpan) return span;
      final size = span.style?.fontSize ?? inheritedSize;
      final value = span.text ?? '';
      final children = <InlineSpan>[];
      var start = 0;
      for (final match in (CompanyLogo113.applies(value) ? CompanyLogo113.pattern(value).allMatches(value) : <RegExpMatch>[])) {
        if (match.start > start) children.add(TextSpan(text: value.substring(start, match.start)));
        // The original JPEG has a small white margin around its circle.
        final markSize = scaler.scale(size);
        children.add(WidgetSpan(
          alignment: PlaceholderAlignment.middle,
          child: ExcludeSemantics(child: Padding(
            padding: EdgeInsets.only(right: scaler.scale(size) * .25),
            child: Image.memory(CompanyLogo113.entry(match.group(0)!).bytes!, width: markSize, height: markSize,
              cacheWidth: 64, cacheHeight: 64, filterQuality: FilterQuality.medium),
          )),
        ));
        children.add(TextSpan(text: match.group(0)));
        start = match.end;
      }
      if (start < value.length) children.add(TextSpan(text: value.substring(start)));
      if (span.children != null) children.addAll(span.children!.map((s) => decorate(s, size)));
      return TextSpan(style: span.style, children: children, recognizer: span.recognizer,
        mouseCursor: span.mouseCursor, onEnter: span.onEnter, onExit: span.onExit,
        semanticsLabel: span.semanticsLabel, locale: span.locale, spellOut: span.spellOut);
    }
    final branded = CompanyLogo113.applies(plain);
    return Text.rich(branded ? decorate(source, defaultSize) : source,
      style: style, strutStyle: strutStyle, textAlign: textAlign,
      textDirection: textDirection, locale: locale, softWrap: softWrap,
      overflow: overflow, textScaler: textScaler, maxLines: maxLines,
      semanticsLabel: semanticsLabel ?? (branded ? plain : null),
      semanticsIdentifier: semanticsIdentifier, textWidthBasis: textWidthBasis,
      textHeightBehavior: textHeightBehavior, selectionColor: selectionColor);
  }
}
