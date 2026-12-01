import 'package:image_picker/image_picker.dart';

import 'obgyn_patient_form_page.dart';
import 'obgyn_patient_repository.dart';

const _maxImageBytes = 10 * 1024 * 1024;

String _contentType(XFile file) {
  final extension = file.name.split('.').last.toLowerCase();
  return file.mimeType ??
      switch (extension) {
        'png' => 'image/png',
        'webp' => 'image/webp',
        'heic' => 'image/heic',
        _ => 'image/jpeg',
      };
}

/// Saves a new patient file together with the extras captured by the intake
/// form: first visit, optional ultrasound scan and photos.
///
/// The file itself is always saved first; a failure in one of the extras is
/// reported in the returned warning instead of losing the saved file.
Future<(ClinicPatient, String?)> saveObgynIntake(
  ObgynPatientRepository repository,
  ClinicPatient draft,
) async {
  var saved = await repository.savePatient(draft);
  final id = saved.id;
  final intake = draft.intake;
  if (id == null || intake == null) return (saved, null);

  final warnings = <String>[];

  Future<List<String>> upload(List<XFile> files) async {
    final paths = <String>[];
    try {
      for (final file in files) {
        final bytes = await file.readAsBytes();
        if (bytes.lengthInBytes > _maxImageBytes) {
          throw Exception('حجم الصورة يتجاوز الحد المسموح (10 ميجابايت)');
        }
        paths.add(
          await repository.uploadImage(
            id,
            bytes,
            file.name,
            _contentType(file),
          ),
        );
      }
      return paths;
    } on Exception {
      await repository.removeImages(paths);
      rethrow;
    }
  }

  if (intake.visit case final visit?) {
    try {
      await repository.addVisit(visit.withPatientId(id));
    } on Exception catch (error) {
      warnings.add(
        'الزيارة الأولى: ${describeObgynPatientStorageError(error)}',
      );
    }
  }

  if (intake.photos.isNotEmpty) {
    try {
      final paths = await upload(intake.photos);
      await repository.updateImages(id, paths);
      saved = saved.withImages(paths);
    } on Exception catch (error) {
      warnings.add('الصور: ${describeObgynPatientStorageError(error)}');
    }
  }

  if (intake.scan case final scan?) {
    try {
      final paths = await upload(intake.scanFiles);
      await repository.addUltrasound(scan.withPatientId(id).withImages(paths));
    } on Exception catch (error) {
      warnings.add('السونار: ${describeObgynPatientStorageError(error)}');
    }
  }

  return (saved, warnings.isEmpty ? null : warnings.join('\n'));
}
