import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:hive_ce_flutter/hive_flutter.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

class OfflineSyncStore with WidgetsBindingObserver {
  OfflineSyncStore._();

  @visibleForTesting
  OfflineSyncStore.forTesting(Box<dynamic> box)
    : _box = box,
      _initialized = true;

  static final OfflineSyncStore instance = OfflineSyncStore._();

  static const _boxName = 'hospmaster_offline_data';
  static const _keyName = 'hospmaster_offline_encryption_key';
  static const _secureStorage = FlutterSecureStorage();
  static const _uuid = Uuid();

  late final Box<dynamic> _box;
  SupabaseClient? _client;
  StreamSubscription<List<ConnectivityResult>>? _connectivitySubscription;
  Timer? _retryTimer;
  bool _isSyncing = false;
  bool _initialized = false;
  bool _hasSyncError = false;
  String? _lastSyncError;
  int _sequence = 0;
  StreamSubscription<AuthState>? _authSubscription;
  final Map<String, (String, DateTime)> _recentWorkspaceChecks = {};

  final ValueNotifier<OfflineSyncState> state = ValueNotifier(
    const OfflineSyncState(),
  );

  Future<void> initialize() async {
    if (_initialized) return;

    await Hive.initFlutter();
    var encodedKey = await _secureStorage.read(key: _keyName);
    if (encodedKey == null) {
      final key = List<int>.generate(32, (_) => Random.secure().nextInt(256));
      encodedKey = base64UrlEncode(key);
      await _secureStorage.write(key: _keyName, value: encodedKey);
    }

    final key = base64Url.decode(encodedKey);
    if (key.length != 32) {
      throw StateError('The local data encryption key is invalid.');
    }
    _box = await Hive.openBox<dynamic>(
      _boxName,
      encryptionCipher: HiveAesCipher(key),
    );
    _sequence = _box.get('meta:sequence') as int? ?? 0;
    _initialized = true;
    WidgetsBinding.instance.addObserver(this);
    await _refreshState();
  }

