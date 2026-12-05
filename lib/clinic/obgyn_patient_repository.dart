import 'dart:typed_data';

import 'package:hospmaster/auth/service_access.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'obgyn_patient_form_page.dart';
import 'obgyn_records.dart';

abstract interface class ObgynPatientRepository {
  Future<List<ClinicPatient>> fetchPatients();
  Future<ClinicPatient> savePatient(ClinicPatient patient);

  /// Uploads a photo for [patientId] and returns its storage path.
  Future<String> uploadImage(
    String patientId,
    Uint8List bytes,
    String fileName,
    String contentType,
  );
  Future<String> imageUrl(String path);
  Future<void> updateImages(String patientId, List<String> images);
  Future<void> removeImages(List<String> paths);

  Future<List<ObgynVisit>> fetchVisits(String patientId);
  Future<ObgynVisit> addVisit(ObgynVisit visit);
  Future<void> deleteVisit(String visitId);

  Future<List<ObgynUltrasound>> fetchUltrasounds(String patientId);
  Future<ObgynUltrasound> addUltrasound(ObgynUltrasound scan);

  /// Deletes the scan together with its stored images.
  Future<void> deleteUltrasound(ObgynUltrasound scan);

  /// Deletes the patient file with all of its visits, scans and stored files.
  Future<void> deletePatient(ClinicPatient patient);

  /// Stores a generated PDF and returns its storage path.
  Future<String> uploadDocument(
    String patientId,
    Uint8List bytes,
    String fileName,
  );

  /// A signed link to a stored document that stays valid for a week.
  Future<String> documentUrl(String path);
}

class SupabaseObgynPatientRepository implements ObgynPatientRepository {
  SupabaseObgynPatientRepository({SupabaseClient? client})
    : _clientOverride = client;

  static const _table = 'obgyn_patients';
  static const _imagesBucket = 'obgyn_patient_images';
  static const _requestTimeout = Duration(seconds: 45);

  final SupabaseClient? _clientOverride;

  SupabaseClient get _client => _clientOverride ?? Supabase.instance.client;

  @override
  Future<List<ClinicPatient>> fetchPatients() async {
    final rows = await _client
        .from(_table)
        .select()
        .order('created_at', ascending: false)
        .timeout(_requestTimeout);

    return rows
        .map(
          (row) =>
              ClinicPatient.fromJson(Map<String, dynamic>.from(row as Map)),
        )
        .toList(growable: false);
  }

  @override
  Future<ClinicPatient> savePatient(ClinicPatient patient) async {
    final row = await _client
        .from(_table)
        .insert(patient.toJson())
        .select()
        .single()
        .timeout(_requestTimeout);
    return ClinicPatient.fromJson(Map<String, dynamic>.from(row));
  }

  @override
  Future<String> uploadImage(
    String patientId,
    Uint8List bytes,
    String fileName,
    String contentType,
  ) async {
    final safeName = fileName.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
    final workspaceId = await ServiceAccessRepository(
      _client,
    ).currentWorkspaceId('obgyn_clinic');
    final path =
        'workspaces/$workspaceId/$patientId/${DateTime.now().microsecondsSinceEpoch}_$safeName';
    await _client.storage
        .from(_imagesBucket)
        .uploadBinary(
          path,
          bytes,
          fileOptions: FileOptions(contentType: contentType, upsert: false),
        )
        .timeout(_requestTimeout);
    return path;
  }

  @override
  Future<String> imageUrl(String path) =>
      _client.storage.from(_imagesBucket).createSignedUrl(path, 60 * 60);

  @override
  Future<void> updateImages(String patientId, List<String> images) => _client
      .from(_table)
      .update({'images': images})
      .eq('id', patientId)
      .timeout(_requestTimeout);

  @override
  Future<void> removeImages(List<String> paths) async {
    if (paths.isEmpty) return;
    try {
      await _client.storage.from(_imagesBucket).remove(paths);
    } on Exception {
      // The photo is already detached from the file; a leftover blob is harmless.
    }
  }

  @override
  Future<List<ObgynVisit>> fetchVisits(String patientId) async {
    final rows = await _client
        .from('obgyn_visits')
        .select()
        .eq('patient_id', patientId)
        .order('visit_date')
        .order('created_at')
        .timeout(_requestTimeout);
    return [
      for (final row in rows)
        ObgynVisit.fromJson(Map<String, dynamic>.from(row as Map)),
    ];
  }

  @override
  Future<ObgynVisit> addVisit(ObgynVisit visit) async {
    final row = await _client
        .from('obgyn_visits')
        .insert(visit.toJson())
        .select()
        .single()
        .timeout(_requestTimeout);
    return ObgynVisit.fromJson(Map<String, dynamic>.from(row));
  }

  @override
  Future<void> deleteVisit(String visitId) => _client
      .from('obgyn_visits')
      .delete()
      .eq('id', visitId)
      .timeout(_requestTimeout);

