import 'package:flutter/material.dart';
import 'package:hospmaster/shared/offline_sync_store.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// A service a subscriber can request. [key] matches `service_access.service`.
class HospService {
  const HospService._({
    required this.key,
    required this.arabicName,
    required this.englishName,
    required this.icon,
    this.departmentKey,
    this.isSurgicalDepartment = false,
  });

  static const generalSurgery = HospService._(
    key: 'general_surgery',
    arabicName: 'الجراحة العامة',
    englishName: 'General Surgery',
    icon: Icons.local_hospital_outlined,
    departmentKey: 'general',
    isSurgicalDepartment: true,
  );
  static const oncologySurgery = HospService._(
    key: 'oncology_surgery',
    arabicName: 'جراحة الأورام',
    englishName: 'Oncology Surgery',
    icon: Icons.healing_outlined,
    departmentKey: 'oncology',
    isSurgicalDepartment: true,
  );
  static const pediatricSurgery = HospService._(
    key: 'pediatric_surgery',
    arabicName: 'جراحة الأطفال',
    englishName: 'Pediatric Surgery',
    icon: Icons.child_care_outlined,
    departmentKey: 'pediatric',
    isSurgicalDepartment: true,
  );
  static const neurosurgery = HospService._(
    key: 'neurosurgery',
    arabicName: 'جراحة المخ والأعصاب',
    englishName: 'Neurosurgery',
    icon: Icons.psychology_outlined,
    departmentKey: 'neurosurgery',
    isSurgicalDepartment: true,
  );
  static const orthopedicSurgery = HospService._(
    key: 'orthopedic_surgery',
    arabicName: 'جراحة العظام',
    englishName: 'Orthopedic Surgery',
    icon: Icons.accessibility_new_rounded,
    departmentKey: 'orthopedic',
    isSurgicalDepartment: true,
  );
  static const urologySurgery = HospService._(
    key: 'urology_surgery',
    arabicName: 'جراحة المسالك البولية',
    englishName: 'Urology',
    icon: Icons.water_drop_outlined,
    departmentKey: 'urology',
    isSurgicalDepartment: true,
  );
  static const vascularSurgery = HospService._(
    key: 'vascular_surgery',
    arabicName: 'جراحة الأوعية الدموية',
    englishName: 'Vascular Surgery',
    icon: Icons.bloodtype_outlined,
    departmentKey: 'vascular',
    isSurgicalDepartment: true,
  );
  static const cardiothoracicSurgery = HospService._(
    key: 'cardiothoracic_surgery',
    arabicName: 'جراحة القلب والصدر',
    englishName: 'Cardiothoracic Surgery',
    icon: Icons.favorite_border_rounded,
    departmentKey: 'cardiothoracic',
    isSurgicalDepartment: true,
  );
  static const plasticSurgery = HospService._(
    key: 'plastic_surgery',
    arabicName: 'جراحة التجميل',
    englishName: 'Plastic Surgery',
    icon: Icons.face_retouching_natural_outlined,
    departmentKey: 'plastic',
    isSurgicalDepartment: true,
  );
  static const entSurgery = HospService._(
    key: 'ent_surgery',
    arabicName: 'جراحة الأنف والأذن والحنجرة',
    englishName: 'ENT Surgery',
    icon: Icons.hearing_outlined,
    departmentKey: 'ent',
    isSurgicalDepartment: true,
  );
  static const ophthalmologySurgery = HospService._(
    key: 'ophthalmology_surgery',
    arabicName: 'جراحة العيون',
    englishName: 'Ophthalmology',
    icon: Icons.visibility_outlined,
    departmentKey: 'ophthalmology',
    isSurgicalDepartment: true,
  );
  static const maxillofacialSurgery = HospService._(
    key: 'maxillofacial_surgery',
    arabicName: 'جراحة الوجه والفكين',
    englishName: 'Maxillofacial Surgery',
    icon: Icons.face_outlined,
    departmentKey: 'maxillofacial',
    isSurgicalDepartment: true,
  );
  static const obgynClinic = HospService._(
    key: 'obgyn_clinic',
    arabicName: 'عيادة النسا والتوليد',
    englishName: 'Obstetrics & Gynecology Clinic',
    icon: Icons.pregnant_woman_rounded,
  );
  static const pediatricsClinic = HospService._(
    key: 'pediatrics_clinic',
    arabicName: 'عيادة الأطفال',
    englishName: 'Pediatrics Clinic',
    icon: Icons.child_care_rounded,
  );
  static const bariatricSurgeryClinic = HospService._(
    key: 'bariatric_surgery_clinic',
    arabicName: 'عيادة جراحات السمنة',
    englishName: 'Bariatric Surgery Clinic',
    icon: Icons.monitor_weight_outlined,
  );
  static const internalMedicineClinic = HospService._(
    key: 'internal_medicine_clinic',
    arabicName: 'عيادة الباطنة',
    englishName: 'Internal Medicine Clinic',
    icon: Icons.medical_services_outlined,
  );
  static const nutritionClinic = HospService._(
    key: 'nutrition_clinic',
    arabicName: 'عيادة التغذية',
    englishName: 'Nutrition Clinic',
    icon: Icons.restaurant_menu_outlined,
  );
  static const plasticSurgeryClinic = HospService._(
    key: 'plastic_surgery_clinic',
    arabicName: 'عيادة جراحة التجميل',
    englishName: 'Plastic Surgery Clinic',
    icon: Icons.face_retouching_natural_outlined,
  );
  static const cardiovascularClinic = HospService._(
    key: 'cardiovascular_clinic',
    arabicName: 'عيادة القلب والأوعية الدموية',
    englishName: 'Cardiovascular Clinic',
    icon: Icons.favorite_border_rounded,
  );
  static const vascularSurgeryClinic = HospService._(
    key: 'vascular_surgery_clinic',
    arabicName: 'عيادة جراحة الأوعية الدموية',
    englishName: 'Vascular Surgery Clinic',
    icon: Icons.bloodtype_outlined,
  );
  static const dermatologyClinic = HospService._(
    key: 'dermatology_clinic',
    arabicName: 'عيادة الجلدية',
    englishName: 'Dermatology Clinic',
    icon: Icons.spa_outlined,
  );
  static const neurosurgeryClinic = HospService._(
    key: 'neurosurgery_clinic',
    arabicName: 'عيادة جراحة المخ والأعصاب',
    englishName: 'Neurosurgery Clinic',
    icon: Icons.psychology_outlined,
  );
  static const otherWaitingLists = HospService._(
    key: 'other_waiting_lists',
    arabicName: 'قوائم انتظار الأقسام الأخرى',
    englishName: 'Other Departments Waiting Lists',
    icon: Icons.format_list_numbered_rounded,
  );

