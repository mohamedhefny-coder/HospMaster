import 'dart:typed_data';

import 'package:hospmaster/auth/service_access.dart';
import 'package:hospmaster/shared/offline_sync_store.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'department_schedule.dart';
import 'patient_record.dart';
import 'supabase_config.dart';

/// Turns Supabase errors into a short Arabic message the user can act on.
String describeSupabaseError(Object error) {
  final text = '$error';
  final imageError = describeMissingStoredImage(error);
  if (imageError != null) return imageError;
  if (text.contains('department_schedules')) {
    return 'جدول department_schedules غير موجود. شغّل ملف '
        'supabase/migrations/20261201_department_schedules.sql ثم أعد المحاولة.';
  }
  if (text.contains('PGRST205') || text.contains('surgery_patients')) {
    return 'جدول surgery_patients غير موجود في Supabase. شغّل ملف '
        'supabase/migrations/20261025_surgery_patients.sql في SQL Editor ثم أعد المحاولة.';
  }
  if (text.contains('surgery_departments')) {
    return 'جدول surgery_departments غير موجود. شغّل ملف '
        'supabase/migrations/20261129_surgery_departments.sql ثم أعد المحاولة.';
  }
  if (text.contains('Bucket not found') ||
      text.contains('surgery_patient_files')) {
    return 'مخزن الملفات surgery_patient_files غير موجود. شغّل ملف '
        'الـ SQL الخاص بالمرضى في Supabase.';
  }
  if (text.contains('row-level security') || text.contains('42501')) {
    return 'سياسات الأمان (RLS) في Supabase ترفض العملية. شغّل ملف الـ SQL '
        'الخاص بالمرضى لإنشاء السياسات المطلوبة.';
  }
  return text;
}

String currentPatientAuditActor() {
  if (!SurgerySupabaseConfig.isConfigured) return 'ضيف';
  final user = Supabase.instance.client.auth.currentUser;
  if (user == null) return 'ضيف';

  for (final key in ['doctor_name', 'full_name', 'name']) {
    final value = user.userMetadata?[key];
    if (value is String && value.trim().isNotEmpty) return value.trim();
  }
  final email = user.email?.trim();
  if (email != null && email.isNotEmpty) return email;
  return user.id;
}

String currentPatientSuggestionScope() {
  if (!SurgerySupabaseConfig.isConfigured) return 'guest';
  return Supabase.instance.client.auth.currentUser?.id ?? 'guest';
}

class SurgeryPatientRepository {
  SurgeryPatientRepository({SupabaseClient? client}) : _clientOverride = client;

  final SupabaseClient? _clientOverride;

  SupabaseClient get _client => _clientOverride ?? Supabase.instance.client;

  static const String _tableName = 'surgery_patients';
  static const String _bucketName = 'surgery_patient_files';
  static const String _schedulesTable = 'department_schedules';
  static const Duration _requestTimeout = Duration(seconds: 45);

  Future<List<PatientRecord>> fetchPatients(String department) async {
    final service = HospService.serviceKeyForDepartment(department);
    final workspaceId = await ServiceAccessRepository(
      _client,
    ).currentWorkspaceId(service);
    final rows = await OfflineSyncStore.instance.loadRows(
      client: _client,
      service: service,
      workspaceId: workspaceId,
      table: _tableName,
      fetchRemote: () async {
        final response = await _client
            .from(_tableName)
            .select()
            .eq('department', department)
            .order('created_at', ascending: false)
            .timeout(_requestTimeout);
        return (response as List<dynamic>)
            .map((row) => Map<String, dynamic>.from(row as Map))
            .toList();
      },
    );

    return rows
        .map((row) => PatientRecord.fromJson(row))
        .where((patient) => patient.department == department)
        .toList(growable: false)
      ..sort((left, right) {
        final leftDate = left.createdAt ?? DateTime(0);
        final rightDate = right.createdAt ?? DateTime(0);
        return rightDate.compareTo(leftDate);
      });
  }

