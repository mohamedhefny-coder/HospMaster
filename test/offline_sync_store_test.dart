import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:hospmaster/shared/offline_sync_store.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory directory;
  late Box<dynamic> box;
  late OfflineSyncStore store;
  late SupabaseClient client;

  setUp(() async {
    directory = await Directory.systemTemp.createTemp('hospmaster-offline-');
    Hive.init(directory.path);
    box = await Hive.openBox<dynamic>(
      'test-offline-data',
      encryptionCipher: HiveAesCipher(List<int>.filled(32, 7)),
    );
    store = OfflineSyncStore.forTesting(box);
    client = SupabaseClient('https://example.supabase.co', 'test-key');
  });

  tearDown(() async {
    await client.dispose();
    await store.close();
    await directory.delete(recursive: true);
  });

  test(
    'keeps new and edited rows locally when the network is unavailable',
    () async {
      await store.saveRow(
        client: client,
        service: 'general_surgery',
        workspaceId: 'workspace-1',
        table: 'surgery_patients',
        row: {'id': 'patient-1', 'name': 'Patient one'},
      );
      await store.saveRow(
        client: client,
        service: 'general_surgery',
        workspaceId: 'workspace-1',
        table: 'surgery_patients',
        row: {'id': 'patient-1', 'name': 'Updated name'},
      );

      final rows = await store.loadRows(
        client: client,
        service: 'general_surgery',
        workspaceId: 'workspace-1',
        table: 'surgery_patients',
        fetchRemote: () async => throw const SocketException('No internet'),
      );

      expect(rows, hasLength(1));
      expect(rows.single['name'], 'Updated name');
      expect(
        box.keys.whereType<String>().where((key) => key.startsWith('outbox:')),
        hasLength(2),
      );
    },
  );

  test('keeps attachment bytes and queues them for later upload', () async {
    final bytes = Uint8List.fromList([1, 2, 3]);
    const path = 'workspaces/workspace-1/patient-1/photo.jpg';

    await store.uploadFile(
      client: client,
      service: 'general_surgery',
      workspaceId: 'workspace-1',
      bucket: 'surgery_patient_files',
      path: path,
      bytes: bytes,
      contentType: 'image/jpeg',
    );

    expect(
      store.readCachedFile(
        client: client,
        bucket: 'surgery_patient_files',
        path: path,
      ),
      bytes,
    );
    expect(
      await store.downloadFile(
        client: client,
        bucket: 'surgery_patient_files',
        path: path,
      ),
      bytes,
    );
    expect(
      box.keys.whereType<String>().where((key) => key.startsWith('outbox:')),
      hasLength(1),
    );
  });

  test('describes a missing storage image without exposing raw internals', () {
    expect(
      describeMissingStoredImage(
        StorageException(
          'StorageException(message: Object not found, statusCode: 404, '
          'error: NoSuchKey)',
          statusCode: '404',
          error: 'NoSuchKey',
        ),
      ),
      contains('أعد فتح الملف وارفع الصورة مجددًا'),
    );
  });

  test(
    'invalidates cancelled access without removing other workspace data',
    () async {
      await store.putJsonValue(
        client: client,
        key: 'service_access',
        value: {'approved': true},
      );
      await store.cacheWorkspaceId(
        client: client,
        service: 'general_surgery',
        workspaceId: 'workspace-1',
      );
      await store.cacheWorkspaceId(
        client: client,
        service: 'obgyn_clinic',
        workspaceId: 'workspace-2',
      );

      await store.invalidateAccess(client: client, service: 'general_surgery');

      expect(store.getJsonValue(client: client, key: 'service_access'), isNull);
      expect(
        await store.readWorkspaceId(client: client, service: 'general_surgery'),
        isNull,
      );
      expect(
        await store.readWorkspaceId(client: client, service: 'obgyn_clinic'),
        'workspace-2',
      );
    },
  );
}