  static const values = <HospService>[
    generalSurgery,
    oncologySurgery,
    pediatricSurgery,
    neurosurgery,
    orthopedicSurgery,
    urologySurgery,
    vascularSurgery,
    cardiothoracicSurgery,
    plasticSurgery,
    entSurgery,
    ophthalmologySurgery,
    maxillofacialSurgery,
    obgynClinic,
    pediatricsClinic,
    bariatricSurgeryClinic,
    internalMedicineClinic,
    nutritionClinic,
    plasticSurgeryClinic,
    cardiovascularClinic,
    vascularSurgeryClinic,
    dermatologyClinic,
    neurosurgeryClinic,
    otherWaitingLists,
  ];

  static const surgicalDepartments = <HospService>[
    generalSurgery,
    oncologySurgery,
    pediatricSurgery,
    neurosurgery,
    orthopedicSurgery,
    urologySurgery,
    vascularSurgery,
    cardiothoracicSurgery,
    plasticSurgery,
    entSurgery,
    ophthalmologySurgery,
    maxillofacialSurgery,
  ];

  static String customDepartmentKey(String id) => 'surgery_department_$id';

  static String serviceKeyForDepartment(String department) {
    for (final service in surgicalDepartments) {
      if (service.departmentKey == department) return service.key;
    }
    return customDepartmentKey(department);
  }

  factory HospService.customDepartment({
    required String id,
    required String name,
  }) => HospService._(
    key: customDepartmentKey(id),
    arabicName: name,
    englishName: name,
    icon: Icons.medical_services_outlined,
    departmentKey: id,
    isSurgicalDepartment: true,
  );

  HospService withDisplayName(String name) => HospService._(
    key: key,
    arabicName: name,
    englishName: name,
    icon: icon,
    departmentKey: departmentKey,
    isSurgicalDepartment: isSurgicalDepartment,
  );

  final String key;
  final String arabicName;
  final String englishName;
  final IconData icon;
  final String? departmentKey;
  final bool isSurgicalDepartment;

  String label(bool isArabic) => isArabic ? arabicName : englishName;

