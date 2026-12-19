import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:hospmaster/clinic/obgyn_ultrasound_import.dart';

void main() {
  test('extracts common ultrasound measurements from recognized text', () {
    final result = parseObgynUltrasoundText('''
Date 17/12/2026
GA 23w 4d
BPD 58.2 mm
HC: 214,0 mm
AC = 192.5
FL 41.8 mm
EFW 680 g
AFI: 14.2 cm
FHR 145 bpm
Placenta: Posterior
Presentation: Cephalic
Impression: Normal fetal growth
''', source: ObgynUltrasoundImportSource.image);

    expect(result.scanDate, DateTime(2026, 12, 17));
    expect(result.gestationalDays, 23 * 7 + 4);
    expect(result.bpd, 58.2);
    expect(result.hc, 214);
    expect(result.ac, 192.5);
    expect(result.fl, 41.8);
    expect(result.efw, 680);
    expect(result.afi, 14.2);
    expect(result.fetalHeartRate, 145);
    expect(result.placenta, 'Posterior');
    expect(result.presentation, 'Cephalic');
    expect(result.findings, 'Normal fetal growth');
  });

  test('extracts measurements from a DICOM SR JSON content sequence', () {
    Map<String, dynamic> measurement(String name, String value) => {
      '0040A043': {
        'Value': [
          {
            '00080104': {
              'Value': [name],
            },
          },
        ],
      },
      '0040A300': {
        'Value': [
          {
            '0040A30A': {
              'Value': [value],
            },
          },
        ],
      },
    };
    final json = jsonDecode(
      jsonEncode([
        {
          '00080020': {
            'Value': ['20261217'],
          },
          '0040A730': {
            'Value': [
              measurement('Biparietal Diameter', '58.2'),
              measurement('Head Circumference', '214'),
              measurement('Estimated Fetal Weight', '680'),
            ],
          },
        },
      ]),
    );

    final result = parseObgynDicomJson(json);

    expect(result.scanDate, DateTime(2026, 12, 17));
    expect(result.bpd, 58.2);
    expect(result.hc, 214);
    expect(result.efw, 680);
  });

  test(
    'rejects invalid DICOM data and reads structured text from a DICOM file',
    () {
      expect(
        () => parseObgynDicomFile(Uint8List.fromList(const [])),
        throwsFormatException,
      );

      final bytes = Uint8List(132 + 100);
      bytes.setAll(128, ascii.encode('DICM'));
      bytes.setAll(136, ascii.encode('BPD=61.4 FL=45.2 FHR=149'));
      final result = parseObgynDicomFile(bytes);

      expect(result.source, ObgynUltrasoundImportSource.dicomFile);
      expect(result.bpd, 61.4);
      expect(result.fl, 45.2);
      expect(result.fetalHeartRate, 149);
    },
  );
}