  @override
  Future<List<ObgynUltrasound>> fetchUltrasounds(String patientId) async {
    final rows = await _client
        .from('obgyn_ultrasounds')
        .select()
        .eq('patient_id', patientId)
        .order('scan_date')
        .order('created_at')
        .timeout(_requestTimeout);
    return [
      for (final row in rows)
        ObgynUltrasound.fromJson(Map<String, dynamic>.from(row as Map)),
    ];
  }

  @override
  Future<ObgynUltrasound> addUltrasound(ObgynUltrasound scan) async {
    final row = await _client
        .from('obgyn_ultrasounds')
        .insert(scan.toJson())
        .select()
        .single()
        .timeout(_requestTimeout);
    return ObgynUltrasound.fromJson(Map<String, dynamic>.from(row));
  }

  @override
  Future<void> deleteUltrasound(ObgynUltrasound scan) async {
    final id = scan.id;
    if (id == null) return;
    await _client
        .from('obgyn_ultrasounds')
        .delete()
        .eq('id', id)
        .timeout(_requestTimeout);
    await removeImages(scan.images);
  }

  @override
  Future<void> deletePatient(ClinicPatient patient) async {
    final id = patient.id;
    if (id == null) return;
    final scans = await fetchUltrasounds(id);
    var documents = <String>[];
    try {
      final workspaceId = await ServiceAccessRepository(
        _client,
      ).currentWorkspaceId('obgyn_clinic');
      final documentDirectory = 'workspaces/$workspaceId/documents/$id';
      final files = await _client.storage
          .from(_imagesBucket)
          .list(path: documentDirectory)
          .timeout(_requestTimeout);
      documents = [for (final file in files) '$documentDirectory/${file.name}'];
    } on Exception {
      // Listing is best effort; the file itself is deleted regardless.
    }
    final deleted = await _client
        .from(_table)
        .delete()
        .eq('id', id)
        .select('id')
        .timeout(_requestTimeout);
    if (deleted.isEmpty) {
      throw Exception('obgyn_patient_delete: no row was deleted');
    }
    await removeImages([
      ...patient.images,
      for (final scan in scans) ...scan.images,
      ...documents,
    ]);
  }

  @override
  Future<String> uploadDocument(
    String patientId,
    Uint8List bytes,
    String fileName,
  ) async {
    final safeName = fileName.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
    final workspaceId = await ServiceAccessRepository(
      _client,
    ).currentWorkspaceId('obgyn_clinic');
    final path =
        'workspaces/$workspaceId/documents/$patientId/${DateTime.now().microsecondsSinceEpoch}_$safeName';
    await _client.storage
        .from(_imagesBucket)
        .uploadBinary(
          path,
          bytes,
          fileOptions: const FileOptions(
            contentType: 'application/pdf',
            upsert: false,
          ),
        )
        .timeout(_requestTimeout);
    return path;
  }

  @override
  Future<String> documentUrl(String path) => _client.storage
      .from(_imagesBucket)
      .createSignedUrl(path, 7 * 24 * 60 * 60);
}

String describeObgynPatientStorageError(Object error) {
  final message = '$error';
  if (message.contains('father_blood_group') && message.contains('column')) {
    return 'حقل فصيلة دم الأب غير جاهز. شغّل ملف '
        'supabase/migrations/20261205_obgyn_father_blood_group.sql في Supabase ثم أعد المحاولة.';
  }
  if (message.contains('obgyn_patient_delete')) {
    return 'تعذر حذف الملف. شغّل ملف '
        'supabase/migrations/20261202_obgyn_patient_delete.sql في Supabase ثم أعد المحاولة.';
  }
  if (message.contains('obgyn_visits') ||
      message.contains('obgyn_ultrasounds')) {
    return 'جداول المتابعة والسونار غير جاهزة. شغّل ملف '
        'supabase/migrations/20261202_obgyn_visits_ultrasounds.sql في Supabase ثم أعد المحاولة.';
  }
  if (message.contains('row-level security') || message.contains('42501')) {
    return 'لا تسمح سياسات الأمان بحفظ سجلات عيادة النساء. '
        'تأكد من تشغيل migrations ومن اعتماد خدمة عيادة النساء لهذا الحساب.';
  }
  if (message.contains('PGRST205') || message.contains('42P01')) {
    return 'جدول obgyn_patients غير موجود. شغّل ملف '
        'supabase/migrations/20261129_obgyn_patients.sql في Supabase ثم أعد المحاولة.';
  }
  if (message.contains('obgyn_patient_images') ||
      message.contains('Bucket not found') ||
      (message.contains('images') && message.contains('column'))) {
    return 'خدمة صور المرضى غير جاهزة. شغّل ملف '
        'supabase/migrations/20261201_obgyn_patient_images.sql في Supabase ثم أعد المحاولة.';
  }
  return message;
}