  static HospService? fromKey(
    String key, {
    Iterable<HospService> additionalServices = const [],
  }) {
    for (final service in [...values, ...additionalServices]) {
      if (service.key == key) return service;
    }
    return null;
  }

  @override
  bool operator ==(Object other) => other is HospService && other.key == key;

  @override
  int get hashCode => key.hashCode;
}

/// The kind of facility a subscriber manages. Requests are grouped by it so
/// the admin can review each kind separately.
enum ServiceCategory {
  hospital(
    Icons.local_hospital_rounded,
    'إدارة مستشفيات',
    'Hospital management',
  ),
  clinic(Icons.medical_services_rounded, 'إدارة عيادات', 'Clinic management'),
  medicalCenter(
    Icons.domain_rounded,
    'إدارة مراكز طبية',
    'Medical center management',
  );

  const ServiceCategory(this.icon, this.arabicName, this.englishName);

  final IconData icon;
  final String arabicName;
  final String englishName;

  String label(bool isArabic) => isArabic ? arabicName : englishName;

  /// Hospitals: surgical departments and waiting lists. Clinics: specialty
  /// clinics. Medical centers: clinics and waiting lists.
  bool includes(HospService service) {
    final isWaitingList = service == HospService.otherWaitingLists;
    return switch (this) {
      hospital => service.isSurgicalDepartment || isWaitingList,
      clinic => !service.isSurgicalDepartment && !isWaitingList,
      medicalCenter => !service.isSurgicalDepartment,
    };
  }
}

class SurgeryDepartmentService {
  const SurgeryDepartmentService({required this.id, required this.name});

  factory SurgeryDepartmentService.fromRow(Map<String, dynamic> row) =>
      SurgeryDepartmentService(
        id: row['id'] as String,
        name: row['name'] as String,
      );

  final String id;
  final String name;

  HospService get service => HospService.customDepartment(id: id, name: name);
}

enum AccessStatus {
  pending,
  approved,
  rejected;

  static AccessStatus fromKey(String key) => values.firstWhere(
    (status) => status.name == key,
    orElse: () => AccessStatus.pending,
  );

  String label(bool isArabic) => switch (this) {
    pending => isArabic ? 'قيد المراجعة' : 'Pending',
    approved => isArabic ? 'مقبول' : 'Approved',
    rejected => isArabic ? 'مرفوض' : 'Rejected',
  };
}

class ServiceAccessEntry {
  const ServiceAccessEntry({
    required this.id,
    required this.email,
    required this.service,
    required this.status,
    this.userId,
    this.requestedAt,
    this.decidedAt,
    this.workspaceJoinedAt,
    this.workspaceId,
    this.workspaceCode,
    this.workspaceName,
    this.requesterName,
    this.adminReply,
    this.repliedAt,
  });

  factory ServiceAccessEntry.fromRow(
    Map<String, dynamic> row, {
    Iterable<HospService> availableServices = HospService.values,
  }) {
    return ServiceAccessEntry(
      requesterName: row['requester_name'] as String?,
      adminReply: row['admin_reply'] as String?,
      repliedAt: DateTime.tryParse(row['replied_at'] as String? ?? ''),
      id: row['id'] as String,
      userId: row['user_id'] as String?,
      email: (row['email'] as String? ?? '').toLowerCase(),
      service: HospService.fromKey(
        row['service'] as String? ?? '',
        additionalServices: availableServices,
      ),
      status: AccessStatus.fromKey(row['status'] as String? ?? ''),
      requestedAt: DateTime.tryParse(row['requested_at'] as String? ?? ''),
      decidedAt: DateTime.tryParse(row['decided_at'] as String? ?? ''),
      workspaceJoinedAt: DateTime.tryParse(
        row['workspace_joined_at'] as String? ?? '',
      ),
      workspaceId: row['workspace_id'] as String?,
      workspaceCode: (row['service_workspaces'] as Map?)?['code'] as String?,
      workspaceName:
          (row['service_workspaces'] as Map?)?['display_name'] as String?,
    );
  }

  final String id;
  final String? userId;
  final String email;
  final HospService? service;
  final AccessStatus status;
  final DateTime? requestedAt;
  final DateTime? decidedAt;
  final DateTime? workspaceJoinedAt;
  final String? workspaceId;
  final String? workspaceCode;
  final String? workspaceName;
  final String? requesterName;
  final String? adminReply;
  final DateTime? repliedAt;
}

