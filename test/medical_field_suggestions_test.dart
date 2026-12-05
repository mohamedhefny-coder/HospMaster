import 'package:flutter_test/flutter_test.dart';
import 'package:hospmaster/surgery/medical_field_suggestions.dart';

void main() {
  test('matches suggestions only within the same service and field', () {
    final suggestions = MedicalFieldSuggestions()
      ..remember(service: 'surgery', field: 'symptom', value: 'Abdominal pain')
      ..remember(service: 'surgery', field: 'diagnosis', value: 'Appendicitis');

    expect(
      suggestions.optionsFor(
        service: 'surgery',
        field: 'symptom',
        query: 'pain',
      ),
      ['Abdominal pain'],
    );
    expect(
      suggestions.optionsFor(
        service: 'clinic',
        field: 'symptom',
        query: 'pain',
      ),
      isEmpty,
    );
    expect(
      suggestions.optionsFor(
        service: 'surgery',
        field: 'diagnosis',
        query: 'pain',
      ),
      isEmpty,
    );
  });

  test('ignores blank and duplicate values and filters case-insensitively', () {
    final suggestions = MedicalFieldSuggestions()
      ..remember(service: 'surgery', field: 'drain', value: '  Serous  ')
      ..remember(service: 'surgery', field: 'drain', value: 'serous')
      ..remember(service: 'surgery', field: 'drain', value: '   ');

    expect(
      suggestions.optionsFor(service: 'surgery', field: 'drain', query: 'SER'),
      ['Serous'],
    );
    expect(
      suggestions.optionsFor(service: 'surgery', field: 'drain', query: ''),
      isEmpty,
    );
  });
}
