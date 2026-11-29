/// This marker selects a display/approval route, never grants approval rights.
/// The server binds the actual request to its private operation record.
class PersonnelResourceProposal {
  static const marker = 'sko_resource_basic_operation';
  static const fields = <String>{
    'name',
    'kana',
    'employee_number',
    'department',
    'hire_date',
  };
  static bool marked(Map<String, dynamic> proposal) =>
      proposal.containsKey(marker);
  static bool valid(Map<String, dynamic> proposal) =>
      proposal.length == fields.length + 1 &&
      proposal.keys.every((key) => fields.contains(key) || key == marker) &&
      proposal[marker] is String &&
      RegExp(
        r'^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$',
        caseSensitive: false,
      ).hasMatch(proposal[marker] as String) &&
      fields.every((key) => proposal[key] == null || proposal[key] is String) &&
      proposal['name'] is String &&
      (proposal['name'] as String).trim().isNotEmpty;
}