  /// Inserts the patient, or updates it when it already has an id.
  Future<PatientRecord> savePatient(PatientRecord patient) async {
    final service = HospService.serviceKeyForDepartment(patient.department);
    final workspaceId = await ServiceAccessRepository(
      _client,
    ).currentWorkspaceId(service);
    final now = DateTime.now().toUtc().toIso8601String();
    final saved = await OfflineSyncStore.instance.saveRow(
      client: _client,
      service: service,
      workspaceId: workspaceId,
      table: _tableName,
      row: {
        ...patient.toJson(),
        if (patient.id != null) 'id': patient.id,
        'created_at': patient.createdAt?.toUtc().toIso8601String() ?? now,
        'updated_at': now,
      },
    );
    return PatientRecord.fromJson(saved);
  }

  Future<void> deletePatient(PatientRecord patient) async {
    final id = patient.id;
    if (id == null) return;

    final service = HospService.serviceKeyForDepartment(patient.department);
    final workspaceId = await ServiceAccessRepository(
      _client,
    ).currentWorkspaceId(service);
    await OfflineSyncStore.instance.deleteRow(
      client: _client,
      service: service,
      workspaceId: workspaceId,
      table: _tableName,
      id: id,
    );
    await removeFiles(patient.filePaths);
  }

  Future<String> uploadFile(
    Uint8List bytes,
    String fileName, {
    String department = 'general',
  }) async {
    final safeName = fileName.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
    final extension = safeName.contains('.')
        ? safeName.split('.').last.toLowerCase()
        : '';
    final contentType = switch (extension) {
      'png' => 'image/png',
      'webp' => 'image/webp',
      'gif' => 'image/gif',
      _ => 'image/jpeg',
    };
    final safeDepartment = department.replaceAll(
      RegExp(r'[^A-Za-z0-9_-]'),
      '_',
    );
    final service = HospService.serviceKeyForDepartment(department);
    final workspaceId = await ServiceAccessRepository(
      _client,
    ).currentWorkspaceId(service);
    final path =
        'workspaces/$workspaceId/patients/$safeDepartment/${DateTime.now().microsecondsSinceEpoch}_$safeName';

    return OfflineSyncStore.instance.uploadFile(
      client: _client,
      service: service,
      workspaceId: workspaceId,
      bucket: _bucketName,
      path: path,
      bytes: bytes,
      contentType: contentType,
    );
  }

  Future<Uint8List> downloadFile(String path) => OfflineSyncStore.instance
      .downloadFile(client: _client, bucket: _bucketName, path: path);

  Future<List<DepartmentSchedule>> fetchSchedules(String department) async {
    final service = HospService.serviceKeyForDepartment(department);
    final workspaceId = await ServiceAccessRepository(
      _client,
    ).currentWorkspaceId(service);
    final rows = await OfflineSyncStore.instance.loadRows(
      client: _client,
      service: service,
      workspaceId: workspaceId,
      table: _schedulesTable,
      replaceCache: false,
      fetchRemote: () async {
        final response = await _client
            .from(_schedulesTable)
            .select()
            .eq('department', department)
            .order('created_at', ascending: true)
            .timeout(_requestTimeout);
        return (response as List<dynamic>)
            .map((row) => Map<String, dynamic>.from(row as Map))
            .toList();
      },
    );
    return [
      for (final row in rows)
        if (row['department'] == department)
          ?DepartmentSchedule.tryFromJson(row),
    ];
  }

  Future<DepartmentSchedule> addSchedule(DepartmentSchedule schedule) async {
    final service = HospService.serviceKeyForDepartment(schedule.department);
    final workspaceId = await ServiceAccessRepository(
      _client,
    ).currentWorkspaceId(service);
    final response = await OfflineSyncStore.instance.saveRow(
      client: _client,
      service: service,
      workspaceId: workspaceId,
      table: _schedulesTable,
      row: schedule.toJson(),
    );
    return DepartmentSchedule.tryFromJson(response)!;
  }