/// The reply the admin sends when a request needs a subscription first.
String contactReplyText(bool isArabic) => isArabic
    ? 'تواصل معنا لتفعيل اشتراكك'
    : 'Contact us to activate your subscription';

class ServiceWorkspace {
  const ServiceWorkspace({
    required this.id,
    required this.service,
    required this.code,
    this.displayName = '',
    this.isLegacy = false,
  });

  factory ServiceWorkspace.fromRow(Map<String, dynamic> row) =>
      ServiceWorkspace(
        id: row['id'] as String,
        service: row['service'] as String,
        code: row['code'] as String,
        displayName: row['display_name'] as String? ?? '',
        isLegacy: row['is_legacy'] as bool? ?? false,
      );

  final String id;
  final String service;
  final String code;
  final String displayName;
  final bool isLegacy;
}

class ServiceWorkspaceAssignment {
  const ServiceWorkspaceAssignment({
    required this.service,
    this.workspaceId,
    this.displayName,
  });

  final HospService service;
  final String? workspaceId;
  final String? displayName;
}

/// A registered account as listed for admins.
class RegisteredUser {
  const RegisteredUser({
    required this.userId,
    required this.email,
    this.lastSeen,
    this.fullName,
    this.phone,
    this.provider,
    this.createdAt,
    this.suspended = false,
  });

  factory RegisteredUser.fromRow(Map<String, dynamic> row) {
    return RegisteredUser(
      userId: row['user_id'] as String,
      email: (row['email'] as String? ?? '').toLowerCase(),
      lastSeen: DateTime.tryParse(row['last_seen_at'] as String? ?? ''),
      fullName: row['full_name'] as String?,
      phone: row['phone'] as String?,
      provider: row['provider'] as String?,
      createdAt: DateTime.tryParse(row['created_at'] as String? ?? ''),
      suspended: row['suspended'] == true,
    );
  }

  final String userId;
  final String email;
  final DateTime? lastSeen;
  final String? fullName;
  final String? phone;
  final String? provider;
  final DateTime? createdAt;
  final bool suspended;
}

/// Human readable "last seen" text, e.g. "منذ 5 دقيقة" / "5 min ago".
String formatLastSeen(DateTime? lastSeen, bool isArabic, {DateTime? now}) {
  if (lastSeen == null) return isArabic ? 'لم يظهر بعد' : 'Never seen';
  final diff = (now ?? DateTime.now()).difference(lastSeen);
  if (diff.inMinutes < 1) return isArabic ? 'متصل الآن' : 'Online now';
  if (diff.inMinutes < 60) {
    return isArabic
        ? 'منذ ${diff.inMinutes} دقيقة'
        : '${diff.inMinutes} min ago';
  }
  if (diff.inHours < 24) {
    return isArabic ? 'منذ ${diff.inHours} ساعة' : '${diff.inHours} h ago';
  }
  if (diff.inDays < 30) {
    return isArabic ? 'منذ ${diff.inDays} يوم' : '${diff.inDays} d ago';
  }
  final local = lastSeen.toLocal();
  String two(int v) => v.toString().padLeft(2, '0');
  return '${local.year}-${two(local.month)}-${two(local.day)}';
}

class WorkspaceMember {
  const WorkspaceMember({
    required this.accessId,
    required this.email,
    required this.isOwner,
    required this.isMe,
    required this.canViewAccounts,
    this.fullName,
  });

  factory WorkspaceMember.fromRow(Map<String, dynamic> row) => WorkspaceMember(
    accessId: row['access_id'].toString(),
    email: row['email'] as String? ?? '',
    fullName: row['full_name'] as String?,
    isOwner: row['is_owner'] as bool? ?? false,
    isMe: row['is_me'] as bool? ?? false,
    canViewAccounts: row['can_view_accounts'] == true,
  );

  final String accessId;
  final String email;
  final String? fullName;
  final bool isOwner;
  final bool isMe;
  final bool canViewAccounts;
}

class AccountManagementRequest {
  const AccountManagementRequest({
    required this.id,
    required this.email,
    required this.kind,
    required this.status,
    this.accessId,
    this.service,
    this.requestedAt,
  });

  factory AccountManagementRequest.fromRow(Map<String, dynamic> row) =>
      AccountManagementRequest(
        id: row['id'] as String,
        email: row['email'] as String,
        kind: row['kind'] as String,
        status: row['status'] as String,
        accessId: row['access_id'] as String?,
        service: row['service'] as String?,
        requestedAt: DateTime.tryParse(row['requested_at'] as String? ?? ''),
      );

