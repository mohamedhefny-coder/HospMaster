import 'dart:async';
import 'dart:typed_data';

import 'package:hospmaster/auth/service_access.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'department_schedule.dart';
import 'patient_record.dart';
import 'supabase_config.dart';

/// Turns Supabase errors into a short Arabic message the user can act on.
String describeSupabaseError(Object error) {
  final text = '$error';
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
    final response = await _client
        .from(_tableName)
        .select()
        .eq('department', department)
        .order('created_at', ascending: false)
        .timeout(_requestTimeout);

    return (response as List<dynamic>)
        .map(
          (row) =>
              PatientRecord.fromJson(Map<String, dynamic>.from(row as Map)),
        )
        .toList(growable: false);
  }

  /// Inserts the patient, or updates it when it already has an id.
  Future<PatientRecord> savePatient(PatientRecord patient) async {
    final id = patient.id;
    final payload = patient.toJson();

    final response = id == null
        ? await _client
              .from(_tableName)
              .insert(payload)
              .select()
              .single()
              .timeout(_requestTimeout)
        : await _client
              .from(_tableName)
              .update({
                ...payload,
                'updated_at': DateTime.now().toUtc().toIso8601String(),
              })
              .eq('id', id)
              .select()
              .single()
              .timeout(_requestTimeout);

    return PatientRecord.fromJson(Map<String, dynamic>.from(response));
  }

  Future<void> deletePatient(PatientRecord patient) async {
    final id = patient.id;
    if (id == null) return;

    await _client
        .from(_tableName)
        .delete()
        .eq('id', id)
        .timeout(_requestTimeout);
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

    await _client.storage
        .from(_bucketName)
        .uploadBinary(
          path,
          bytes,
          fileOptions: FileOptions(contentType: contentType, upsert: false),
        )
        .timeout(_requestTimeout);
    return path;
  }

  Future<Uint8List> downloadFile(String path) {
    return _client.storage
        .from(_bucketName)
        .download(path)
        .timeout(_requestTimeout);
  }

  Future<List<DepartmentSchedule>> fetchSchedules(String department) async {
    final response = await _client
        .from(_schedulesTable)
        .select()
        .eq('department', department)
        .order('created_at', ascending: true)
        .timeout(_requestTimeout);
    return [
      for (final row in response as List<dynamic>)
        ?DepartmentSchedule.tryFromJson(Map<String, dynamic>.from(row as Map)),
    ];
  }

  Future<DepartmentSchedule> addSchedule(DepartmentSchedule schedule) async {
    final response = await _client
        .from(_schedulesTable)
        .insert(schedule.toJson())
        .select()
        .single()
        .timeout(_requestTimeout);
    return DepartmentSchedule.tryFromJson(Map<String, dynamic>.from(response))!;
  }

  Future<void> deleteSchedule(DepartmentSchedule schedule) async {
    final id = schedule.id;
    if (id == null) return;
    await _client
        .from(_schedulesTable)
        .delete()
        .eq('id', id)
        .timeout(_requestTimeout);
    await removeFiles([schedule.imagePath]);
  }

  Future<void> removeFiles(List<String> paths) async {
    if (paths.isEmpty) return;
    try {
      await _client.storage
          .from(_bucketName)
          .remove(paths)
          .timeout(_requestTimeout);
    } on TimeoutException {
      // The patient record has already been saved. An orphaned attachment can
      // be removed later and should not make the successful save appear failed.
    }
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
