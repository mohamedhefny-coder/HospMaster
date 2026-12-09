import 'package:flutter/material.dart';
import 'package:hospmaster/clinic/clinic_patient_repository.dart';
import 'package:hospmaster/clinic/plastic_surgery_photo_gallery.dart';
import 'package:hospmaster/clinic/specialty_clinic_patient_form_page.dart';

const _accent = Color(0xFFB05D8C);
const _accentDark = Color(0xFF713858);
const _ink = Color(0xFF26384A);

class PlasticSurgeryPatientProfilePage extends StatefulWidget {
  const PlasticSurgeryPatientProfilePage({
    super.key,
    required this.patient,
    required this.repository,
    required this.isArabic,
    required this.onPatientChanged,
  });

  final SpecialtyClinicPatient patient;
  final ClinicPatientRepository repository;
  final bool isArabic;
  final ValueChanged<SpecialtyClinicPatient> onPatientChanged;

  @override
  State<PlasticSurgeryPatientProfilePage> createState() =>
      _PlasticSurgeryPatientProfilePageState();
}

class _PlasticSurgeryPatientProfilePageState
    extends State<PlasticSurgeryPatientProfilePage> {
  late SpecialtyClinicPatient _patient = widget.patient;

  String tr(String ar, String en) => widget.isArabic ? ar : en;

  String _date(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';

  String _smoking(String value) => switch (value) {
    'never' => tr('لا يدخن', 'Never'),
    'current' => tr('مدخن حاليًا', 'Current'),
    'former' => tr('مدخن سابقًا', 'Former'),
    _ => tr('غير معروف', 'Unknown'),
  };

  String _bmiCategory(double bmi) {
    if (bmi < 18.5) return tr('نحافة', 'Underweight');
    if (bmi < 25) return tr('طبيعي', 'Normal');
    if (bmi < 30) return tr('زيادة وزن', 'Overweight');
    return tr('سمنة', 'Obesity');
  }

  @override
  Widget build(BuildContext context) {
    final p = _patient;
    final bmi = p.bmi;
    final metrics = <(IconData, String, String)>[
      if (bmi != null)
        (
          Icons.calculate_outlined,
          'BMI · ${_bmiCategory(bmi)}',
          bmi.toStringAsFixed(1),
        ),
      if (p.weight.isNotEmpty)
        (
          Icons.monitor_weight_outlined,
          tr('الوزن', 'Weight'),
          '${p.weight} kg',
        ),
      if (p.height.isNotEmpty)
        (Icons.height_rounded, tr('الطول', 'Height'), '${p.height} cm'),
      if (p.waist.isNotEmpty)
        (Icons.straighten_rounded, tr('الخصر', 'Waist'), '${p.waist} cm'),
      if (p.hipCircumference.isNotEmpty)
        (
          Icons.straighten_rounded,
          tr('الحوض', 'Hip'),
          '${p.hipCircumference} cm',
        ),
      if (p.bloodPressure.isNotEmpty)
        (
          Icons.favorite_border_rounded,
          tr('ضغط الدم', 'Blood pressure'),
          p.bloodPressure,
        ),
      if (p.pulse.isNotEmpty)
        (Icons.monitor_heart_outlined, tr('النبض', 'Pulse'), '${p.pulse} bpm'),
      if (p.oxygenSaturation.isNotEmpty)
        (Icons.air_rounded, 'SpO₂', '${p.oxygenSaturation}%'),
      if (p.temperature.isNotEmpty)
        (
          Icons.thermostat_outlined,
          tr('الحرارة', 'Temperature'),
          '${p.temperature} °C',
        ),
    ];
    return Directionality(
      textDirection: widget.isArabic ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: const Color(0xFFF6F8FB),
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 820),
            child: CustomScrollView(
              slivers: [
                SliverAppBar(
                  pinned: true,
                  foregroundColor: Colors.white,
                  backgroundColor: _accentDark,
                  title: Text(
                    tr('ملف المريض', 'Patient file'),
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
                SliverPadding(
                  padding: const EdgeInsets.all(16),
                  sliver: SliverList(
                    delegate: SliverChildListDelegate([
                      _hero(p),
                      if (metrics.isNotEmpty) ...[
                        const SizedBox(height: 16),
                        _card(
                          Icons.monitor_heart_outlined,
                          tr(
                            'القياسات والعلامات الحيوية',
                            'Measurements & vitals',
                          ),
                          Wrap(
                            spacing: 10,
                            runSpacing: 10,
                            children: [
                              for (final (icon, label, value) in metrics)
                                _metric(icon, label, value),
                            ],
                          ),
                        ),
                      ],
                      if (p.complaint.isNotEmpty || p.duration.isNotEmpty)
                        _card(
                          Icons.chat_bubble_outline_rounded,
                          tr('سبب الزيارة', 'Visit concern'),
                          _rows([
                            (
                              tr('الشكوى / الهدف', 'Concern / goal'),
                              p.complaint,
                            ),
                            (tr('المدة', 'Duration'), p.duration),
                          ]),
                        ),
                      _historyCard(p),
                      _card(
                        Icons.photo_library_outlined,
                        tr('معرض قبل وبعد', 'Before & after'),
                        PlasticSurgeryPhotoGallery(
                          patient: _patient,
                          repository: widget.repository,
                          isArabic: widget.isArabic,
                          onPatientChanged: (updated) {
                            setState(() => _patient = updated);
                            widget.onPatientChanged(updated);
                          },
                        ),
                        flush: true,
                      ),
                      if (p.assessment.isNotEmpty ||
                          p.plan.isNotEmpty ||
                          p.followUpDate != null)
                        _card(
                          Icons.fact_check_outlined,
                          tr('التقييم والخطة', 'Assessment & plan'),
                          _rows([
                            (tr('التقييم', 'Assessment'), p.assessment),
                            (tr('الخطة', 'Plan'), p.plan),
                            (
                              tr('موعد المتابعة', 'Follow-up'),
                              p.followUpDate == null
                                  ? ''
                                  : _date(p.followUpDate!),
                            ),
                          ]),
                        ),
                    ]),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _hero(SpecialtyClinicPatient p) {
    final age = p.formattedAge;
    final chips = <(IconData, String)>[
      if (age.isNotEmpty) (Icons.cake_outlined, age),
      if (p.phone.isNotEmpty) (Icons.phone_outlined, p.phone),
      if (p.whatsapp.isNotEmpty) (Icons.chat_outlined, p.whatsapp),
      if (p.address.isNotEmpty) (Icons.location_on_outlined, p.address),
    ];
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [_accentDark, _accent],
          begin: AlignmentDirectional.topStart,
          end: AlignmentDirectional.bottomEnd,
        ),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 28,
                backgroundColor: Colors.white.withValues(alpha: 0.2),
                child: Text(
                  p.name.isEmpty ? '?' : p.name.characters.first,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      p.name,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      tr('عيادة جراحة التجميل', 'Plastic Surgery Clinic'),
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.85),
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (chips.isNotEmpty) ...[
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final (icon, text) in chips)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(icon, color: Colors.white, size: 15),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            text,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _historyCard(SpecialtyClinicPatient p) {
    final hasAny =
        p.medicalHistoryFlags.isNotEmpty ||
        p.conditions.isNotEmpty ||
        p.smokingStatus.isNotEmpty ||
        p.previousSurgeries.isNotEmpty ||
        p.anesthesiaHistory.isNotEmpty ||
        p.medicalHistory.isNotEmpty ||
        p.allergies.isNotEmpty ||
        p.medications.isNotEmpty;
    if (!hasAny) return const SizedBox.shrink();
    final flags = [...p.conditions, ...p.medicalHistoryFlags];
    return _card(
      Icons.history_edu_outlined,
      tr('التاريخ الصحي والجراحي', 'Medical & surgical history'),
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (flags.isNotEmpty)
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final flag in flags)
                  Chip(
                    label: Text(flag, style: const TextStyle(fontSize: 12)),
                    backgroundColor: _accent.withValues(alpha: 0.1),
                    side: BorderSide.none,
                    visualDensity: VisualDensity.compact,
                  ),
              ],
            ),
          _rows([
            (
              tr('حالة التدخين', 'Smoking'),
              p.smokingStatus.isEmpty ? '' : _smoking(p.smokingStatus),
            ),
            (tr('العمليات السابقة', 'Previous surgeries'), p.previousSurgeries),
            (tr('تاريخ التخدير', 'Anesthesia history'), p.anesthesiaHistory),
            (tr('ملاحظات صحية', 'Health notes'), p.medicalHistory),
            (tr('الحساسية', 'Allergies'), p.allergies),
            (tr('الأدوية الحالية', 'Current medicines'), p.medications),
          ]),
        ],
      ),
    );
  }

  Widget _rows(List<(String, String)> items) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (final (label, value) in items)
        if (value.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    color: Color(0xFF718096),
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: const TextStyle(
                    color: _ink,
                    fontWeight: FontWeight.w600,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
    ],
  );

  Widget _metric(IconData icon, String label, String value) => Container(
    constraints: const BoxConstraints(minWidth: 120),
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: _accent.withValues(alpha: 0.06),
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: _accent.withValues(alpha: 0.16)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: _accent, size: 18),
        const SizedBox(height: 6),
        Text(
          value,
          style: const TextStyle(
            color: _ink,
            fontSize: 17,
            fontWeight: FontWeight.w800,
          ),
        ),
        Text(
          label,
          style: const TextStyle(color: Color(0xFF718096), fontSize: 11),
        ),
      ],
    ),
  );

  Widget _card(
    IconData icon,
    String title,
    Widget child, {
    bool flush = false,
  }) => Container(
    margin: const EdgeInsets.only(top: 16),
    padding: EdgeInsets.all(flush ? 4 : 16),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(21),
      border: Border.all(color: const Color(0xFFE3E9F0)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (!flush)
          Row(
            children: [
              Icon(icon, color: _accent, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    color: _ink,
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
        child,
      ],
    ),
  );
}