  final String id;
  final String email;
  final String kind;
  final String status;
  final String? accessId;
  final String? service;
  final DateTime? requestedAt;
}

/// What the signed-in user is allowed to open.
class ServiceAccess {
  const ServiceAccess({
    required this.isAdmin,
    required this.statuses,
    this.availableServices = HospService.values,
    this.workspaceIds = const {},
    this.workspaceCodes = const {},
    this.replies = const {},
  });

  factory ServiceAccess.forUser(
    Iterable<ServiceAccessEntry> entries, {
    required bool isAdmin,
    required String? userId,
    required String? email,
    Iterable<HospService> availableServices = HospService.values,
  }) {
    final mail = email?.toLowerCase();
    final statuses = <HospService, AccessStatus>{};
    final workspaceIds = <HospService, String>{};
    final workspaceCodes = <HospService, String>{};
    final replies = <HospService, String>{};
    for (final entry in entries) {
      final service = entry.service;
      if (service == null) continue;
      final mine =
          (userId != null && entry.userId == userId) || entry.email == mail;
      if (mine) {
        final displayName = entry.workspaceName?.trim() ?? '';
        final accessService = displayName.isEmpty
            ? service
            : service.withDisplayName(displayName);
        statuses[accessService] = entry.status;
        if (entry.status == AccessStatus.pending &&
            entry.adminReply?.trim().isNotEmpty == true) {
          replies[accessService] = entry.adminReply!.trim();
        }
        if (entry.status == AccessStatus.approved) {
          if (entry.workspaceId case final id?) {
            workspaceIds[accessService] = id;
          }
          if (entry.workspaceCode case final code?) {
            workspaceCodes[accessService] = code;
          }
        }
      }
    }
    final services = List<HospService>.unmodifiable(availableServices);
    if (isAdmin) {
      for (final service in services) {
        statuses[service] = AccessStatus.approved;
      }
    }
    return ServiceAccess(
      isAdmin: isAdmin,
      statuses: statuses,
      availableServices: services,
      workspaceIds: workspaceIds,
      workspaceCodes: workspaceCodes,
      replies: replies,
    );
  }

  final bool isAdmin;
  final Map<HospService, AccessStatus> statuses;
  final List<HospService> availableServices;
  final Map<HospService, String> workspaceIds;
  final Map<HospService, String> workspaceCodes;
  final Map<HospService, String> replies;

  Set<HospService> get approved => {
    for (final entry in statuses.entries)
      if (entry.value == AccessStatus.approved) entry.key,
  };

  bool get hasAccess => approved.isNotEmpty;
}

class ServiceAccessRepository {
  ServiceAccessRepository([SupabaseClient? client])
    : _client = client ?? Supabase.instance.client;

  static const _table = 'service_access';
  static const _departmentsTable = 'surgery_departments';

  final SupabaseClient _client;

  User? get _user => _client.auth.currentUser;
  User? get currentUser => _user;

  Future<void> signOut() => _client.auth.signOut();

  Future<List<SurgeryDepartmentService>> listSurgeryDepartments() async {
    final rows = await _client
        .from(_departmentsTable)
        .select('id, name')
        .order('name');
    return [
      for (final row in rows)
        SurgeryDepartmentService.fromRow(Map<String, dynamic>.from(row as Map)),
    ];
  }

  Future<List<HospService>> listServices() async => [
    ...HospService.values,
    for (final department in await listSurgeryDepartments()) department.service,
  ];

  Future<SurgeryDepartmentService> createSurgeryDepartment(String name) async {
    final row = await _client
        .from(_departmentsTable)
        .insert({'name': name.trim()})
        .select('id, name')
        .single();
    return SurgeryDepartmentService.fromRow(Map<String, dynamic>.from(row));
  }

  Future<List<ServiceAccessEntry>> _select(
    Iterable<HospService> availableServices,
  ) async {
    final rows = await _client
        .from(_table)
        .select(
          '*, service_workspaces!service_access_workspace_id_fkey(code, display_name)',
        )
        .order('requested_at', ascending: false);
    return rows
        .map(
          (row) => ServiceAccessEntry.fromRow(
            Map<String, dynamic>.from(row as Map),
            availableServices: availableServices,
          ),
        )
        .toList();
  }

