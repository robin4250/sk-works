import 'dart:typed_data';
import 'dart:ui';

/// Positions are unrotated PDF points, never screen pixels or zoom values.
class DocumentPage87 {
  const DocumentPage87(this.width, this.height, this.png);
  final double width, height;
  final Uint8List png;
}

class DocumentElement87 {
  const DocumentElement87({
    required this.id,
    required this.page,
    required this.kind,
    required this.x,
    required this.y,
    required this.width,
    required this.height,
    this.text = '',
    this.fontSize = 12,
    this.rotation = 0,
    this.textAlign = 'left',
    this.field,
    this.assetId,
  });
  final String id, kind, text, textAlign;
  final int page;
  final double x, y, width, height, fontSize, rotation;
  final String? field, assetId;

  /// Keep stored dates in ISO form; the consent hire-date displays use Reiwa.
  String get displayText {
    if (text.isNotEmpty &&
        field == 'worker.name' &&
        const {
          'required-employment35-worker-name',
          'required-employmentStandard-worker-name',
        }.contains(id)) {
      return '$text　殿';
    }
    if (text.isNotEmpty &&
        (id.startsWith('original02-company-') ||
            id.startsWith('original03-company-') ||
            id.startsWith('original06-company-') ||
            id.startsWith('original08-company-')) &&
        field == 'company.representative_name') {
      return '$text　殿';
    }
    if (text.isNotEmpty &&
        id.startsWith('original05-company-') &&
        field == 'company.representative_name') {
      return '$text　様';
    }
    if (text.isNotEmpty &&
        (id.startsWith('original07-company-') ||
            id.startsWith('original09-company-'))) {
      if (field == 'company.postal_code') {
        final digits = text.replaceAll(RegExp(r'[〒\s-]'), '');
        return RegExp(r'^\d{7}$').hasMatch(digits)
            ? '〒${digits.substring(0, 3)}-${digits.substring(3)}'
            : (text.startsWith('〒') ? text : '〒$text');
      }
      if (field == 'company.address') return text.replaceAll('-', '−');
    }
    if (text.isNotEmpty &&
        (id.startsWith('employment35-company-') ||
            id.startsWith('employmentStandard-company-'))) {
      if (field == 'company.postal_code') return '〒 $text';
      if (field == 'company.phone') return 'TEL $text';
      if (field == 'company.representative_name') {
        return id.endsWith('representative-bottom')
            ? '代表者名　　$text'
            : '代表者名　$text';
      }
    }
    if (field != 'worker.hire_date') {
      return text;
    }
    final match = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(text);
    if (match == null) return text;
    final year = int.parse(match[1]!);
    final month = int.parse(match[2]!);
    final day = int.parse(match[3]!);
    final date = DateTime.tryParse(text);
    if (date == null ||
        date.year != year ||
        date.month != month ||
        date.day != day ||
        date.isBefore(DateTime(2019, 5, 1))) {
      return text;
    }
    var displayDate = date;
    if (id == 'original08-employment_end_month') {
      // Inclusive six-month term: Nov 1 through Apr 30. If the target
      // month has no matching day, include its final day.
      final last = DateTime.utc(year, month + 7, 0);
      final boundary = day <= last.day
          ? DateTime.utc(year, month + 6, day)
          : DateTime.utc(year, month + 7, 1);
      displayDate = boundary.subtract(const Duration(days: 1));
    }
    final displayYear = displayDate.year;
    final eraMonth =
        '令和${displayYear == 2019 ? '元' : displayYear - 2018}年${displayDate.month}月';
    return id == 'original06-transfer_start_month'
        ? '$eraMonth分の賃金支払いから'
        : '$eraMonth${displayDate.day}日';
  }

