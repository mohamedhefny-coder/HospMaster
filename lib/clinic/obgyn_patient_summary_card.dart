import 'package:flutter/material.dart';
import 'package:hospmaster/clinic/clinic_contact_actions.dart';
import 'package:hospmaster/clinic/obgyn_patient_form_page.dart';

const _ink = Color(0xFF1E1B3A);
const _muted = Color(0xFF6B7280);
const _rose = Color(0xFFD6457F);
const _violet = Color(0xFF7C4DFF);
const _teal = Color(0xFF0EA5A4);
const _amber = Color(0xFFF59E0B);
const _red = Color(0xFFEF4444);

class ObgynPatientSummaryCard extends StatelessWidget {
  const ObgynPatientSummaryCard({
    super.key,
    required this.patient,
    this.onTap,
    this.showChevron = false,
  });

  final ClinicPatient patient;
  final VoidCallback? onTap;
  final bool showChevron;

  @override
  Widget build(BuildContext context) {
    final gestationalAge = patient.pregnant ? patient.gestationalAge() : null;
    final edd = patient.pregnant ? patient.edd : null;
    final status = _visitStatus(patient.visitType);
    final accent = status.$2;
    final radius = BorderRadius.circular(24);

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: radius,
          boxShadow: [
            BoxShadow(
              color: accent.withValues(alpha: 0.16),
              blurRadius: 20,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: radius,
          clipBehavior: Clip.antiAlias,
          child: Ink(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  Colors.white.withValues(alpha: 0.96),
                  Color.alphaBlend(
                    accent.withValues(alpha: 0.10),
                    Colors.white.withValues(alpha: 0.88),
                  ),
                ],
                begin: AlignmentDirectional.topStart,
                end: AlignmentDirectional.bottomEnd,
              ),
              borderRadius: radius,
              border: Border.all(color: Colors.white, width: 1.5),
            ),
            child: InkWell(
              onTap: onTap,
              child: Stack(
                children: [
                  PositionedDirectional(
                    top: 0,
                    bottom: 0,
                    start: 0,
                    child: Container(
                      width: 5,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [accent, accent.withValues(alpha: 0.35)],
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                        ),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsetsDirectional.fromSTEB(
                      16,
                      13,
                      13,
                      13,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _header(accent),
                        const SizedBox(height: 10),
                        _tagsRow(status, gestationalAge, edd),
                        if (gestationalAge != null) ...[
                          const SizedBox(height: 10),
                          _progress(gestationalAge),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _header(Color accent) {
    final initials = _initials(patient.name);
    return Row(
      children: [
        Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [accent, accent.withValues(alpha: 0.65)],
              begin: AlignmentDirectional.topStart,
              end: AlignmentDirectional.bottomEnd,
            ),
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: accent.withValues(alpha: 0.30),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          alignment: Alignment.center,
          child: initials.isEmpty
              ? Icon(
                  patient.pregnant
                      ? Icons.pregnant_woman_rounded
                      : Icons.person_outline_rounded,
                  color: Colors.white,
                  size: 25,
                )
              : Text(
                  initials,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                  ),
                ),
        ),
        const SizedBox(width: 11),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                patient.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: _ink,
                  fontSize: 16,
                  fontWeight: FontWeight.w900,
                  height: 1.2,
                ),
              ),
              const SizedBox(height: 5),
              Wrap(
                spacing: 10,
                runSpacing: 4,
                children: [
                  if (patient.age.trim().isNotEmpty)
                    _meta(Icons.cake_rounded, '${patient.age} yrs', _amber),
                  if (patient.bloodGroup.trim().isNotEmpty)
                    _meta(Icons.bloodtype_rounded, patient.bloodGroup, _red),
                  _meta(
                    Icons.calendar_month_rounded,
                    _formatDate(patient.createdAt),
                    _violet,
                  ),
                ],
              ),
            ],
          ),
        ),
        if (showChevron)
          Icon(
            Icons.arrow_forward_ios_rounded,
            color: accent.withValues(alpha: 0.6),
            size: 15,
          ),
      ],
    );
  }

  Widget _meta(IconData icon, String text, Color color) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(icon, size: 13, color: color),
      const SizedBox(width: 3),
      Text(
        text,
        style: const TextStyle(
          color: _muted,
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      ),
    ],
  );

  Widget _tagsRow((String, Color) status, (int, int)? age, DateTime? edd) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(child: _tags(status, age, edd)),
        if (patient.phone.trim().isNotEmpty) ...[
          const SizedBox(width: 8),
          ClinicContactButtons(phone: patient.phone, size: 38),
        ],
      ],
    );
  }

  Widget _tags((String, Color) status, (int, int)? age, DateTime? edd) {
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: [
        _tag(status.$1, status.$2, null),
        if (age != null)
          _tag('${age.$1}w ${age.$2}d', _rose, Icons.timelapse_rounded),
        if (edd != null)
          _tag('EDD ${_formatDate(edd)}', _teal, Icons.event_available_rounded),
      ],
    );
  }

  Widget _tag(String label, Color color, IconData? icon) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.12),
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: color.withValues(alpha: 0.28)),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (icon != null)
          Icon(icon, size: 13, color: color)
        else
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
        const SizedBox(width: 5),
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: color,
              fontSize: 11,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ],
    ),
  );

  Widget _progress((int, int) age) {
    final value = ((age.$1 * 7 + age.$2) / 280).clamp(0.0, 1.0);
    return ClipRRect(
      borderRadius: BorderRadius.circular(6),
      child: LinearProgressIndicator(
        value: value,
        minHeight: 6,
        backgroundColor: _rose.withValues(alpha: 0.12),
        valueColor: const AlwaysStoppedAnimation(_rose),
      ),
    );
  }

  (String, Color) _visitStatus(String visitType) => switch (visitType) {
    'Antenatal' => ('متابعة حمل · Antenatal', _rose),
    'Gynecology' => ('كشف نساء · Gynecology', _violet),
    'Postnatal' => ('ما بعد الولادة · Postnatal', _teal),
    'Fertility' => ('تأخر الإنجاب · Fertility', _amber),
    _ => ('زيارة نسائية', const Color(0xFF64748B)),
  };

  String _initials(String name) {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .take(2)
        .toList(growable: false);
    if (parts.isEmpty) return '';
    return parts.map((part) => part.substring(0, 1)).join();
  }

  String _formatDate(DateTime date) =>
      '${date.day.toString().padLeft(2, '0')}/'
      '${date.month.toString().padLeft(2, '0')}/${date.year}';
}
