class MedicalFieldSuggestions {
  MedicalFieldSuggestions();

  static final MedicalFieldSuggestions instance = MedicalFieldSuggestions();

  final Map<String, List<String>> _values = {};

  List<String> optionsFor({
    required String service,
    required String field,
    required String query,
  }) {
    final text = query.trim().toLowerCase();
    if (text.isEmpty) return const [];
    return (_values[_key(service, field)] ?? const [])
        .where((value) => value.toLowerCase().contains(text))
        .take(8)
        .toList(growable: false);
  }

  void remember({
    required String service,
    required String field,
    required String value,
  }) {
    final text = value.trim();
    if (text.isEmpty) return;
    final values = _values.putIfAbsent(_key(service, field), () => []);
    if (values.any(
      (existing) => existing.toLowerCase() == text.toLowerCase(),
    )) {
      return;
    }
    if (values.length == 50) values.removeAt(0);
    values.add(text);
  }

  String _key(String service, String field) => '$service\u0000$field';
}
