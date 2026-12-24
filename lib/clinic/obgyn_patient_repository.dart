import 'dart:convert';
import 'dart:typed_data';

import 'package:hospmaster/auth/service_access.dart';
import 'package:hospmaster/shared/offline_sync_store.dart';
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
    final workspaceId = await _workspaceId();
    final rows = await OfflineSyncStore.instance.loadRows(
      client: _client,
      service: 'obgyn_clinic',
      workspaceId: workspaceId,
      table: _table,
      fetchRemote: () async {
        final response = await _client
            .from(_table)
            .select()
            .order('created_at', ascending: false)
            .timeout(_requestTimeout);
        return response
            .map((row) => Map<String, dynamic>.from(row as Map))
            .toList();
      },
    );
    return rows.map(ClinicPatient.fromJson).toList(growable: false)
      ..sort((left, right) => right.createdAt.compareTo(left.createdAt));
  }

  @override
  Future<ClinicPatient> savePatient(ClinicPatient patient) async {
    final workspaceId = await _workspaceId();
    final row = await OfflineSyncStore.instance.saveRow(
      client: _client,
      service: 'obgyn_clinic',
      workspaceId: workspaceId,
      table: _table,
      row: {
        ...patient.toJson(),
        if (patient.id != null) 'id': patient.id,
        'created_at': patient.createdAt.toUtc().toIso8601String(),
      },
    );
    return ClinicPatient.fromJson(row);
  }

  Future<String> _workspaceId() =>
      ServiceAccessRepository(_client).currentWorkspaceId('obgyn_clinic');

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
    return OfflineSyncStore.instance.uploadFile(
      client: _client,
      service: 'obgyn_clinic',
      workspaceId: workspaceId,
      bucket: _imagesBucket,
      path: path,
      bytes: bytes,
      contentType: contentType,
    );
  }

  @override
  Future<String> imageUrl(String path) async {
    final bytes = await OfflineSyncStore.instance.downloadFile(
      client: _client,
      bucket: _imagesBucket,
      path: path,
    );
    final extension = path.split('.').last.toLowerCase();
    final contentType = switch (extension) {
      'png' => 'image/png',
      'webp' => 'image/webp',
      'gif' => 'image/gif',
      _ => 'image/jpeg',
    };
    return 'data:$contentType;base64,${base64Encode(bytes)}';
  }

  @override
  Future<void> updateImages(String patientId, List<String> images) async {
    await OfflineSyncStore.instance.updateRow(
      client: _client,
      service: 'obgyn_clinic',
      workspaceId: await _workspaceId(),
      table: _table,
      id: patientId,
      changes: {'images': images},
    );
  }

  @override
  Future<void> removeImages(List<String> paths) async {
    if (paths.isEmpty) return;
    final workspaceId = paths.first.split('/').length > 1
        ? paths.first.split('/')[1]
        : 'unknown';
    await OfflineSyncStore.instance.removeFiles(
      client: _client,
      service: 'obgyn_clinic',
      workspaceId: workspaceId,
      bucket: _imagesBucket,
      paths: paths,
    );
  }

  @override
  Future<List<ObgynVisit>> fetchVisits(String patientId) async {
    final rows = await OfflineSyncStore.instance.loadRows(
      client: _client,
      service: 'obgyn_clinic',
      workspaceId: await _workspaceId(),
      table: 'obgyn_visits',
      replaceCache: false,
      fetchRemote: () async {
        final response = await _client
            .from('obgyn_visits')
            .select()
            .eq('patient_id', patientId)
            .order('visit_date')
            .order('created_at')
            .timeout(_requestTimeout);
        return response
            .map((row) => Map<String, dynamic>.from(row as Map))
            .toList();
      },
    );
    return [
      for (final row in rows)
        if (row['patient_id'] == patientId) ObgynVisit.fromJson(row),
    ];
  }

  @override
  Future<ObgynVisit> addVisit(ObgynVisit visit) async {
    final row = await OfflineSyncStore.instance.saveRow(
      client: _client,
      service: 'obgyn_clinic',
      workspaceId: await _workspaceId(),
      table: 'obgyn_visits',
      row: {
        ...visit.toJson(),
        if (visit.id != null) 'id': visit.id,
        'created_at':
            visit.createdAt?.toUtc().toIso8601String() ??
            DateTime.now().toUtc().toIso8601String(),
      },
      upsert: false,
    );
    return ObgynVisit.fromJson(row);
  }

  @override
  Future<void> deleteVisit(String visitId) async {
    await OfflineSyncStore.instance.deleteRow(
      client: _client,
      service: 'obgyn_clinic',
      workspaceId: await _workspaceId(),
      table: 'obgyn_visits',
      id: visitId,
    );
  }

  @override
  Future<List<ObgynUltrasound>> fetchUltrasounds(String patientId) async {
    final rows = await OfflineSyncStore.instance.loadRows(
      client: _client,
      service: 'obgyn_clinic',
      workspaceId: await _workspaceId(),
      table: 'obgyn_ultrasounds',
      replaceCache: false,
      fetchRemote: () async {
        final response = await _client
            .from('obgyn_ultrasounds')
            .select()
            .eq('patient_id', patientId)
            .order('scan_date')
            .order('created_at')
            .timeout(_requestTimeout);
        return response
            .map((row) => Map<String, dynamic>.from(row as Map))
            .toList();
      },
    );
    return [
      for (final row in rows)
        if (row['patient_id'] == patientId) ObgynUltrasound.fromJson(row),
    ];
  }

  @override
  Future<ObgynUltrasound> addUltrasound(ObgynUltrasound scan) async {
    final row = await OfflineSyncStore.instance.saveRow(
      client: _client,
      service: 'obgyn_clinic',
      workspaceId: await _workspaceId(),
      table: 'obgyn_ultrasounds',
      row: {
        ...scan.toJson(),
        if (scan.id != null) 'id': scan.id,
        'created_at':
            scan.createdAt?.toUtc().toIso8601String() ??
            DateTime.now().toUtc().toIso8601String(),
      },
      upsert: false,
    );
    return ObgynUltrasound.fromJson(row);
  }

  @override
  Future<void> deleteUltrasound(ObgynUltrasound scan) async {
    final id = scan.id;
    if (id == null) return;
    await OfflineSyncStore.instance.deleteRow(
      client: _client,
      service: 'obgyn_clinic',
      workspaceId: await _workspaceId(),
      table: 'obgyn_ultrasounds',
      id: id,
    );
    await removeImages(scan.images);
  }

  @override
  Future<void> deletePatient(ClinicPatient patient) async {
    final id = patient.id;
    if (id == null) return;
    final scans = await fetchUltrasounds(id);
    final visits = await fetchVisits(id);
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
    final workspaceId = await _workspaceId();
    for (final visit in visits) {
      if (visit.id != null) {
        await OfflineSyncStore.instance.deleteRow(
          client: _client,
          service: 'obgyn_clinic',
          workspaceId: workspaceId,
          table: 'obgyn_visits',
          id: visit.id!,
        );
      }
    }
    for (final scan in scans) {
      if (scan.id != null) {
        await OfflineSyncStore.instance.deleteRow(
          client: _client,
          service: 'obgyn_clinic',
          workspaceId: workspaceId,
          table: 'obgyn_ultrasounds',
          id: scan.id!,
        );
      }
    }
    await OfflineSyncStore.instance.deleteRow(
      client: _client,
      service: 'obgyn_clinic',
      workspaceId: workspaceId,
      table: _table,
      id: id,
    );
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
    final safeName = fileName
        .replaceAll(RegExp(r'[<>:"/\\|?*\x00-\x1F]'), '_')
        .replaceAll(RegExp(r'\s+'), '_')
        .replaceAll(RegExp(r'_+'), '_')
        .replaceAll(RegExp(r'^\.+|\.+$'), '');
    final uniqueSuffix = DateTime.now().microsecondsSinceEpoch;
    final extensionIndex = safeName.lastIndexOf('.');
    final uniqueName = extensionIndex > 0
        ? '${safeName.substring(0, extensionIndex)}_$uniqueSuffix'
              '${safeName.substring(extensionIndex)}'
        : '${safeName}_$uniqueSuffix';
    final workspaceId = await ServiceAccessRepository(
      _client,
    ).currentWorkspaceId('obgyn_clinic');
    final path = 'workspaces/$workspaceId/documents/$patientId/$uniqueName';
    return OfflineSyncStore.instance.uploadFile(
      client: _client,
      service: 'obgyn_clinic',
      workspaceId: workspaceId,
      bucket: _imagesBucket,
      path: path,
      bytes: bytes,
      contentType: 'application/pdf',
    );
  }

  @override
  Future<String> documentUrl(String path) => _client.storage
      .from(_imagesBucket)
      .createSignedUrl(path, 7 * 24 * 60 * 60);
}

