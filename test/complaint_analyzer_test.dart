import 'package:flutter_test/flutter_test.dart';
import 'package:hospmaster/clinic/complaint_analyzer.dart';

void main() {
  test('recognizes reported symptoms and prompts for missing details', () {
    final analysis = analyzeClinicComplaint(
      complaint: 'ألم وتورم في الأنف',
      duration: '',
    );

    expect(analysis.signals, [ComplaintSignal.pain, ComplaintSignal.swelling]);
    expect(analysis.missingDetails, [
      ComplaintDetail.onset,
      ComplaintDetail.severity,
      ComplaintDetail.progression,
    ]);
  });

  test('accepts English symptoms and separately entered duration', () {
    final analysis = analyzeClinicComplaint(
      complaint: 'Severe redness around the scar; stable.',
      duration: 'Two weeks',
    );

    expect(analysis.signals, [
      ComplaintSignal.redness,
      ComplaintSignal.woundOrScarChange,
    ]);
    expect(analysis.missingDetails, isEmpty);
  });

  test('does not infer symptoms from English substrings', () {
    final analysis = analyzeClinicComplaint(
      complaint: 'The patient feels tired.',
      duration: '',
    );

    expect(analysis.signals, isEmpty);
  });
}
