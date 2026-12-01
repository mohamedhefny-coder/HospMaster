import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

import 'obgyn_patient_form_page.dart';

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
    final path =
        '$patientId/${DateTime.now().microsecondsSinceEpoch}_$safeName';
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
}

String describeObgynPatientStorageError(Object error) {
  final message = '$error';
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
