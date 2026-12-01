import 'package:flutter/material.dart';

enum ScheduleSection {
  emergency(
    'emergency',
    'جدول الطوارئ',
    Icons.emergency_rounded,
    Color(0xFFD64545),
  ),
  inpatient('inpatient', 'جدول الداخلي', Icons.bed_rounded, Color(0xFF1E6FD9)),
  clinics(
    'clinics',
    'جدول العيادات',
    Icons.medical_services_rounded,
    Color(0xFF22A38A),
  );

  const ScheduleSection(this.key, this.label, this.icon, this.color);

  final String key;
  final String label;
  final IconData icon;
  final Color color;

  static ScheduleSection? fromKey(String? key) {
    for (final section in values) {
      if (section.key == key) return section;
    }
    return null;
  }
}

const _arabicMonths = [
  'يناير',
  'فبراير',
  'مارس',
  'أبريل',
  'مايو',
  'يونيو',
  'يوليو',
  'أغسطس',
  'سبتمبر',
  'أكتوبر',
  'نوفمبر',
  'ديسمبر',
];

DateTime scheduleMonthOf(DateTime date) => DateTime(date.year, date.month);

String scheduleMonthName(DateTime month) =>
    '${_arabicMonths[month.month - 1]} ${month.year}';

/// An uploaded schedule image for one section of a department and month.
class DepartmentSchedule {
  const DepartmentSchedule({
    required this.department,
    required this.month,
    required this.section,
    required this.imagePath,
    this.id,
    this.createdAt,
  });

  final String? id;
  final String department;
  final DateTime month;
  final ScheduleSection section;
  final String imagePath;
  final DateTime? createdAt;

  static DepartmentSchedule? tryFromJson(Map<String, dynamic> json) {
    final section = ScheduleSection.fromKey(json['section'] as String?);
    final month = DateTime.tryParse('${json['month']}');
    final path = json['image_path'] as String?;
    if (section == null || month == null || path == null) return null;
    final created = json['created_at'];
    return DepartmentSchedule(
      id: json['id']?.toString(),
      department: json['department'] as String? ?? '',
      month: scheduleMonthOf(month),
      section: section,
      imagePath: path,
      createdAt: created is String ? DateTime.tryParse(created) : null,
    );
  }

  Map<String, dynamic> toJson() => {
    'department': department,
    'month':
        '${month.year.toString().padLeft(4, '0')}-'
        '${month.month.toString().padLeft(2, '0')}-01',
    'section': section.key,
    'image_path': imagePath,
  };
}
