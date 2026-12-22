import 'dart:async';
import 'dart:typed_data';

import 'package:hospmaster/auth/service_access.dart';
import 'package:hospmaster/shared/offline_sync_store.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

// Doctor names are matched by exact string; data may hold "د.أحمد" or "د. أحمد".
String _normalizeDoctor(String doctor) =>
    doctor.replaceFirst(RegExp(r'^د\.\s*'), 'د. ');

bool hasDuplicateWaitingListPhone(
  String phone,
  Iterable<String> existingPhones,
) {
  Set<String> digits(String value) => value
      .split(RegExp(r'[,;\n]+'))
      .map((number) => number.replaceAll(RegExp(r'[^0-9]'), ''))
      .where((number) => number.isNotEmpty)
      .toSet();

  final numbers = digits(phone);
  if (numbers.isEmpty) return false;
  return existingPhones.any((existingPhone) {
    final existingNumbers = digits(existingPhone);
    return numbers.any(existingNumbers.contains);
  });
}

class PediatricSurgeryWaitingPatient {
  const PediatricSurgeryWaitingPatient({
    this.id,
    required this.name,
    required this.age,
    required this.diagnosis,
    required this.doctor,
    required this.date,
    required this.priority,
    required this.workflowStage,
    this.phone = '',
    this.notes = '',
    this.images = const [],
    this.operationListDate,
    this.callStatus = '',
    this.createdAt,
    this.opDetails = const [],
    this.hasOpDetailsColumn = false,
  });

  final String? id;
  final String name;
  final String age;
  final String diagnosis;
  final String doctor;
  final String date;
  final String priority;
  final String workflowStage;
  final String phone;
  final String notes;
  final List<Map<String, dynamic>> images;
  final String? operationListDate;
  final String callStatus;
  final DateTime? createdAt;

  /// Dated operation/event lines: `{date, text}`.
  final List<Map<String, dynamic>> opDetails;

  /// Whether the row came from a table that already has `op_details`; the
  /// column is only written when it exists or when there is something to save,
  /// so the app keeps working before the migration is applied.
  final bool hasOpDetailsColumn;

  factory PediatricSurgeryWaitingPatient.fromJson(Map<String, dynamic> json) {
    return PediatricSurgeryWaitingPatient(
      id: json['id'] as String?,
      name: (json['name'] ?? '') as String,
      age: (json['age'] ?? '') as String,
      diagnosis: (json['diagnosis'] ?? '') as String,
      doctor: _normalizeDoctor((json['doctor'] ?? '') as String),
      date: (json['date'] ?? '') as String,
      priority: (json['priority'] ?? '') as String,
      workflowStage: (json['workflow_stage'] ?? 'waiting') as String,
      phone: (json['phone'] ?? '') as String,
      notes: (json['notes'] ?? '') as String,
      images: (json['images'] as List<dynamic>? ?? const [])
          .whereType<Map>()
          .map((image) => Map<String, dynamic>.from(image))
          .toList(growable: false),
      operationListDate: json['operation_list_date'] as String?,
      callStatus: (json['call_status'] ?? '') as String,
      createdAt: json['created_at'] == null
          ? null
          : DateTime.tryParse(json['created_at'] as String),
      opDetails: (json['op_details'] as List<dynamic>? ?? const [])
          .whereType<Map>()
          .map((entry) => Map<String, dynamic>.from(entry))
          .toList(growable: false),
      hasOpDetailsColumn: json.containsKey('op_details'),
    );
  }

  Map<String, dynamic> toInsertJson() {
    return {
      'name': name,
      'age': age,
      'diagnosis': diagnosis,
      'doctor': doctor,
      'date': date,
      'priority': priority,
      'workflow_stage': workflowStage,
      'phone': phone,
      'notes': notes,
      'images': images,
      'operation_list_date': operationListDate,
      'call_status': callStatus,
      if (opDetails.isNotEmpty) 'op_details': opDetails,
    };
  }

  Map<String, dynamic> toUpdateJson() {
    return {
      'name': name,
      'age': age,
      'diagnosis': diagnosis,
      'doctor': doctor,
      'date': date,
      'priority': priority,
      'workflow_stage': workflowStage,
      'phone': phone,
      'notes': notes,
      'images': images,
      'operation_list_date': operationListDate,
      'call_status': callStatus,
      if (opDetails.isNotEmpty || hasOpDetailsColumn) 'op_details': opDetails,
    };
  }
}