  Future<void> deleteSchedule(DepartmentSchedule schedule) async {
    final id = schedule.id;
    if (id == null) return;
    final service = HospService.serviceKeyForDepartment(schedule.department);
    final workspaceId = await ServiceAccessRepository(
      _client,
    ).currentWorkspaceId(service);
    await OfflineSyncStore.instance.deleteRow(
      client: _client,
      service: service,
      workspaceId: workspaceId,
      table: _schedulesTable,
      id: id,
    );
    await removeFiles([schedule.imagePath]);
  }

  Future<void> removeFiles(List<String> paths) async {
    if (paths.isEmpty) return;
    final workspaceId = paths.first.split('/').length > 1
        ? paths.first.split('/')[1]
        : 'unknown';
    await OfflineSyncStore.instance.removeFiles(
      client: _client,
      service: 'file_storage',
      workspaceId: workspaceId,
      bucket: _bucketName,
      paths: paths,
    );
  }
}

/// In-memory stand-in used in guest mode: nothing is sent to Supabase and
/// everything is lost when the user leaves.
class DemoSurgeryPatientRepository extends SurgeryPatientRepository {
  DemoSurgeryPatientRepository();

  final List<Map<String, dynamic>> _rows = [];
  final Map<String, Uint8List> _files = {};
  int _nextId = 1;

  @override
  Future<List<PatientRecord>> fetchPatients(String department) async => [
    for (final row in _rows.reversed)
      if (row['department'] == department) PatientRecord.fromJson(row),
  ];

  @override
  Future<PatientRecord> savePatient(PatientRecord patient) async {
    final now = DateTime.now().toUtc().toIso8601String();
    final id = patient.id;
    final index = id == null ? -1 : _rows.indexWhere((r) => r['id'] == id);
    final row = {
      ...patient.toJson(),
      'id': id ?? 'demo-${_nextId++}',
      'created_at': index >= 0 ? _rows[index]['created_at'] : now,
      'updated_at': now,
    };
    if (index >= 0) {
      _rows[index] = row;
    } else {
      _rows.add(row);
    }
    return PatientRecord.fromJson(row);
  }

  @override
  Future<void> deletePatient(PatientRecord patient) async {
    _rows.removeWhere((row) => row['id'] == patient.id);
    await removeFiles(patient.filePaths);
  }

  @override
  Future<String> uploadFile(
    Uint8List bytes,
    String fileName, {
    String department = 'general',
  }) async {
    final path = 'demo/$department/${_nextId++}_$fileName';
    _files[path] = bytes;
    return path;
  }

  @override
  Future<Uint8List> downloadFile(String path) async {
    final bytes = _files[path];
    if (bytes == null) throw StateError('File not found.');
    return bytes;
  }

  @override
  Future<void> removeFiles(List<String> paths) async =>
      paths.forEach(_files.remove);

  final List<DepartmentSchedule> _schedules = [];

  @override
  Future<List<DepartmentSchedule>> fetchSchedules(String department) async => [
    for (final schedule in _schedules)
      if (schedule.department == department) schedule,
  ];

  @override
  Future<DepartmentSchedule> addSchedule(DepartmentSchedule schedule) async {
    final saved = DepartmentSchedule(
      id: 'demo-schedule-${_nextId++}',
      department: schedule.department,
      month: schedule.month,
      section: schedule.section,
      imagePath: schedule.imagePath,
      createdAt: DateTime.now(),
    );
    _schedules.add(saved);
    return saved;
  }

  @override
  Future<void> deleteSchedule(DepartmentSchedule schedule) async {
    _schedules.removeWhere((item) => item.id == schedule.id);
    await removeFiles([schedule.imagePath]);
  }
}