  Future<ServiceAccess> loadMine() async {
    final user = _user;
    try {
      final services = await listServices();
      if (user?.appMetadata['role'] == 'admin') {
        await _client.rpc(
          'ensure_admin_service_workspaces',
          params: {
            'p_services': services.map((service) => service.key).toList(),
          },
        );
      }
      final entries = await _select(services);
      final access = ServiceAccess.forUser(
        entries,
        isAdmin: user?.appMetadata['role'] == 'admin',
        userId: user?.id,
        email: user?.email,
        availableServices: services,
      );
      if (user != null) {
        final email = user.email?.toLowerCase();
        final ownEntriesByService = <String, ServiceAccessEntry>{};
        for (final entry in entries) {
          final isMine =
              entry.userId == user.id ||
              (email != null && entry.email == email);
          final service = entry.service;
          if (!isMine ||
              entry.status != AccessStatus.approved ||
              service == null ||
              entry.workspaceId == null) {
            continue;
          }
          final previous = ownEntriesByService[service.key];
          final joinedAt = entry.workspaceJoinedAt ?? entry.decidedAt;
          final previousJoinedAt =
              previous?.workspaceJoinedAt ?? previous?.decidedAt;
          if (previous == null ||
              (joinedAt != null &&
                  (previousJoinedAt == null ||
                      joinedAt.isAfter(previousJoinedAt)))) {
            ownEntriesByService[service.key] = entry;
          }
        }
        for (final entry in ownEntriesByService.values) {
          await OfflineSyncStore.instance.cacheWorkspaceId(
            client: _client,
            service: entry.service!.key,
            workspaceId: entry.workspaceId!,
          );
        }
        await OfflineSyncStore.instance.putJsonValue(
          client: _client,
          key: 'service_access',
          value: _accessCache(entries, services, user),
        );
      }
      return access;
    } catch (error) {
      if (!OfflineSyncStore.isNetworkError(error)) rethrow;
      final cache = OfflineSyncStore.instance.getJsonValue(
        client: _client,
        key: 'service_access',
      );
      if (cache == null || user == null) rethrow;
      return _accessFromCache(cache, user);
    }
  }

  Map<String, dynamic> _accessCache(
    List<ServiceAccessEntry> entries,
    List<HospService> services,
    User user,
  ) => {
    'user_id': user.id,
    'email': user.email,
    'is_admin': user.appMetadata['role'] == 'admin',
    'cached_at': DateTime.now().toUtc().toIso8601String(),
    'services': [
      for (final service in services)
        {
          'key': service.key,
          'department_key': service.departmentKey,
          'name': service.label(true),
        },
    ],
    'entries': [
      for (final entry in entries)
        if ((entry.userId == user.id) ||
            entry.email == (user.email ?? '').toLowerCase())
          {
            'id': entry.id,
            'user_id': entry.userId,
            'email': entry.email,
            'service': entry.service?.key,
            'status': entry.status.name,
            'workspace_id': entry.workspaceId,
            'workspace_code': entry.workspaceCode,
            'workspace_name': entry.workspaceName,
          },
    ],
  };

  ServiceAccess _accessFromCache(Map<String, dynamic> cache, User user) {
    if (cache['user_id'] != user.id) {
      throw StateError('Cached service access belongs to another account.');
    }
    final cachedAt = DateTime.tryParse(cache['cached_at'] as String? ?? '');
    if (cachedAt == null ||
        DateTime.now().toUtc().difference(cachedAt) > const Duration(days: 7)) {
      throw StateError(
        'Cached service access has expired; connect to refresh it.',
      );
    }
    final services = [
      for (final value in (cache['services'] as List? ?? const []))
        if (value is Map) _serviceFromCache(Map<String, dynamic>.from(value)),
    ];
    final entries = [
      for (final value in (cache['entries'] as List? ?? const []))
        if (value is Map)
          _entryFromCache(Map<String, dynamic>.from(value), services),
    ];
    return ServiceAccess.forUser(
      entries,
      isAdmin: cache['is_admin'] == true,
      userId: user.id,
      email: user.email,
      availableServices: services,
    );
  }

  HospService _serviceFromCache(Map<String, dynamic> value) {
    final key = value['key'] as String;
    final departmentKey = value['department_key'] as String?;
    if (key.startsWith('surgery_department_') && departmentKey != null) {
      return HospService.customDepartment(
        id: departmentKey,
        name: value['name'] as String? ?? key,
      );
    }
    return HospService.fromKey(key) ??
        (throw StateError('Unknown cached service "$key".'));
  }