class PediatricSurgeryWaitingRepository {
  PediatricSurgeryWaitingRepository({
    SupabaseClient? client,
    String tableName = 'pediatric_surgery_waiting_patients',
    String imagesBucket = 'pediatric_surgery_patient_images',
    this.listId,
  }) : _clientOverride = client,
       _tableName = tableName,
       _imagesBucket = imagesBucket;

  /// Waiting list of the other medical departments (created by admins).
  PediatricSurgeryWaitingRepository.forList(String this.listId)
    : _clientOverride = null,
      _tableName = 'waiting_list_patients',
      _imagesBucket = 'waiting_list_patient_images';

  /// Set for admin-created lists; `null` for the pediatric surgery list.
  final String? listId;
  final SupabaseClient? _clientOverride;
  final String _tableName;
  final String _imagesBucket;

  SupabaseClient get _client => _clientOverride ?? Supabase.instance.client;

  static const Duration _requestTimeout = Duration(seconds: 45);

  String get _service =>
      listId == null ? 'pediatric_surgery' : 'other_waiting_lists';

  Future<String> get _workspaceId =>
      ServiceAccessRepository(_client).currentWorkspaceId(_service);

  /// Uploads a patient image and returns its storage path.
  Future<String> uploadImage(
    Uint8List bytes,
    String fileName,
    String contentType,
  ) async {
    final safeName = fileName.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
    final service = listId == null
        ? 'pediatric_surgery'
        : 'other_waiting_lists';
    final workspaceId = await ServiceAccessRepository(
      _client,
    ).currentWorkspaceId(service);
    final path =
        'workspaces/$workspaceId/patients/${DateTime.now().microsecondsSinceEpoch}_$safeName';
    return OfflineSyncStore.instance.uploadFile(
      client: _client,
      service: _service,
      workspaceId: workspaceId,
      bucket: _imagesBucket,
      path: path,
      bytes: bytes,
      contentType: contentType,
    );
  }

  Future<String> imageUrl(String path) =>
      _client.storage.from(_imagesBucket).createSignedUrl(path, 60 * 60);

  /// Returns cached bytes when available; `null` means use [imageUrl].
  Future<Uint8List?> memoryImage(String path) async {
    try {
      return await OfflineSyncStore.instance.downloadFile(
        client: _client,
        bucket: _imagesBucket,
        path: path,
      );
    } catch (error) {
      if (OfflineSyncStore.isNetworkError(error)) return null;
      rethrow;
    }
  }

  Future<void> removeImages(List<String> paths) async {
    if (paths.isEmpty) return;
    final workspaceId = paths.first.split('/').length > 1
        ? paths.first.split('/')[1]
        : 'unknown';
    await OfflineSyncStore.instance.removeFiles(
      client: _client,
      service: _service,
      workspaceId: workspaceId,
      bucket: _imagesBucket,
      paths: paths,
    );
  }

  Future<List<PediatricSurgeryWaitingPatient>> fetchPatients() async {
    final workspaceId = await _workspaceId;
    var query = _client.from(_tableName).select();
    final list = listId;
    if (list != null) query = query.eq('list_id', list);
    final rows = await OfflineSyncStore.instance.loadRows(
      client: _client,
      service: _service,
      workspaceId: workspaceId,
      table: _tableName,
      replaceCache: listId == null,
      fetchRemote: () async {
        final response = await query
            .order('date', ascending: true)
            .order('created_at', ascending: true)
            .timeout(_requestTimeout);
        return (response as List<dynamic>)
            .map((row) => Map<String, dynamic>.from(row as Map))
            .toList();
      },
    );

    return rows
        .where((row) => listId == null || row['list_id'] == listId)
        .map(PediatricSurgeryWaitingPatient.fromJson)
        .toList(growable: false)
      ..sort((left, right) {
        final byDate = left.date.compareTo(right.date);
        if (byDate != 0) return byDate;
        return (left.createdAt ?? DateTime(0)).compareTo(
          right.createdAt ?? DateTime(0),
        );
      });
  }

  Future<PediatricSurgeryWaitingPatient> addPatient(
    PediatricSurgeryWaitingPatient patient,
  ) async {
    final response = await OfflineSyncStore.instance.saveRow(
      client: _client,
      service: _service,
      workspaceId: await _workspaceId,
      table: _tableName,
      row: {
        ...patient.toInsertJson(),
        if (listId != null) 'list_id': listId,
        'created_at': DateTime.now().toUtc().toIso8601String(),
      },
    );

    return PediatricSurgeryWaitingPatient.fromJson(response);
  }