  void startSync(SupabaseClient client) {
    _client = client;
    unawaited(_refreshState());
    _authSubscription ??= client.auth.onAuthStateChange.listen((_) {
      unawaited(syncPending());
    });
    _connectivitySubscription ??= Connectivity().onConnectivityChanged.listen((
      results,
    ) {
      if (results.any((result) => result != ConnectivityResult.none)) {
        unawaited(syncPending());
      }
    });
    _retryTimer ??= Timer.periodic(
      const Duration(seconds: 30),
      (_) => unawaited(syncPending()),
    );
    unawaited(syncPending());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(syncPending());
    }
  }

  String _ownerId(SupabaseClient client) =>
      client.auth.currentUser?.id ?? 'guest';

  String _rowsPrefix({
    required String ownerId,
    required String service,
    required String workspaceId,
    required String table,
  }) => 'rows:$ownerId:$service:$workspaceId:$table:';

  String _rowKey({
    required String ownerId,
    required String service,
    required String workspaceId,
    required String table,
    required String id,
  }) =>
      '${_rowsPrefix(ownerId: ownerId, service: service, workspaceId: workspaceId, table: table)}$id';

  Future<List<Map<String, dynamic>>> loadRows({
    required SupabaseClient client,
    required String service,
    required String workspaceId,
    required String table,
    required Future<List<Map<String, dynamic>>> Function() fetchRemote,
    bool replaceCache = true,
  }) async {
    final ownerId = _ownerId(client);
    final prefix = _rowsPrefix(
      ownerId: ownerId,
      service: service,
      workspaceId: workspaceId,
      table: table,
    );

    try {
      final rows = await fetchRemote();
      if (replaceCache) {
        for (final key in _box.keys.whereType<String>().where(
          (key) => key.startsWith(prefix),
        )) {
          await _box.delete(key);
        }
      }
      for (final row in rows) {
        final id = row['id']?.toString();
        if (id != null && id.isNotEmpty) {
          await _box.put('$prefix$id', Map<String, dynamic>.from(row));
        }
      }
    } catch (error) {
      if (!isNetworkError(error)) rethrow;
    }

    return _mergePendingRows(
      ownerId: ownerId,
      service: service,
      workspaceId: workspaceId,
      table: table,
    );
  }

  Future<Map<String, dynamic>> saveRow({
    required SupabaseClient client,
    required String service,
    required String workspaceId,
    required String table,
    required Map<String, dynamic> row,
    bool upsert = true,
    bool ignoreUniqueConflicts = false,
  }) async {
    final ownerId = _ownerId(client);
    final id = row['id']?.toString();
    final payload = <String, dynamic>{
      ...row,
      'id': id == null || id.isEmpty ? _uuid.v4() : id,
    };
    final queueKey = 'outbox:${_uuid.v4()}';
    final operation = <String, dynamic>{
      'id': queueKey,
      'kind': upsert ? 'row_upsert' : 'row_insert',
      'owner_id': ownerId,
      'service': service,
      'workspace_id': workspaceId,
      'table': table,
      'row': payload,
      'ignore_unique_conflicts': ignoreUniqueConflicts,
      'created_at': DateTime.now().toUtc().toIso8601String(),
    };

    await _enqueue(operation);
    await _box.put(
      _rowKey(
        ownerId: ownerId,
        service: service,
        workspaceId: workspaceId,
        table: table,
        id: payload['id'] as String,
      ),
      payload,
    );
    await _refreshState();
    await syncPending();

    return _readRow(
          ownerId: ownerId,
          service: service,
          workspaceId: workspaceId,
          table: table,
          id: payload['id'] as String,
        ) ??
        payload;
  }

  Future<void> cacheSavedRow({
    required SupabaseClient client,
    required String service,
    required String workspaceId,
    required String table,
    required Map<String, dynamic> row,
  }) async {
    final id = row['id']?.toString();
    if (id == null || id.isEmpty) return;
    await _box.put(
      _rowKey(
        ownerId: _ownerId(client),
        service: service,
        workspaceId: workspaceId,
        table: table,
        id: id,
      ),
      Map<String, dynamic>.from(row),
    );
    await _refreshState();
  }

  Future<void> updateRow({
    required SupabaseClient client,
    required String service,
    required String workspaceId,
    required String table,
    required String id,
    required Map<String, dynamic> changes,
  }) async {
    final ownerId = _ownerId(client);
    final current = _readRow(
      ownerId: ownerId,
      service: service,
      workspaceId: workspaceId,
      table: table,
      id: id,
    );
    final queueKey = 'outbox:${_uuid.v4()}';
    await _enqueue({
      'id': queueKey,
      'kind': 'row_update',
      'owner_id': ownerId,
      'service': service,
      'workspace_id': workspaceId,
      'table': table,
      'row_id': id,
      'changes': changes,
      'created_at': DateTime.now().toUtc().toIso8601String(),
    });
    if (current != null) {
      await _box.put(
        _rowKey(
          ownerId: ownerId,
          service: service,
          workspaceId: workspaceId,
          table: table,
          id: id,
        ),
        {...current, ...changes},
      );
    }
    await _refreshState();
    await syncPending();
  }

  Future<void> deleteRow({
    required SupabaseClient client,
    required String service,
    required String workspaceId,
    required String table,
    required String id,
  }) async {
    final ownerId = _ownerId(client);
    final queueKey = 'outbox:${_uuid.v4()}';
    await _enqueue({
      'id': queueKey,
      'kind': 'row_delete',
      'owner_id': ownerId,
      'service': service,
      'workspace_id': workspaceId,
      'table': table,
      'row_id': id,
      'created_at': DateTime.now().toUtc().toIso8601String(),
    });
    await _box.delete(
      _rowKey(
        ownerId: ownerId,
        service: service,
        workspaceId: workspaceId,
        table: table,
        id: id,
      ),
    );
    await _refreshState();
    await syncPending();
  }

  Future<String> uploadFile({
    required SupabaseClient client,
    required String service,
    required String workspaceId,
    required String bucket,
    required String path,
    required Uint8List bytes,
    required String contentType,
  }) async {
    final ownerId = _ownerId(client);
    final queueKey = 'outbox:${_uuid.v4()}';
    await _enqueue({
      'id': queueKey,
      'kind': 'file_upload',
      'owner_id': ownerId,
      'service': service,
      'workspace_id': workspaceId,
      'bucket': bucket,
      'path': path,
      'bytes': bytes,
      'content_type': contentType,
      'created_at': DateTime.now().toUtc().toIso8601String(),
    });
    await _box.put('file:$ownerId:$bucket:$path', bytes);
    await _refreshState();

    // The first save must not depend on the outbox worker winning a race with
    // the UI. A signed-in upload is sent immediately; only connectivity
    // failures are left in the outbox for retry.
    if (client.auth.currentUser != null) {
      try {
        await client.storage
            .from(bucket)
            .uploadBinary(
              path,
              bytes,
              fileOptions: FileOptions(contentType: contentType, upsert: true),
            )
            .timeout(const Duration(seconds: 45));
        await _box.delete(queueKey);
        await _refreshState();
        return path;
      } on Object catch (error) {
        if (!isNetworkError(error)) {
          await _box.delete(queueKey);
          await _box.delete('file:$ownerId:$bucket:$path');
          await _refreshState();
          rethrow;
        }
      }
    }

    await syncPending();
    return path;
  }

  Future<Uint8List> downloadFile({
    required SupabaseClient client,
    required String bucket,
    required String path,
  }) async {
    final ownerId = _ownerId(client);
    final cacheKey = 'file:$ownerId:$bucket:$path';
    final cached = readCachedFile(client: client, bucket: bucket, path: path);
    if (cached != null) return cached;

    try {
      final bytes = await client.storage.from(bucket).download(path);
      await _box.put(cacheKey, bytes);
      return bytes;
    } catch (error) {
      final afterFailure = readCachedFile(
        client: client,
        bucket: bucket,
        path: path,
      );
      if (afterFailure != null) return afterFailure;
      if (!isNetworkError(error)) rethrow;
      rethrow;
    }
  }

  Uint8List? readCachedFile({
    required SupabaseClient client,
    required String bucket,
    required String path,
  }) {
    final cached = _box.get('file:${_ownerId(client)}:$bucket:$path');
    if (cached is Uint8List) return cached;
    if (cached is List<int>) return Uint8List.fromList(cached);
    return null;
  }

  Future<void> removeFiles({
    required SupabaseClient client,
    required String service,
    required String workspaceId,
    required String bucket,
    required List<String> paths,
  }) async {
    if (paths.isEmpty) return;
    final ownerId = _ownerId(client);
    final queueKey = 'outbox:${_uuid.v4()}';
    await _enqueue({
      'id': queueKey,
      'kind': 'file_delete',
      'owner_id': ownerId,
      'service': service,
      'workspace_id': workspaceId,
      'bucket': bucket,
      'paths': paths,
      'created_at': DateTime.now().toUtc().toIso8601String(),
    });
    for (final path in paths) {
      await _box.delete('file:$ownerId:$bucket:$path');
    }
    await _refreshState();
    await syncPending();
  }

  Future<String?> readWorkspaceId({
    required SupabaseClient client,
    required String service,
  }) async => _box.get('workspace:${_ownerId(client)}:$service') as String?;

  Future<void> cacheWorkspaceId({
    required SupabaseClient client,
    required String service,
    required String workspaceId,
  }) async {
    await _box.put('workspace:${_ownerId(client)}:$service', workspaceId);
    _recentWorkspaceChecks['${_ownerId(client)}:$service'] = (
      workspaceId,
      DateTime.now(),
    );
  }

  Future<void> invalidateAccess({
    required SupabaseClient client,
    required String service,
  }) async {
    final ownerId = _ownerId(client);
    await _box.delete('value:$ownerId:service_access');
    await _box.delete('workspace:$ownerId:$service');
    _recentWorkspaceChecks.remove('$ownerId:$service');
  }

  Future<void> putJsonValue({
    required SupabaseClient client,
    required String key,
    required Map<String, dynamic> value,
  }) async {
    await _box.put('value:${_ownerId(client)}:$key', value);
  }

  Map<String, dynamic>? getJsonValue({
    required SupabaseClient client,
    required String key,
  }) {
    final value = _box.get('value:${_ownerId(client)}:$key');
    return value is Map ? Map<String, dynamic>.from(value) : null;
  }

  Future<List<Map<String, dynamic>>> _mergePendingRows({
    required String ownerId,
    required String service,
    required String workspaceId,
    required String table,
  }) async {
    final prefix = _rowsPrefix(
      ownerId: ownerId,
      service: service,
      workspaceId: workspaceId,
      table: table,
    );
    final rows = <String, Map<String, dynamic>>{
      for (final key in _box.keys.whereType<String>().where(
        (key) => key.startsWith(prefix),
      ))
        key.substring(prefix.length): Map<String, dynamic>.from(
          _box.get(key) as Map,
        ),
    };
    final pending =
        _pendingOperations
            .where(
              (operation) =>
                  operation['owner_id'] == ownerId &&
                  operation['service'] == service &&
                  operation['workspace_id'] == workspaceId &&
                  operation['table'] == table,
            )
            .toList()
          ..sort(_compareOperations);
    for (final operation in pending) {
      if (operation['kind'] == 'row_delete') {
        rows.remove(operation['row_id']);
      } else if (operation['kind'] == 'row_update') {
        final changes = Map<String, dynamic>.from(operation['changes'] as Map);
        final id = operation['row_id'] as String;
        if (rows.containsKey(id)) rows[id] = {...rows[id]!, ...changes};
      } else if (operation['row'] case final Map row) {
        rows[row['id'].toString()] = Map<String, dynamic>.from(row);
      }
    }
    return rows.values.toList(growable: false);
  }

  Map<String, dynamic>? _readRow({
    required String ownerId,
    required String service,
    required String workspaceId,
    required String table,
    required String id,
  }) {
    final row = _box.get(
      _rowKey(
        ownerId: ownerId,
        service: service,
        workspaceId: workspaceId,
        table: table,
        id: id,
      ),
    );
    return row is Map ? Map<String, dynamic>.from(row) : null;
  }

  List<Map<String, dynamic>> get _pendingOperations => [
    for (final key in _box.keys.whereType<String>())
      if (key.startsWith('outbox:') && _box.get(key) is Map)
        Map<String, dynamic>.from(_box.get(key) as Map),
  ];

  Future<void> _enqueue(Map<String, dynamic> operation) async {
    final previous = _box.get('meta:sequence') as int? ?? 0;
    final sequence = max(
      DateTime.now().microsecondsSinceEpoch,
      max(previous, _sequence) + 1,
    );
    _sequence = sequence;
    operation['sequence'] = sequence;
    await _box.put('meta:sequence', sequence);
    await _box.put(operation['id'], operation);
  }

  Future<void> syncPending() async {
    final client = _client;
    if (!_initialized || _isSyncing || client == null) return;
    final userId = client.auth.currentUser?.id;
    if (userId == null) return;

    _isSyncing = true;
    try {
      final operations =
          _pendingOperations
              .where((operation) => operation['owner_id'] == userId)
              .toList()
            ..sort(_compareOperations);
      final workspaces = <String, Object?>{};
      for (final operation in operations) {
        try {
          final service = operation['service'] as String;
          if (service != 'file_storage') {
            if (!workspaces.containsKey(service)) {
              final recent = _recentWorkspaceChecks['$userId:$service'];
              if (recent != null &&
                  DateTime.now().difference(recent.$2) <
                      const Duration(seconds: 5)) {
                workspaces[service] = recent.$1;
              } else {
                workspaces[service] = await client
                    .rpc('current_workspace_id', params: {'p_service': service})
                    .timeout(const Duration(seconds: 45));
              }
            }
            if (workspaces[service] != operation['workspace_id']) {
              _hasSyncError = true;
              _lastSyncError = 'workspace mismatch';
              continue;
            }
          }
          await _sendOperation(client, operation);
          await _box.delete(operation['id']);
        } catch (error) {
          _hasSyncError = true;
          _lastSyncError = error is PostgrestException
              ? '${error.code ?? ''} ${error.message}'.trim()
              : error.toString();
          break;
        }
      }
      if (_pendingOperations.every(
        (operation) => operation['owner_id'] != userId,
      )) {
        _hasSyncError = false;
      }
    } finally {
      _isSyncing = false;
      await _refreshState();
    }
  }

  Future<void> _sendOperation(
    SupabaseClient client,
    Map<String, dynamic> operation,
  ) async {
    switch (operation['kind']) {
      case 'row_upsert':
        final row = Map<String, dynamic>.from(operation['row'] as Map);
        final saved = await client
            .from(operation['table'] as String)
            .upsert(row, onConflict: 'id')
            .select()
            .single();
        final cacheKey = _rowKey(
          ownerId: operation['owner_id'] as String,
          service: operation['service'] as String,
          workspaceId: operation['workspace_id'] as String,
          table: operation['table'] as String,
          id: row['id'] as String,
        );
        await _box.put(cacheKey, Map<String, dynamic>.from(saved));
        break;
      case 'row_insert':
        final row = Map<String, dynamic>.from(operation['row'] as Map);
        try {
          await client.from(operation['table'] as String).insert(row);
        } on PostgrestException catch (error) {
          if (error.code != '23505') rethrow;
          if (operation['ignore_unique_conflicts'] == true) break;
          final existing = await client
              .from(operation['table'] as String)
              .select('id')
              .eq('id', row['id'] as String)
              .maybeSingle();
          if (existing == null) rethrow;
        }
        break;
      case 'row_delete':
        await client
            .from(operation['table'] as String)
            .delete()
            .eq('id', operation['row_id'] as String);
        break;
      case 'row_update':
        await client
            .from(operation['table'] as String)
            .update(Map<String, dynamic>.from(operation['changes'] as Map))
            .eq('id', operation['row_id'] as String);
        break;
      case 'file_upload':
        final bytes = operation['bytes'];
        await client.storage
            .from(operation['bucket'] as String)
            .uploadBinary(
              operation['path'] as String,
              bytes is Uint8List
                  ? bytes
                  : Uint8List.fromList(bytes as List<int>),
              fileOptions: FileOptions(
                contentType: operation['content_type'] as String,
                upsert: true,
              ),
            );
        break;
      case 'file_delete':
        await client.storage
            .from(operation['bucket'] as String)
            .remove((operation['paths'] as List).cast<String>());
        break;
    }
  }

  Future<void> _refreshState() async {
    if (!_initialized) return;
    final ownerId = _client?.auth.currentUser?.id;
    final pendingCount = ownerId == null
        ? 0
        : _pendingOperations
              .where((operation) => operation['owner_id'] == ownerId)
              .length;
    state.value = OfflineSyncState(
      pendingCount: pendingCount,
      hasError: _hasSyncError,
      errorMessage: _hasSyncError ? _lastSyncError : null,
    );
  }

  static int _compareOperations(
    Map<String, dynamic> left,
    Map<String, dynamic> right,
  ) => (left['sequence'] as int).compareTo(right['sequence'] as int);

  static bool isNetworkError(Object error) {
    if (error is TimeoutException) return true;
    final message = error.toString().toLowerCase();
    return [
      'socketexception',
      'failed host lookup',
      'network is unreachable',
      'connection refused',
      'connection reset',
      'connection timed out',
      'xmlhttprequest error',
      'failed to fetch',
      'clientexception',
      'networkerror',
      'timed out',
      'statuscode: 502',
      'statuscode: 503',
      'statuscode: 504',
    ].any(message.contains);
  }

  Future<void> close() async {
    await _connectivitySubscription?.cancel();
    await _authSubscription?.cancel();
    _retryTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    await _box.close();
    state.dispose();
  }
}

String? describeMissingStoredImage(Object error) {
  final message = error.toString().toLowerCase();
  if (message.contains('nosuchkey') ||
      message.contains('object not found') ||
      (message.contains('storageexception') &&
          message.contains('statuscode: 404'))) {
    return 'الصورة لم تعد موجودة في التخزين السحابي. أعد فتح الملف وارفع '
        'الصورة مجددًا بعد التأكد من اكتمال المزامنة.';
  }
  return null;
}

class OfflineSyncState {
  const OfflineSyncState({
    this.pendingCount = 0,
    this.hasError = false,
    this.errorMessage,
  });

  final int pendingCount;
  final bool hasError;
  final String? errorMessage;
}
