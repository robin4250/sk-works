import 'dart:convert';
import 'package:crypto/crypto.dart';

/// Public business contacts explicitly entered in Company data; never personal profile data.
class CompanyDocumentContact {
  const CompanyDocumentContact({required this.label, required this.value});
  final String label;
  final String value;
  String get displayLine => '$label　$value';
  Map<String, String> toJson() => {'label': label, 'value': value};

  static Match? _contactNoteSection(String notes) {
    final pattern = RegExp(
      r'(?:^|\n\n)【発行会社の連絡先 #([a-f0-9]{64})】\n([\s\S]*)\n【連絡先ここまで】$',
    );
    final headers = RegExp(r'(?:^|\n\n)【発行会社の連絡先 #[a-f0-9]{64}】\n');
    for (final header in headers.allMatches(notes)) {
      final match = pattern.matchAsPrefix(notes, header.start);
      if (match == null) continue;
      final content = match.group(2)!;
      if (sha256.convert(utf8.encode(content)).toString() != match.group(1)) {
        continue;
      }
      try {
        final parsed = parse(jsonDecode(content));
        if (parsed.isNotEmpty &&
            jsonEncode(parsed.map((e) => e.toJson()).toList()) == content) {
          return match;
        }
      } on FormatException {
        continue;
      }
    }
    return null;
  }

  static String notesWithContacts(
    String notes,
    List<CompanyDocumentContact> contacts,
  ) {
    final section = _contactNoteSection(notes);
    final original = section == null
        ? notes
        : notes.substring(0, section.start);
    final canonical = parse(contacts.map((e) => e.toJson()).toList());
    if (canonical.isEmpty) return original;
    final content = jsonEncode(canonical.map((e) => e.toJson()).toList());
    final hash = sha256.convert(utf8.encode(content));
    return [
      if (original.isNotEmpty) original,
      '【発行会社の連絡先 #$hash】\n$content\n【連絡先ここまで】',
    ].join('\n\n');
  }

  static String displayedNotes(String notes) {
    final section = _contactNoteSection(notes);
    if (section == null) return notes;
    return [
      if (section.start > 0) notes.substring(0, section.start),
      '【発行会社の連絡先】\n${parse(jsonDecode(section.group(2)!)).map((e) => e.displayLine).join('\n')}',
    ].join('\n\n');
  }

  static List<CompanyDocumentContact> forDocument({
    required Map snapshot,
    required bool draft,
    Object? current,
  }) => parse(
    snapshot.containsKey('company_document_contacts')
        ? snapshot['company_document_contacts']
        : draft
        ? current
        : null,
  );

  static List<CompanyDocumentContact> parse(Object? raw) {
    if (raw == null) return const [];
    if (raw is! List || raw.length > 2) {
      throw const FormatException('会社の自由連絡先は2件までです。');
    }
    final result = <CompanyDocumentContact>[];
    for (final item in raw) {
      if (item is! Map ||
          item.length != 2 ||
          item['label'] is! String ||
          item['value'] is! String) {
        throw const FormatException('会社の自由連絡先を確認してください。');
      }
      final label = (item['label'] as String).trim(),
          value = (item['value'] as String).trim();
      if (label.isEmpty && value.isEmpty) continue;
      if (label.isEmpty ||
          value.isEmpty ||
          label.runes.length > 24 ||
          value.runes.length > 160 ||
          RegExp(r'[\x00-\x1f\x7f]').hasMatch('$label$value')) {
        throw const FormatException('連絡先の項目名と内容を入力してください（項目名24文字・内容160文字まで）。');
      }
      result.add(CompanyDocumentContact(label: label, value: value));
    }
    return List.unmodifiable(result);
  }
}