  DocumentElement87 copy({
    double? x,
    double? y,
    double? width,
    double? height,
    String? text,
    double? fontSize,
    double? rotation,
    String? field,
    String? textAlign,
  }) => DocumentElement87(
    id: id,
    page: page,
    kind: kind,
    x: x ?? this.x,
    y: y ?? this.y,
    width: width ?? this.width,
    height: height ?? this.height,
    text: text ?? this.text,
    fontSize: fontSize ?? this.fontSize,
    rotation: rotation ?? this.rotation,
    textAlign: textAlign ?? this.textAlign,
    field: field ?? this.field,
    assetId: assetId,
  );
  Map<String, dynamic> toJson() => {
    'id': id,
    'page': page,
    'kind': kind,
    'x': x,
    'y': y,
    'width': width,
    'height': height,
    'text': text,
    'font_size': fontSize,
    'rotation': rotation,
    if (textAlign != 'left') 'text_align': textAlign,
    if (field != null) 'field': field,
    if (assetId != null) 'asset_id': assetId,
  };
  static DocumentElement87 parse(Map<String, dynamic> j) {
    double n(String k) => (j[k] as num).toDouble();
    if (j['text_align'] != null && j['text_align'] is! String) {
      throw const FormatException('Invalid text alignment');
    }
    final e = DocumentElement87(
      id: j['id'] as String,
      page: j['page'] as int,
      kind: j['kind'] as String,
      x: n('x'),
      y: n('y'),
      width: n('width'),
      height: n('height'),
      text: j['text'] as String? ?? '',
      fontSize: n('font_size'),
      rotation: n('rotation'),
      textAlign: j['text_align'] as String? ?? 'left',
      field: j['field'] as String?,
      assetId: j['asset_id'] as String?,
    );
    if (!{'left', 'right', 'center'}.contains(e.textAlign) ||
        !{'text', 'stamp'}.contains(e.kind) ||
        e.page < 0 ||
        [
          e.x,
          e.y,
          e.width,
          e.height,
          e.fontSize,
          e.rotation,
        ].any((v) => !v.isFinite) ||
        e.x < 0 ||
        e.y < 0 ||
        e.width <= 0 ||
        e.height <= 0 ||
        e.fontSize <= 0 ||
        e.text.length > 4000) {
      throw const FormatException('Invalid document layout');
    }
    return e;
  }

  TextAlign get uiTextAlign => switch (textAlign) {
    'left' => TextAlign.left,
    'right' => TextAlign.right,
    'center' => TextAlign.center,
    _ => throw StateError('Invalid text alignment'),
  };

  DocumentElement87 move(Offset delta, Size paper) => copy(
    x: (x + delta.dx).clamp(0, (paper.width - width).clamp(0, paper.width)),
    y: (y + delta.dy).clamp(0, (paper.height - height).clamp(0, paper.height)),
  );

  /// Resize a stamp about its opposite corner, keeping its original aspect.
  DocumentElement87 resizeStamp(
    Offset delta,
    Size paper, {
    required bool left,
    required bool top,
  }) {
    if (kind != 'stamp' || !delta.dx.isFinite || !delta.dy.isFinite) {
      return this;
    }
    final anchorX = left ? x + width : x;
    final anchorY = top ? y + height : y;
    final availableW = left ? anchorX : paper.width - anchorX;
    final availableH = top ? anchorY : paper.height - anchorY;
    final maxScale = (availableW / width) < (availableH / height)
        ? availableW / width
        : availableH / height;
    if (maxScale <= 0) return this;
    final minScale = (12 / width) > (12 / height) ? 12 / width : 12 / height;
    final scale =
        (1 +
                ((left ? -delta.dx : delta.dx) * width +
                        (top ? -delta.dy : delta.dy) * height) /
                    (width * width + height * height))
            .clamp(minScale.clamp(0, maxScale), maxScale);
    final w = width * scale, h = height * scale;
    return copy(
      x: left ? anchorX - w : x,
      y: top ? anchorY - h : y,
      width: w,
      height: h,
    );
  }
}