  Future<PediatricSurgeryWaitingPatient> updatePatient(
    PediatricSurgeryWaitingPatient patient,
  ) async {
    final id = patient.id;
    if (id == null || id.isEmpty) {
      throw ArgumentError('Patient id is required for updates.');
    }

    final workspaceId = await _workspaceId;
    final response = await OfflineSyncStore.instance.saveRow(
      client: _client,
      service: _service,
      workspaceId: workspaceId,
      table: _tableName,
      row: {...patient.toUpdateJson(), 'id': id},
    );
    return PediatricSurgeryWaitingPatient.fromJson(response);
  }

  Future<void> deletePatient(String id) async {
    await OfflineSyncStore.instance.deleteRow(
      client: _client,
      service: _service,
      workspaceId: await _workspaceId,
      table: _tableName,
      id: id,
    );
  }

  Future<void> deletePatients(List<String> ids) async {
    if (ids.isEmpty) return;
    final workspaceId = await _workspaceId;
    for (final id in ids) {
      await OfflineSyncStore.instance.deleteRow(
        client: _client,
        service: _service,
        workspaceId: workspaceId,
        table: _tableName,
        id: id,
      );
    }
  }

  Future<void> setDoctorForPatients(List<String> ids, String doctor) async {
    if (ids.isEmpty) return;
    final workspaceId = await _workspaceId;
    for (final id in ids) {
      await OfflineSyncStore.instance.updateRow(
        client: _client,
        service: _service,
        workspaceId: workspaceId,
        table: _tableName,
        id: id,
        changes: {'doctor': doctor},
      );
    }
  }
}

class PediatricSurgeryDoctorsRepository {
  PediatricSurgeryDoctorsRepository({SupabaseClient? client})
    : _clientOverride = client,
      listId = null,
      _tableName = 'pediatric_surgery_doctors';

  /// Doctors of an admin-created waiting list.
  PediatricSurgeryDoctorsRepository.forList(String this.listId)
    : _clientOverride = null,
      _tableName = 'waiting_list_doctors';

  final String? listId;
  final SupabaseClient? _clientOverride;
  final String _tableName;

  SupabaseClient get _client => _clientOverride ?? Supabase.instance.client;

  static const Duration _requestTimeout = Duration(seconds: 45);

  Future<List<String>> fetchDoctorNames() async {
    final service = listId == null
        ? 'pediatric_surgery'
        : 'other_waiting_lists';
    final workspaceId = await ServiceAccessRepository(
      _client,
    ).currentWorkspaceId(service);
    var query = _client.from(_tableName).select();
    final list = listId;
    if (list != null) query = query.eq('list_id', list);
    final rows = await OfflineSyncStore.instance.loadRows(
      client: _client,
      service: service,
      workspaceId: workspaceId,
      table: _tableName,
      replaceCache: listId == null,
      fetchRemote: () async {
        final response = await query
            .order('created_at', ascending: true)
            .timeout(_requestTimeout);
        return (response as List<dynamic>)
            .map((row) => Map<String, dynamic>.from(row as Map))
            .toList();
      },
    );
    return rows
        .where((row) => listId == null || row['list_id'] == listId)
        .map((row) => row['name'] as String)
        .toList(growable: false);
  }

  Future<void> addDoctor(String name) async {
    final service = listId == null
        ? 'pediatric_surgery'
        : 'other_waiting_lists';
    await OfflineSyncStore.instance.saveRow(
      client: _client,
      service: service,
      workspaceId: await ServiceAccessRepository(
        _client,
      ).currentWorkspaceId(service),
      table: _tableName,
      row: {
        'name': name,
        if (listId != null) 'list_id': listId,
        'created_at': DateTime.now().toUtc().toIso8601String(),
      },
    );
  }

  /// Throws when nothing was updated, e.g. because the user is not an admin.
  Future<void> renameDoctor(String oldName, String newName) async {
    final service = listId == null
        ? 'pediatric_surgery'
        : 'other_waiting_lists';
    final workspaceId = await ServiceAccessRepository(
      _client,
    ).currentWorkspaceId(service);
    final rows = await _loadDoctorRows(service, workspaceId);
    final existing = rows.where((row) => row['name'] == oldName).firstOrNull;
    if (existing == null) throw StateError('Doctor was not updated.');
    await OfflineSyncStore.instance.saveRow(
      client: _client,
      service: service,
      workspaceId: workspaceId,
      table: _tableName,
      row: {...existing, 'name': newName},
    );
  }

