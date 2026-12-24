import 'package:flutter/material.dart';
import 'package:hospmaster/clinic/clinic_contact_actions.dart';
import 'package:hospmaster/clinic/pediatric_accounts_view.dart';
import 'package:hospmaster/clinic/specialty_clinic_patient_form_page.dart';
import 'package:hospmaster/clinic/vascular_patient_profile_page.dart';

const _accent = Color(0xFF397A98);
const _accentDark = Color(0xFF1E4C66);
const _muted = Color(0xFF718096);

enum _Tab { visits, allPatients, accounts, revenue }

/// The vascular clinic manager, laid out like the pediatric and OB/GYN ones.
class VascularClinicView extends StatefulWidget {
  const VascularClinicView({
    super.key,
    required this.patients,
    required this.isArabic,
    required this.title,
    required this.canViewAccounts,
    required this.onAddPatient,
    required this.onOpenPatient,
    required this.onEditPatient,
    required this.onRetry,
    this.loadError,
  });

  final List<SpecialtyClinicPatient> patients;
  final bool isArabic;
  final String title;
  final bool canViewAccounts;
  final VoidCallback onAddPatient;
  final ValueChanged<SpecialtyClinicPatient> onOpenPatient;
  final ValueChanged<SpecialtyClinicPatient> onEditPatient;
  final VoidCallback onRetry;
  final String? loadError;

  @override
  State<VascularClinicView> createState() => _VascularClinicViewState();
}

class _VascularClinicViewState extends State<VascularClinicView> {
  final _search = TextEditingController();
  _Tab _tab = _Tab.visits;
  bool _upcomingOnly = false;

  String tr(String ar, String en) => widget.isArabic ? ar : en;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  List<SpecialtyClinicPatient> get _visiblePatients {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final query = _search.text.trim().toLowerCase();
    return widget.patients.where((patient) {
      final followUp = patient.followUpDate;
      if (_upcomingOnly && (followUp == null || followUp.isBefore(today))) {
        return false;
      }
      if (_tab == _Tab.visits &&
          !patient.visitHistory.any(
            (visit) => DateUtils.isSameDay(visit.date, today),
          )) {
        return false;
      }
      return query.isEmpty ||
          [
            patient.name,
            patient.phone,
            patient.whatsapp,
            patient.complaint,
          ].join(' ').toLowerCase().contains(query);
    }).toList();
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Row(
        children: [
          Expanded(child: _searchField()),
          const SizedBox(width: 4),
          IconButton(
            key: const ValueKey('vascular-add-patient'),
            tooltip: tr('مريض جديد', 'Add patient'),
            onPressed: widget.onAddPatient,
            style: IconButton.styleFrom(
              backgroundColor: _accent,
              foregroundColor: Colors.white,
              minimumSize: const Size(48, 48),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            icon: const Icon(Icons.person_add_alt_1_rounded),
          ),
        ],
      ),
      const SizedBox(height: 8),
      _header(),
      if (_tab == _Tab.accounts && widget.canViewAccounts)
        VascularAccountsView(
          patients: widget.patients,
          isArabic: widget.isArabic,
        )
      else if (_tab == _Tab.revenue && widget.canViewAccounts)
        VascularRevenueView(
          patients: widget.patients,
          isArabic: widget.isArabic,
        )
      else
        ..._list(),
    ],
  );

