import 'dart:typed_data';

import 'package:hospmaster/auth/service_access.dart';
import 'package:hospmaster/shared/offline_sync_store.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

String describeClinicPatientStorageError(Object error) {
  final text = error.toString();
  final imageError = describeMissingStoredImage(error);
  if (imageError != null) return imageError;
  if (text.contains('No approved workspace for service service')) {
    return 'إعداد حفظ العيادات يحتاج تحديثًا في Supabase. '
        'شغّل supabase/migrations/20261211_fix_clinic_patient_workspace.sql.';
  }
  if (text.contains('No approved workspace for service')) {
    return 'لا توجد مساحة خدمة معتمدة للحساب الحالي. '
        'تحقق من اعتماد الخدمة في لوحة المدير.';
  }
  if (text.contains('PGRST205') || text.contains('clinic_patients')) {
    return 'جدول clinic_patients غير مهيأ. '
        'شغّل ملفات إعداد عيادة الأطفال ثم أعد المحاولة.';
  }
  if (text.contains('row-level security') || text.contains('42501')) {
    return 'سياسات الوصول في Supabase ترفض الحفظ. '
        'تحقق من مساحة الخدمة وسياسات clinic_patients.';
  }
  return text;
}

class ClinicPatientRepository {
  ClinicPatientRepository({SupabaseClient? client}) : _client = client;

  final SupabaseClient? _client;

  SupabaseClient get client => _client ?? Supabase.instance.client;

  static const _table = 'clinic_patients';
  static const _plasticSurgeryImagesBucket = 'plastic_surgery_patient_images';
  static const _dermatologyImagesBucket = 'dermatology_patient_images';
  static const _vascularSurgeryImagesBucket = 'vascular_surgery_patient_images';

  static String _bucketFor(String service) => switch (service) {
    'dermatology_clinic' => _dermatologyImagesBucket,
    'vascular_surgery_clinic' => _vascularSurgeryImagesBucket,
    _ => _plasticSurgeryImagesBucket,
  };

  Future<List<Map<String, dynamic>>> fetchPatients(String service) async {
    final workspaceId = await ServiceAccessRepository(
      client,
    ).currentWorkspaceId(service);
    return OfflineSyncStore.instance.loadRows(
      client: client,
      service: service,
      workspaceId: workspaceId,
      table: _table,
      fetchRemote: () async {
        final rows = await client
            .from(_table)
            .select()
            .eq('service', service)
            .order('created_at', ascending: false);
        return rows
            .map((row) => Map<String, dynamic>.from(row as Map))
            .toList();
      },
    );
  }

  Future<Map<String, dynamic>> savePatient({
    required String service,
    required String name,
    required Map<String, dynamic> details,
    String? id,
    DateTime? createdAt,
  }) async {
    final workspaceId = await ServiceAccessRepository(
      client,
    ).currentWorkspaceId(service);
    final now = DateTime.now().toUtc();
    final row = <String, dynamic>{
      'service': service,
      'patient_name': name,
      'details': details,
      'created_at': (createdAt ?? now).toIso8601String(),
      'updated_at': now.toIso8601String(),
    };
    try {
      if (id == null || id.isEmpty) {
        final saved = await client
            .from(_table)
            .insert(row)
            .select()
            .single()
            .timeout(const Duration(seconds: 45));
        final result = Map<String, dynamic>.from(saved);
        await OfflineSyncStore.instance.cacheSavedRow(
          client: client,
          service: service,
          workspaceId: workspaceId,
          table: _table,
          row: result,
        );
        return result;
      }
      final saved = await client
          .from(_table)
          .update(row)
          .eq('id', id)
          .select()
          .single()
          .timeout(const Duration(seconds: 45));
      final result = Map<String, dynamic>.from(saved);
      await OfflineSyncStore.instance.cacheSavedRow(
        client: client,
        service: service,
        workspaceId: workspaceId,
        table: _table,
        row: result,
      );
      return result;
    } catch (error) {
      if (!OfflineSyncStore.isNetworkError(error)) rethrow;
      return OfflineSyncStore.instance.saveRow(
        client: client,
        service: service,
        workspaceId: workspaceId,
        table: _table,
        row: {
          ...row,
          ...?(id == null ? null : {'id': id}),
        },
      );
    }
  }

  Future<String> uploadPlasticSurgeryPhoto({
    required String patientId,
    required String comparisonId,
    required String stage,
    required String fileName,
    required Uint8List bytes,
    required String contentType,
    String service = 'plastic_surgery_clinic',
  }) async {
    final workspaceId = await ServiceAccessRepository(
      client,
    ).currentWorkspaceId(service);
    final safeName = fileName.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
    final path =
        'workspaces/$workspaceId/$patientId/$comparisonId/'
        '${stage}_${DateTime.now().microsecondsSinceEpoch}_$safeName';
    return OfflineSyncStore.instance.uploadFile(
      client: client,
      service: service,
      workspaceId: workspaceId,
      bucket: _bucketFor(service),
      path: path,
      bytes: bytes,
      contentType: contentType,
    );
  }

  Future<Uint8List> loadPlasticSurgeryPhoto(
    String path, {
    String service = 'plastic_surgery_clinic',
  }) => OfflineSyncStore.instance.downloadFile(
    client: client,
    bucket: _bucketFor(service),
    path: path,
  );

  Future<void> removePlasticSurgeryPhotos(
    List<String> paths, {
    String service = 'plastic_surgery_clinic',
  }) async {
    if (paths.isEmpty) return;
    final workspaceId = await ServiceAccessRepository(
      client,
    ).currentWorkspaceId(service);
    await OfflineSyncStore.instance.removeFiles(
      client: client,
      service: service,
      workspaceId: workspaceId,
      bucket: _bucketFor(service),
      paths: paths,
    );
  }
}
