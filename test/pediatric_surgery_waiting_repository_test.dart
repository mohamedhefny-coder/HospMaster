import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:hospmaster/surgery/pediatric_surgery_waiting_repository.dart';
import 'package:hospmaster/surgery/waiting_list_documents.dart';
import 'package:image/image.dart' as img;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('detects duplicate waiting-list phones despite formatting', () {
    expect(
      hasDuplicateWaitingListPhone('010-1234-5678', [
        '01111111111',
        '010 1234 5678',
      ]),
      isTrue,
    );
  });

  test('detects a match in a multi-number phone entry', () {
    expect(
      hasDuplicateWaitingListPhone('01111111111', [
        '01000000000, 011-1111-1111',
      ]),
      isTrue,
    );
  });

  test('does not report empty or unmatched phone numbers as duplicates', () {
    expect(hasDuplicateWaitingListPhone('', ['01012345678']), isFalse);
    expect(
      hasDuplicateWaitingListPhone('01234567890', ['01012345678']),
      isFalse,
    );
  });

  test('operation video links round-trip in waiting-list JSON', () {
    final patient = PediatricSurgeryWaitingPatient.fromJson({
      'name': 'حالة تجريبية',
      'age': '2 سنة',
      'diagnosis': 'تشخيص',
      'doctor': 'د. أحمد',
      'date': '24/12/2026',
      'priority': 'جديد',
      'workflow_stage': 'waiting',
      'op_details': [
        {
          'date': '24/12/2026',
          'text': 'إجراء تجريبي',
          'by': ['د. أحمد'],
          'video_url': 'https://example.com/operation',
        },
      ],
    });

    expect(
      patient.toUpdateJson()['op_details'],
      contains(containsPair('video_url', 'https://example.com/operation')),
    );
  });

  test('waiting-list case report generates a styled PDF', () async {
    final imageBytes = Uint8List.fromList(
      img.encodePng(img.Image(width: 8, height: 8)),
    );
    final bytes = await buildWaitingListCasePdf(
      data: WaitingListCasePdfData(
        name: 'محمد أحمد',
        age: '3 سنوات',
        diagnosis: 'حالة جراحية تجريبية',
        doctor: 'د. أحمد أبو الحسب',
        stage: 'الانتظار',
        registrationDate: '24/12/2026',
        phone: '01012345678',
        notes: 'متابعة الحالة أسبوعيًا',
        operations: const [
          WaitingListOperationPdfItem(
            date: '24/12/2026',
            text: 'إجراء تنظيري',
            doctors: ['د. أحمد أبو الحسب'],
            videoUrl: 'https://example.com/operation',
          ),
        ],
        beforeImages: [
          WaitingListPdfImage(bytes: imageBytes, date: '24/12/2026'),
        ],
        afterImages: [
          WaitingListPdfImage(bytes: imageBytes, date: '25/12/2026'),
        ],
      ),
      now: DateTime(2026, 12, 24),
    );

    expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
    expect(bytes.length, greaterThan(1000));
    expect(String.fromCharCodes(bytes), contains('/Image'));
  });
}
