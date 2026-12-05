import 'package:flutter/material.dart';
import 'package:hospmaster/auth/service_access.dart';
import 'package:hospmaster/surgery/custom_waiting_lists_section.dart';

class CustomSurgeryDepartmentsSection extends StatefulWidget {
  const CustomSurgeryDepartmentsSection({
    super.key,
    required this.wide,
    required this.services,
    required this.canManage,
    required this.loadDepartments,
    required this.createDepartment,
    required this.cardBuilder,
    required this.onOpen,
  });

  final bool wide;
  final Set<HospService>? services;
  final bool canManage;
  final Future<List<SurgeryDepartmentService>> Function() loadDepartments;
  final Future<SurgeryDepartmentService> Function(String name) createDepartment;
  final WaitingListCardBuilder cardBuilder;
  final ValueChanged<SurgeryDepartmentService> onOpen;

  @override
  State<CustomSurgeryDepartmentsSection> createState() =>
      _CustomSurgeryDepartmentsSectionState();
}

class _CustomSurgeryDepartmentsSectionState
    extends State<CustomSurgeryDepartmentsSection> {
  static const _colors = <List<Color>>[
    [Color(0xFF0F766E), Color(0xFF14B8A6)],
    [Color(0xFF1D4ED8), Color(0xFF38BDF8)],
    [Color(0xFF7C3AED), Color(0xFFEC4899)],
    [Color(0xFF166534), Color(0xFF84CC16)],
    [Color(0xFF9A3412), Color(0xFFF59E0B)],
  ];

  List<SurgeryDepartmentService>? _departments;
  Object? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final departments = await widget.loadDepartments();
      if (!mounted) return;
      setState(() {
        _departments = departments;
        _error = null;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = error);
    }
  }

  Future<void> _create() async {
    final name = await showDialog<String>(
      context: context,
      builder: (_) => const _AddSurgeryDepartmentDialog(),
    );
    if (name == null || name.trim().isEmpty) return;

    try {
      await widget.createDepartment(name.trim());
      if (!mounted) return;
      await _load();
    } catch (error) {
      if (!mounted) return;
      final message = '$error'.contains('23505')
          ? 'يوجد قسم جراحي بنفس الاسم'
          : 'تعذر إضافة القسم: $error';
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final departments = _departments;
    final visibleDepartments = [
      for (final department
          in departments ?? const <SurgeryDepartmentService>[])
        if (widget.services == null ||
            widget.services!.contains(department.service))
          department,
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 12),
        Row(
          children: [
            const Expanded(
              child: Text(
                'أقسام جراحية إضافية',
                style: TextStyle(
                  color: Color(0xFF172B4D),
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            if (widget.canManage)
              FilledButton.icon(
                onPressed: _create,
                icon: const Icon(Icons.add_rounded),
                label: const Text('إضافة قسم'),
              ),
          ],
        ),
        const SizedBox(height: 8),
        if (_error != null)
          Row(
            children: [
              Expanded(
                child: Text(
                  'تعذر تحميل الأقسام: $_error',
                  style: const TextStyle(color: Color(0xFFB91C1C)),
                ),
              ),
              TextButton(onPressed: _load, child: const Text('إعادة المحاولة')),
            ],
          )
        else if (departments == null)
          const Center(child: CircularProgressIndicator())
        else if (visibleDepartments.isEmpty)
          Text(
            widget.canManage
                ? 'أضف قسمًا جراحيًا ليظهر كخدمة مستقلة.'
                : 'لا توجد أقسام جراحية إضافية متاحة.',
            style: const TextStyle(color: Color(0xFF718096)),
          )
        else
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (var index = 0; index < visibleDepartments.length; index++)
                Builder(
                  builder: (context) {
                    final department = visibleDepartments[index];
                    final service =
                        widget.services
                            ?.where(
                              (item) => item.key == department.service.key,
                            )
                            .firstOrNull ??
                        department.service;
                    final title = service.label(true);
                    return SizedBox(
                      width: widget.wide ? 250 : double.infinity,
                      child: widget.cardBuilder(
                        title: title,
                        arabicTitle: title,
                        arabicDescription: 'إدارة ملف المرضى ومتابعة القسم',
                        description: 'Patient records and department follow-up',
                        icon: Icons.medical_services_outlined,
                        colors: _colors[index % _colors.length],
                        onTap: () => widget.onOpen(department),
                      ),
                    );
                  },
                ),
            ],
          ),
      ],
    );
  }
}

class _AddSurgeryDepartmentDialog extends StatefulWidget {
  const _AddSurgeryDepartmentDialog();

  @override
  State<_AddSurgeryDepartmentDialog> createState() =>
      _AddSurgeryDepartmentDialogState();
}

class _AddSurgeryDepartmentDialogState
    extends State<_AddSurgeryDepartmentDialog> {
  final TextEditingController _nameController = TextEditingController();

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  void _submit() => Navigator.of(context).pop(_nameController.text.trim());

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: AlertDialog(
        title: const Text('إضافة قسم جراحي'),
        content: TextField(
          controller: _nameController,
          autofocus: true,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => _submit(),
          decoration: const InputDecoration(
            labelText: 'اسم القسم',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('إلغاء'),
          ),
          FilledButton(onPressed: _submit, child: const Text('إضافة')),
        ],
      ),
    );
  }
}