  Widget _searchField() {
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
    );
    return SizedBox(
      height: 48,
      child: TextField(
        key: const ValueKey('vascular-patient-search'),
        controller: _search,
        onChanged: (_) => setState(() {}),
        textInputAction: TextInputAction.search,
        decoration: InputDecoration(
          hintText: tr('ابحث عن المريض أو رقم الهاتف', 'Search name or phone'),
          prefixIcon: const Icon(Icons.search_rounded),
          suffixIcon: _search.text.isEmpty
              ? null
              : IconButton(
                  tooltip: tr('مسح البحث', 'Clear search'),
                  onPressed: () => setState(_search.clear),
                  icon: const Icon(Icons.close_rounded),
                ),
          filled: true,
          fillColor: Colors.white,
          isDense: true,
          contentPadding: const EdgeInsets.symmetric(vertical: 10),
          border: border,
          enabledBorder: border,
        ),
      ),
    );
  }

  Widget _header() {
    final tabs = <(_Tab, IconData, String)>[
      (_Tab.visits, Icons.today_rounded, tr('زيارات اليوم', "Today's visits")),
      (_Tab.allPatients, Icons.groups_rounded, tr('كل المرضى', 'All patients')),
      if (widget.canViewAccounts) ...[
        (
          _Tab.accounts,
          Icons.bar_chart_rounded,
          tr('الإحصائيات', 'Statistics'),
        ),
        (_Tab.revenue, Icons.payments_rounded, tr('الإيرادات', 'Revenue')),
      ],
    ];
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [_accentDark, _accent],
          begin: AlignmentDirectional.topStart,
          end: AlignmentDirectional.bottomEnd,
        ),
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: _accent.withValues(alpha: 0.24),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Stack(
        children: [
          PositionedDirectional(top: -38, end: -30, child: _circle(120, 0.10)),
          PositionedDirectional(
            bottom: -46,
            start: -32,
            child: _circle(110, 0.08),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.17),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.28),
                      ),
                    ),
                    child: const Icon(
                      Icons.bloodtype_outlined,
                      color: Colors.white,
                      size: 27,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.title,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(height: 3),
                        const Text(
                          'VASCULAR • Arteries, Veins & Limb Care',
                          textDirection: TextDirection.ltr,
                          style: TextStyle(
                            color: Color(0xFFE1F1F7),
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.18),
                  ),
                ),
                child: Row(
                  children: [
                    for (final (tab, icon, label) in tabs)
                      Expanded(child: _tabButton(tab, icon, label)),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _circle(double size, double alpha) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: Colors.white.withValues(alpha: alpha),
    ),
  );

  Widget _tabButton(_Tab tab, IconData icon, String label) {
    final selected = _tab == tab;
    return InkWell(
      key: ValueKey('vascular-tab-${tab.name}'),
      borderRadius: BorderRadius.circular(14),
      onTap: () => setState(() => _tab = tab),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? Colors.white : Colors.transparent,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          children: [
            Icon(icon, size: 20, color: selected ? _accent : Colors.white),
            const SizedBox(height: 3),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                label,
                maxLines: 1,
                style: TextStyle(
                  color: selected ? _accentDark : Colors.white,
                  fontWeight: FontWeight.w800,
                  fontSize: 11.5,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _list() {
    final patients = _visiblePatients;
    return [
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final (upcoming, label) in [
            (false, tr('كل الزيارات', 'All visits')),
            (true, tr('لديهم مراجعة قادمة', 'Upcoming follow-up')),
          ])
            FilterChip(
              label: Text(label),
              selected: _upcomingOnly == upcoming,
              onSelected: (_) => setState(() => _upcomingOnly = upcoming),
              selectedColor: const Color(0xFFE8F3F7),
            ),
        ],
      ),
      const SizedBox(height: 14),
      if (widget.loadError case final error?)
        Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: Column(
            children: [
              Text(
                error,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Color(0xFFB42318)),
              ),
              TextButton.icon(
                onPressed: widget.onRetry,
                icon: const Icon(Icons.refresh),
                label: Text(tr('إعادة المحاولة', 'Retry')),
              ),
            ],
          ),
        ),
      if (patients.isEmpty)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 34),
          child: Column(
            children: [
              Icon(
                Icons.bloodtype_outlined,
                size: 52,
                color: _accent.withValues(alpha: 0.34),
              ),
              const SizedBox(height: 10),
              Text(
                tr('لا توجد ملفات مطابقة.', 'No matching patient files.'),
                textAlign: TextAlign.center,
                style: const TextStyle(color: _muted),
              ),
            ],
          ),
        )
      else
        LayoutBuilder(
          builder: (context, constraints) {
            final columns = constraints.maxWidth >= 760 ? 2 : 1;
            final width = (constraints.maxWidth - 12 * (columns - 1)) / columns;
            return Wrap(
              spacing: 12,
              children: [
                for (final patient in patients)
                  SizedBox(width: width, child: _tile(patient)),
              ],
            );
          },
        ),
    ];
  }

  Widget _tile(SpecialtyClinicPatient patient) {
    final age = patient.ageYears;
    final visitType = vascularVisitTypeLabel(
      patient.visitType,
      isArabic: widget.isArabic,
    );
    final followUp = patient.followUpDate;
    return Container(
      key: ValueKey('vascular-card-${patient.id}'),
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [_accentDark, _accent, _accent.withValues(alpha: 0.84)],
          begin: AlignmentDirectional.topStart,
          end: AlignmentDirectional.bottomEnd,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: _accent.withValues(alpha: 0.10),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          key: ValueKey('vascular-profile-open-${patient.id}'),
          onTap: () => widget.onOpenPatient(patient),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Container(
                  width: 58,
                  height: 58,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white.withValues(alpha: 0.18),
                  ),
                  child: const Icon(
                    Icons.person_rounded,
                    color: Colors.white,
                    size: 34,
                  ),
                ),
                const SizedBox(width: 13),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        patient.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      if (age.isNotEmpty)
                        _line(Icons.cake_outlined, tr('$age سنة', '$age y')),
                      if (visitType.isNotEmpty)
                        _line(Icons.medical_services_outlined, visitType),
                      if (patient.phone.isNotEmpty)
                        _line(Icons.call_outlined, patient.phone),
                      if (patient.whatsapp.isNotEmpty &&
                          patient.whatsapp != patient.phone)
                        _line(
                          Icons.chat_bubble_outline_rounded,
                          patient.whatsapp,
                        ),
                      if (patient.address.isNotEmpty)
                        _line(Icons.location_on_outlined, patient.address),
                      if (patient.complaint.isNotEmpty)
                        _line(
                          Icons.notes_rounded,
                          '${tr('شكوى', 'Complaint')}: ${patient.complaint}',
                          maxLines: 2,
                        ),
                      if (followUp != null)
                        _line(
                          Icons.event_available_outlined,
                          '${tr('المراجعة', 'Follow-up')}: ${formatVascularDate(followUp)}',
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      tooltip: tr('تعديل الملف', 'Edit profile'),
                      visualDensity: VisualDensity.compact,
                      onPressed: () => widget.onEditPatient(patient),
                      icon: const Icon(
                        Icons.edit_outlined,
                        size: 19,
                        color: Colors.white,
                      ),
                    ),
                    if (patient.phone.isNotEmpty || patient.whatsapp.isNotEmpty)
                      ClinicContactButtons(
                        phone: patient.phone,
                        whatsApp: patient.whatsapp.isEmpty
                            ? null
                            : patient.whatsapp,
                        size: 31,
                      ),
                    const SizedBox(height: 4),
                    const Icon(
                      Icons.arrow_forward_ios_rounded,
                      size: 14,
                      color: Colors.white,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _line(IconData icon, String text, {int maxLines = 1}) => Padding(
    padding: const EdgeInsets.only(top: 5),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 14, color: Colors.white70),
        const SizedBox(width: 4),
        Expanded(
          child: Text(
            text,
            maxLines: maxLines,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    ),
  );
}
