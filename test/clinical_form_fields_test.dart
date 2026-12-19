import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hospmaster/shared/clinical_form_fields.dart';

void main() {
  test('blood pressure formatter keeps a single systolic/diastolic value', () {
    expect(normalizeBloodPressure(' 120/80 '), '120/80');
    expect(isValidBloodPressure('120/80'), isTrue);
    expect(isValidBloodPressure('120'), isFalse);
    expect(isValidBloodPressure('120/'), isFalse);
    expect(isValidBloodPressure(''), isTrue);

    const oldValue = TextEditingValue.empty;
    final formatted = const BloodPressureInputFormatter().formatEditUpdate(
      oldValue,
      const TextEditingValue(text: '12a0/8/0'),
    );
    expect(formatted.text, '120/80');
  });

  testWidgets('complaint details capture onset, course, and duration', (
    tester,
  ) async {
    final controller = ComplaintDetailsController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ComplaintDetailsFields(controller: controller, isArabic: false),
        ),
      ),
    );

    await tester.tap(find.byKey(const Key('complaint-onset')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Gradual').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('complaint-course-up')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('complaint-duration-value')),
      '3',
    );
    await tester.tap(find.byKey(const Key('complaint-duration-unit')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Months').last);
    await tester.pumpAndSettle();

    expect(
      controller.appendTo('Skin rash', isArabic: false),
      'Skin rash | Onset: Gradual · Course: Increasing · Duration: 3 months',
    );
  });
}
