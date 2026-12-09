import 'package:hospmaster/auth/service_access.dart';
import 'package:hospmaster/shared/offline_sync_store.dart';
import 'package:hospmaster/surgery/supabase_config.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Items users add to the patient form dropdowns (diagnosis, doctor, signs...).
/// They are cached in memory and, when Supabase is configured, saved to
/// `custom_field_options` so they show up for every later patient and user.
class CustomFieldOptions {
  CustomFieldOptions._();

  static final CustomFieldOptions instance = CustomFieldOptions._();

  static const String _table = 'custom_field_options';

  final Map<String, List<String>> _options = {};
  final Map<String, Future<void>> _loading = {};
  final Map<String, String> _workspaceIds = {};

  List<String> of(String service, String field) => List.unmodifiable(
    _options[_key(service, _workspaceIds[service] ?? 'guest', field)] ??
        const <String>[],
  );

  /// Loads options for the signed-in user's workspace.
  Future<void> load(String service) {
    if (!SurgerySupabaseConfig.isConfigured) return Future<void>.value();
    return _loading[service] ??= _fetch(
      service,
    ).catchError((_) {}).whenComplete(() => _loading.remove(service));
  }

  Future<void> _fetch(String service) async {
    if (!SurgerySupabaseConfig.isConfigured) return;
    final client = Supabase.instance.client;
    final workspace = await ServiceAccessRepository(
      client,
    ).currentWorkspaceId(service);
    _workspaceIds[service] = workspace;
    final rows = await OfflineSyncStore.instance.loadRows(
      client: client,
      service: service,
      workspaceId: workspace,
      table: _table,
      fetchRemote: () async {
        final response = await client
            .from(_table)
            .select()
            .eq('service', service)
            .order('created_at');
        return response
            .map((row) => Map<String, dynamic>.from(row as Map))
            .toList();
      },
    );
    for (final row in rows) {
      _remember(
        service,
        workspace,
        row['field'] as String,
        row['value'] as String,
      );
    }
  }

  String _key(String service, String workspace, String field) =>
      '$service\u0000$workspace\u0000$field';

  bool _remember(String service, String workspace, String field, String value) {
    final list = _options.putIfAbsent(
      _key(service, workspace, field),
      () => [],
    );
    final key = value.toLowerCase();
    if (list.any((option) => option.toLowerCase() == key)) return false;
    list.add(value);
    return true;
  }

  /// Makes [value] available right away and saves it for later sessions.
  Future<void> add(String service, String field, String value) async {
    final text = value.trim();
    if (text.isEmpty) return;
    await load(service);
    final workspace = _workspaceIds[service] ?? 'guest';
    if (SurgerySupabaseConfig.isConfigured && workspace == 'guest') {
      throw StateError('The service workspace is unavailable.');
    }
    if (!_remember(service, workspace, field, text)) return;
    if (!SurgerySupabaseConfig.isConfigured) return;
    await OfflineSyncStore.instance.saveRow(
      client: Supabase.instance.client,
      service: service,
      workspaceId: workspace,
      table: _table,
      row: {
        'field': field,
        'value': text,
        'service': service,
        'created_at': DateTime.now().toUtc().toIso8601String(),
      },
      upsert: false,
      ignoreUniqueConflicts: true,
    );
  }
}
