import 'package:flutter_test/flutter_test.dart';
import 'package:hospmaster/surgery/patient_record.dart';

void main() {
  test('patient attachment upload date survives serialization', () {
    final uploadedAt = DateTime(2026, 12, 5);
    final original = PatientTest(
      name: 'X-ray',
      images: [
        PatientAttachment(
          path: 'patients/xray.jpg',
          name: 'xray.jpg',
          uploadedAt: uploadedAt,
        ),
      ],
    );

    final restored = PatientTest.fromJson(original.toJson());

    expect(restored.images.single.uploadedAt, uploadedAt);
  });

  test('attachments without a saved date remain undated', () {
    final restored = PatientTest.fromJson({
      'name': 'Lab',
      'images': [
        {'path': 'patients/lab.jpg', 'name': 'lab.jpg'},
      ],
    });

    expect(restored.images.single.uploadedAt, isNull);
  });
}