String describeObgynPatientStorageError(Object error) {
  final message = '$error';
  final imageError = describeMissingStoredImage(error);
  if (imageError != null) return imageError;
  if (message.contains('hemoglobin') &&
      (message.contains('column') ||
          message.contains('PGRST204') ||
          message.contains('schema cache'))) {
    return 'حقل الهيموجلوبين في زيارات السيدة غير جاهز. شغّل ملف '
        'supabase/migrations/20261224_obgyn_visit_vitals_repair.sql في Supabase '
        'ثم أعد المحاولة.';
  }
  if (message.contains('address') &&
      (message.contains('column') ||
          message.contains('PGRST204') ||
          message.contains('schema cache'))) {
    return 'حقل العنوان غير موجود في قاعدة البيانات. شغّل ملف '
        'supabase/migrations/20261202_obgyn_patient_address.sql في Supabase '
        'ثم أعد المحاولة.';
  }
  if ((message.contains('whatsapp') || message.contains('height')) &&
      message.contains('column')) {
    return 'حقلا واتساب والطول غير جاهزين. شغّل ملف '
        'supabase/migrations/20261221_obgyn_contact_height.sql في Supabase ثم أعد المحاولة.';
  }
  if ((message.contains('visit_kind') || message.contains('queue_number')) &&
      message.contains('column')) {
    return 'حقلا نوع الزيارة ورقم الدور غير جاهزين. شغّل ملف '
        'supabase/migrations/20261224_obgyn_visit_type_queue.sql في Supabase ثم أعد المحاولة.';
  }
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
    return 'لا تسمح سياسات الأمان بالوصول إلى بيانات أو صور عيادة النساء. '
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
        'supabase/migrations/20261201_obgyn_patient_images.sql وملف '
        'supabase/migrations/20261203_service_workspaces.sql في Supabase '
        'ثم أعد المحاولة.';
  }
  return message;
}