  Future<void> deleteDoctor(String name) async {
    final service = listId == null
        ? 'pediatric_surgery'
        : 'other_waiting_lists';
    final workspaceId = await ServiceAccessRepository(
      _client,
    ).currentWorkspaceId(service);
    final rows = await _loadDoctorRows(service, workspaceId);
    final existing = rows.where((row) => row['name'] == name).firstOrNull;
    if (existing == null) throw StateError('Doctor was not deleted.');
    await OfflineSyncStore.instance.deleteRow(
      client: _client,
      service: service,
      workspaceId: workspaceId,
      table: _tableName,
      id: existing['id'] as String,
    );
  }

  Future<List<Map<String, dynamic>>> _loadDoctorRows(
    String service,
    String workspaceId,
  ) async {
    var query = _client.from(_tableName).select();
    final list = listId;
    if (list != null) query = query.eq('list_id', list);
    return OfflineSyncStore.instance.loadRows(
      client: _client,
      service: service,
      workspaceId: workspaceId,
      table: _tableName,
      replaceCache: listId == null,
      fetchRemote: () async {
        final response = await query
            .order('created_at', ascending: true)
            .timeout(_requestTimeout);
        return (response as List<dynamic>)
            .map((row) => Map<String, dynamic>.from(row as Map))
            .toList();
      },
    );
  }
}

/// In-memory stand-in used in guest mode: nothing is sent to Supabase and
/// everything is lost when the user leaves.
class DemoPediatricSurgeryWaitingRepository
    extends PediatricSurgeryWaitingRepository {
  DemoPediatricSurgeryWaitingRepository();

  final List<PediatricSurgeryWaitingPatient> _patients = [];
  final Map<String, Uint8List> _images = {};
  int _nextId = 1;

  PediatricSurgeryWaitingPatient _build(
    Map<String, dynamic> json,
    String id,
    DateTime createdAt,
  ) => PediatricSurgeryWaitingPatient.fromJson({
    ...json,
    'id': id,
    'created_at': createdAt.toIso8601String(),
  });

  @override
  Future<List<PediatricSurgeryWaitingPatient>> fetchPatients() async {
    final sorted = [..._patients]
      ..sort((a, b) {
        final byDate = a.date.compareTo(b.date);
        if (byDate != 0) return byDate;
        return (a.createdAt ?? DateTime(0)).compareTo(
          b.createdAt ?? DateTime(0),
        );
      });
    return sorted;
  }

  @override
  Future<PediatricSurgeryWaitingPatient> addPatient(
    PediatricSurgeryWaitingPatient patient,
  ) async {
    final saved = _build(
      patient.toInsertJson(),
      'demo-${_nextId++}',
      DateTime.now(),
    );
    _patients.add(saved);
    return saved;
  }

  @override
  Future<PediatricSurgeryWaitingPatient> updatePatient(
    PediatricSurgeryWaitingPatient patient,
  ) async {
    final index = _patients.indexWhere((item) => item.id == patient.id);
    if (index < 0) throw StateError('Patient not found.');
    final saved = _build(
      patient.toUpdateJson(),
      patient.id!,
      _patients[index].createdAt ?? DateTime.now(),
    );
    _patients[index] = saved;
    return saved;
  }

  @override
  Future<void> deletePatient(String id) async =>
      _patients.removeWhere((item) => item.id == id);

  @override
  Future<void> deletePatients(List<String> ids) async =>
      _patients.removeWhere((item) => ids.contains(item.id));

  @override
  Future<void> setDoctorForPatients(List<String> ids, String doctor) async {
    for (var i = 0; i < _patients.length; i++) {
      final patient = _patients[i];
      if (!ids.contains(patient.id)) continue;
      _patients[i] = _build(
        {...patient.toUpdateJson(), 'doctor': doctor},
        patient.id!,
        patient.createdAt ?? DateTime.now(),
      );
    }
  }

  @override
  Future<String> uploadImage(
    Uint8List bytes,
    String fileName,
    String contentType,
  ) async {
    final path = 'demo/${_nextId++}_$fileName';
    _images[path] = bytes;
    return path;
  }

  @override
  Future<String> imageUrl(String path) async => path;

  @override
  Future<Uint8List?> memoryImage(String path) async => _images[path];

  @override
  Future<void> removeImages(List<String> paths) async =>
      paths.forEach(_images.remove);
}

class DemoPediatricSurgeryDoctorsRepository
    extends PediatricSurgeryDoctorsRepository {
  DemoPediatricSurgeryDoctorsRepository({
    List<String> seed = const ['قائمة الطبيب 1', 'قائمة الطبيب 2'],
  }) : _names = [...seed];

  final List<String> _names;

  @override
  Future<List<String>> fetchDoctorNames() async => [..._names];

  @override
  Future<void> addDoctor(String name) async => _names.add(name);

  @override
  Future<void> renameDoctor(String oldName, String newName) async {
    final index = _names.indexOf(oldName);
    if (index >= 0) _names[index] = newName;
  }

  @override
  Future<void> deleteDoctor(String name) async => _names.remove(name);
}

