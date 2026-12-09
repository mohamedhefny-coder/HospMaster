import 'dart:typed_data';

import 'package:hospmaster/auth/service_access.dart';
import 'package:hospmaster/shared/offline_sync_store.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class ClinicPatientRepository {
  ClinicPatientRepository({SupabaseClient? client}) : _client = client;

  final SupabaseClient? _client;

  SupabaseClient get client => _client ?? Supabase.instance.client;

  static const _table = 'clinic_patients';
  static const _plasticSurgeryImagesBucket = 'plastic_surgery_patient_images';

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
    return OfflineSyncStore.instance.saveRow(
      client: client,
      service: service,
      workspaceId: workspaceId,
      table: _table,
      row: {
        'service': service,
        'patient_name': name,
        'details': details,
        ...?(id == null ? null : {'id': id}),
        'created_at': (createdAt ?? now).toIso8601String(),
        'updated_at': now.toIso8601String(),
      },
    );
  }

  Future<String> uploadPlasticSurgeryPhoto({
    required String patientId,
    required String comparisonId,
    required String stage,
    required String fileName,
    required Uint8List bytes,
    required String contentType,
  }) async {
    final workspaceId = await ServiceAccessRepository(
      client,
    ).currentWorkspaceId('plastic_surgery_clinic');
    final safeName = fileName.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
    final path =
        'workspaces/$workspaceId/$patientId/$comparisonId/'
        '${stage}_${DateTime.now().microsecondsSinceEpoch}_$safeName';
    return OfflineSyncStore.instance.uploadFile(
      client: client,
      service: 'plastic_surgery_clinic',
      workspaceId: workspaceId,
      bucket: _plasticSurgeryImagesBucket,
      path: path,
      bytes: bytes,
      contentType: contentType,
    );
  }

  Future<Uint8List> loadPlasticSurgeryPhoto(String path) =>
      OfflineSyncStore.instance.downloadFile(
        client: client,
        bucket: _plasticSurgeryImagesBucket,
        path: path,
      );

  Future<void> removePlasticSurgeryPhotos(List<String> paths) async {
    if (paths.isEmpty) return;
    final workspaceId = await ServiceAccessRepository(
      client,
    ).currentWorkspaceId('plastic_surgery_clinic');
    await OfflineSyncStore.instance.removeFiles(
      client: client,
      service: 'plastic_surgery_clinic',
      workspaceId: workspaceId,
      bucket: _plasticSurgeryImagesBucket,
      paths: paths,
    );
  }
}