  ServiceAccessEntry _entryFromCache(
    Map<String, dynamic> value,
    List<HospService> services,
  ) {
    final serviceKey = value['service'] as String?;
    return ServiceAccessEntry(
      id: value['id'] as String,
      userId: value['user_id'] as String?,
      email: value['email'] as String? ?? '',
      service: serviceKey == null
          ? null
          : HospService.fromKey(serviceKey, additionalServices: services),
      status: AccessStatus.fromKey(value['status'] as String? ?? ''),
      workspaceId: value['workspace_id'] as String?,
      workspaceCode: value['workspace_code'] as String?,
      workspaceName: value['workspace_name'] as String?,
    );
  }

  /// Files pending requests for services the user has no row for yet.
  Future<void> request(
    Iterable<HospService> services, {
    String? requesterName,
  }) async {
    final user = _user;
    if (user == null || services.isEmpty) return;
    final name = requesterName?.trim();
    await _client.from(_table).insert([
      for (final service in services)
        {
          'user_id': user.id,
          'email': (user.email ?? '').toLowerCase(),
          'service': service.key,
          'status': 'pending',
          if (name != null && name.isNotEmpty) 'requester_name': name,
        },
    ]);
  }

  /// Admin only (enforced by RLS).
  Future<List<ServiceAccessEntry>> listAll() async {
    final services = await listServices();
    return _select(services);
  }

  /// Admin only: every registered account with its last activity.
  Future<List<RegisteredUser>> listUsers() async {
    final rows = await _client.rpc('admin_list_users') as List<dynamic>;
    return [
      for (final row in rows)
        RegisteredUser.fromRow(Map<String, dynamic>.from(row as Map)),
    ];
  }

  /// Admin only: like [listUsers] plus profile data and suspension state.
  Future<List<RegisteredUser>> listUsersDetailed() async {
    final rows =
        await _client.rpc('admin_list_users_detailed') as List<dynamic>;
    return [
      for (final row in rows)
        RegisteredUser.fromRow(Map<String, dynamic>.from(row as Map)),
    ];
  }

  Future<void> setSuspended(String userId, bool suspended) async {
    await _client.rpc(
      'admin_set_suspended',
      params: {'p_user_id': userId, 'p_suspended': suspended},
    );
  }

  Future<void> deleteUser(String userId) async {
    await _client.rpc('admin_delete_user', params: {'p_user_id': userId});
  }

  /// Whether the signed-in account is frozen. Missing migration means no.
  Future<bool> isMySuspended() async {
    if (_user == null) return false;
    try {
      return await _client.rpc('my_account_suspended') == true;
    } catch (_) {
      return false;
    }
  }

  /// Stamps the signed-in user's last activity. Failures are ignored so a
  /// missing migration never blocks the app.
  Future<void> touchLastSeen() async {
    if (_user == null) return;
    try {
      await _client.rpc('touch_last_seen');
    } catch (_) {}
  }

  Future<void> setStatus(String id, AccessStatus status) async {
    if (status == AccessStatus.approved) {
      await approve(id);
      return;
    }
    await _client
        .from(_table)
        .update({
          'status': status.name,
          'decided_at': DateTime.now().toUtc().toIso8601String(),
          'decided_by': _user?.id,
        })
        .eq('id', id);
  }

  Future<void> remove(String id) async {
    await _client.from(_table).delete().eq('id', id);
  }

  /// Admin only: leaves the request pending and tells the user to get in touch.
  Future<void> reply(String id, String message) async {
    await _client
        .from(_table)
        .update({
          'admin_reply': message,
          'replied_at': DateTime.now().toUtc().toIso8601String(),
        })
        .eq('id', id);
  }

  /// Pre-approves [services] for [email]. The user receives them when they
  /// sign up or sign in with that address.
  Future<void> grant(
    String email,
    Iterable<ServiceWorkspaceAssignment> assignments,
  ) async {
    final mail = email.trim().toLowerCase();
    for (final assignment in assignments) {
      await _client.rpc(
        'admin_grant_service',
        params: {
          'p_email': mail,
          'p_service': assignment.service.key,
          'p_workspace_id': assignment.workspaceId,
          'p_display_name': assignment.displayName,
        },
      );
    }
  }