/// A waiting list created by an admin for another medical department.
class WaitingList {
  const WaitingList({required this.id, required this.name});

  factory WaitingList.fromJson(Map<String, dynamic> json) => WaitingList(
    id: json['id'] as String,
    name: (json['name'] ?? '') as String,
  );

  final String id;
  final String name;
}

class WaitingListsRepository {
  WaitingListsRepository({SupabaseClient? client}) : _clientOverride = client;

  final SupabaseClient? _clientOverride;

  SupabaseClient get _client => _clientOverride ?? Supabase.instance.client;

  static const String _tableName = 'waiting_lists';
  static const Duration _requestTimeout = Duration(seconds: 45);

  Future<List<WaitingList>> fetchLists() async {
    final workspaceId = await ServiceAccessRepository(
      _client,
    ).currentWorkspaceId('other_waiting_lists');
    final rows = await OfflineSyncStore.instance.loadRows(
      client: _client,
      service: 'other_waiting_lists',
      workspaceId: workspaceId,
      table: _tableName,
      fetchRemote: () async {
        final response = await _client
            .from(_tableName)
            .select()
            .order('created_at', ascending: true)
            .timeout(_requestTimeout);
        return (response as List<dynamic>)
            .map((row) => Map<String, dynamic>.from(row as Map))
            .toList();
      },
    );
    return rows.map(WaitingList.fromJson).toList(growable: false);
  }

  Future<WaitingList> createList(String name) async {
    final response = await OfflineSyncStore.instance.saveRow(
      client: _client,
      service: 'other_waiting_lists',
      workspaceId: await ServiceAccessRepository(
        _client,
      ).currentWorkspaceId('other_waiting_lists'),
      table: _tableName,
      row: {
        'name': name,
        'created_at': DateTime.now().toUtc().toIso8601String(),
      },
    );
    return WaitingList.fromJson(response);
  }

  Future<void> renameList(String id, String name) async {
    await OfflineSyncStore.instance.updateRow(
      client: _client,
      service: 'other_waiting_lists',
      workspaceId: await ServiceAccessRepository(
        _client,
      ).currentWorkspaceId('other_waiting_lists'),
      table: _tableName,
      id: id,
      changes: {'name': name},
    );
  }

  /// Removes the list; its doctors and patients are deleted with it.
  Future<void> deleteList(String id) async {
    await OfflineSyncStore.instance.deleteRow(
      client: _client,
      service: 'other_waiting_lists',
      workspaceId: await ServiceAccessRepository(
        _client,
      ).currentWorkspaceId('other_waiting_lists'),
      table: _tableName,
      id: id,
    );
  }

  PediatricSurgeryWaitingRepository waitingRepositoryFor(String listId) =>
      PediatricSurgeryWaitingRepository.forList(listId);

  PediatricSurgeryDoctorsRepository doctorsRepositoryFor(String listId) =>
      PediatricSurgeryDoctorsRepository.forList(listId);
}

/// In-memory stand-in used in guest mode.
class DemoWaitingListsRepository extends WaitingListsRepository {
  DemoWaitingListsRepository();

  final List<WaitingList> _lists = [];
  final Map<String, DemoPediatricSurgeryWaitingRepository> _waiting = {};
  final Map<String, DemoPediatricSurgeryDoctorsRepository> _doctors = {};
  int _nextId = 1;

  @override
  Future<List<WaitingList>> fetchLists() async => [..._lists];

  @override
  Future<WaitingList> createList(String name) async {
    final list = WaitingList(id: 'demo-list-${_nextId++}', name: name);
    _lists.add(list);
    return list;
  }

  @override
  Future<void> renameList(String id, String name) async {
    final index = _lists.indexWhere((list) => list.id == id);
    if (index >= 0) _lists[index] = WaitingList(id: id, name: name);
  }

  @override
  Future<void> deleteList(String id) async {
    _lists.removeWhere((list) => list.id == id);
    _waiting.remove(id);
    _doctors.remove(id);
  }

  @override
  PediatricSurgeryWaitingRepository waitingRepositoryFor(String listId) =>
      _waiting.putIfAbsent(listId, DemoPediatricSurgeryWaitingRepository.new);

  @override
  PediatricSurgeryDoctorsRepository doctorsRepositoryFor(String listId) =>
      _doctors.putIfAbsent(
        listId,
        () => DemoPediatricSurgeryDoctorsRepository(seed: const []),
      );
}
