/// Explicit, per-field sharing with approved SKO friends only.
class PersonalProfileField {
  const PersonalProfileField({
    required this.label,
    required this.value,
    this.isPublic = false,
  });
  final String label;
  final String value;
  final bool isPublic;
  Map<String, Object> toJson() => {
    'label': label,
    'value': value,
    'is_public': isPublic,
  };

  static List<PersonalProfileField> parse(
    Object? raw, {
    bool publicProjection = false,
  }) {
    if (raw is! List || raw.length > 3) {
      throw const FormatException('自由項目の形式を確認してください。');
    }
    final result = <PersonalProfileField>[];
    for (final item in raw) {
      if (item is! Map ||
          item['label'] is! String ||
          item['value'] is! String ||
          item.keys.any(
            (key) => ![
              'label',
              'value',
              if (!publicProjection) 'is_public',
            ].contains(key),
          ) ||
          (!publicProjection &&
              item.containsKey('is_public') &&
              item['is_public'] is! bool)) {
        throw const FormatException('自由項目の形式を確認してください。');
      }
      final label = (item['label'] as String).trim();
      final value = (item['value'] as String).trim();
      if (label.isEmpty && value.isEmpty) continue;
      if (label.isEmpty ||
          value.isEmpty ||
          label.runes.length > 24 ||
          value.runes.length > 160 ||
          RegExp(r'[\x00-\x1f\x7f]').hasMatch('$label$value')) {
        throw const FormatException('項目名と内容を入力してください（24文字・160文字まで）。');
      }
      result.add(
        PersonalProfileField(
          label: label,
          value: value,
          isPublic: publicProjection || item['is_public'] == true,
        ),
      );
    }
    return List.unmodifiable(result);
  }
}