  Future<void> approve(
    String id, {
    String? workspaceId,
    String? workspaceName,
  }) async {
    await _client.rpc(
      'admin_resolve_service_access',
      params: {
        'p_access_id': id,
        'p_workspace_id': workspaceId,
        'p_display_name': workspaceName,
      },
    );
  }

  Future<List<ServiceWorkspace>> listWorkspaces(HospService service) async {
    final rows = await _client
        .from('service_workspaces')
        .select('id, service, code, display_name, is_legacy')
        .eq('service', service.key)
        .order('created_at');
    return [
      for (final row in rows)
        ServiceWorkspace.fromRow(Map<String, dynamic>.from(row as Map)),
    ];
  }

  Future<List<WorkspaceMember>> workspaceMembers(String service) async {
    final rows = await _client.rpc(
      'workspace_members',
      params: {'p_service': service},
    );
    return [
      for (final row in rows as List)
        WorkspaceMember.fromRow(Map<String, dynamic>.from(row as Map)),
    ];
  }

  Future<void> addWorkspaceMember(String email, String service) async {
    await _client.rpc(
      'owner_add_workspace_member',
      params: {'p_email': email.trim().toLowerCase(), 'p_service': service},
    );
  }

  Future<void> removeWorkspaceMember(String accessId) async {
    await _client.rpc(
      'owner_remove_workspace_member',
      params: {'p_access_id': accessId},
    );
  }

  Future<List<ServiceAccessEntry>> listMySubscriptions() async {
    final user = _user;
    if (user == null) throw StateError('Sign in first.');
    final entries = await _select(await listServices());
    final email = user.email?.toLowerCase();
    return [
      for (final entry in entries)
        if (entry.status == AccessStatus.approved &&
            (entry.userId == user.id ||
                (email != null && entry.email == email)))
          entry,
    ];
  }

  Future<List<AccountManagementRequest>> listAccountRequests() async {
    final rows = await _client
        .from('account_management_requests')
        .select()
        .order('requested_at', ascending: false);
    return [
      for (final row in rows)
        AccountManagementRequest.fromRow(Map<String, dynamic>.from(row)),
    ];
  }

  Future<void> requestAccountDeletion() =>
      _client.rpc('request_account_deletion');

  Future<String> cancelMyService(String accessId, String service) async {
    if (OfflineSyncStore.instance.state.value.pendingCount > 0) {
      throw StateError(
        'Sync pending changes before cancelling a subscription.',
      );
    }
    await OfflineSyncStore.instance.invalidateAccess(
      client: _client,
      service: service,
    );
    final result = await _client.rpc(
      'cancel_my_service',
      params: {'p_access_id': accessId},
    );
    if (result is! String || (result != 'requested' && result != 'cancelled')) {
      throw StateError('Unexpected cancellation result: $result');
    }
    return result;
  }

  Future<void> transferWorkspaceOwner(String accessId) => _client.rpc(
    'transfer_workspace_owner',
    params: {'p_access_id': accessId},
  );

  Future<void> resolveAccountRequest(String id, {required bool approve}) =>
      _client.rpc(
        'admin_resolve_account_request',
        params: {'p_request_id': id, 'p_approve': approve},
      );

  Future<void> setMemberAccountsPermission(String accessId, bool allowed) =>
      _client.rpc(
        'set_member_accounts_permission',
        params: {'p_access_id': accessId, 'p_allowed': allowed},
      );

  /// Whether the signed-in user may open the Statistics and Revenue tabs.
  Future<bool> canViewAccounts(String service) async {
    if (_user == null) return false;
    final result = await _client.rpc(
      'my_accounts_permission',
      params: {'p_service': service},
    );
    if (result is! bool) throw StateError('Invalid accounts permission.');
    return result;
  }

  Future<String> currentWorkspaceId(String service) async {
    try {
      final result = await _client
          .rpc('current_workspace_id', params: {'p_service': service})
          .timeout(const Duration(seconds: 45));
      if (result is! String || result.isEmpty) {
        throw StateError('No workspace is available for service $service.');
      }
      await OfflineSyncStore.instance.cacheWorkspaceId(
        client: _client,
        service: service,
        workspaceId: result,
      );
      return result;
    } catch (error) {
      if (!OfflineSyncStore.isNetworkError(error)) rethrow;
      final cached = await OfflineSyncStore.instance.readWorkspaceId(
        client: _client,
        service: service,
      );
      if (cached != null) return cached;
      rethrow;
    }
  }
}
