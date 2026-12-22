import 'package:flutter/material.dart';
import 'package:hospmaster/clinic/clinic_contact_actions.dart';
import 'package:hospmaster/clinic/obgyn_patient_form_page.dart';
import 'package:hospmaster/clinic/obgyn_records.dart';

const _roseDeep = Color(0xFF6E1A44);
const _roseDark = Color(0xFF8F2858);
const _rosePale = Color(0xFFFFB3D1);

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
    final radius = BorderRadius.circular(20);

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: radius,
          boxShadow: [
            BoxShadow(
              color: _roseDark.withValues(alpha: 0.35),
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
              gradient: const LinearGradient(
                colors: [_roseDeep, _roseDark, Color(0xFFB03A73)],
                begin: AlignmentDirectional.topStart,
                end: AlignmentDirectional.bottomEnd,
              ),
              borderRadius: radius,
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.18),
                width: 1.2,
              ),
            ),
            child: InkWell(
              onTap: onTap,
              child: Stack(
                children: [
                  PositionedDirectional(
                    top: -38,
                    end: -26,
                    child: Container(
                      width: 120,
                      height: 120,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white.withValues(alpha: 0.07),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 9,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _header(),
                        if (_hasTags(gestationalAge, edd)) ...[
                          const SizedBox(height: 6),
                          _tags(gestationalAge, edd),
                        ],
                        if (gestationalAge != null) ...[
                          const SizedBox(height: 6),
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

  Widget _header() {
    return Row(
      children: [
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
                  height: 1.2,
                ),
              ),
              if (patient.age.trim().isNotEmpty) ...[
                const SizedBox(height: 3),
                _meta(Icons.cake_rounded, '${patient.age} سنة'),
              ],
            ],
          ),
        ),
        if (patient.phone.trim().isNotEmpty ||
            patient.whatsappNumber.trim().isNotEmpty) ...[
          const SizedBox(width: 8),
          ClinicContactButtons(
            phone: patient.phone,
            whatsApp: patient.whatsappNumber,
            size: 32,
          ),
        ],
        if (showChevron)
          Icon(
            Icons.arrow_forward_ios_rounded,
            color: Colors.white.withValues(alpha: 0.7),
            size: 15,
          ),
      ],
    );
  }

  bool get _isToday {
    final now = DateTime.now();
    final date = patient.createdAt.toLocal();
    return date.year == now.year &&
        date.month == now.month &&
        date.day == now.day;
  }

  Widget _meta(IconData icon, String text) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(icon, size: 13, color: _rosePale),
      const SizedBox(width: 3),
      Text(
        text,
        style: TextStyle(
          color: Colors.white.withValues(alpha: 0.88),
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      ),
    ],
  );

  bool _hasTags((int, int)? age, DateTime? edd) =>
      (_isToday &&
          (patient.queueNumber != null || patient.visitKind.isNotEmpty)) ||
      patient.visitType.isNotEmpty ||
      age != null ||
      edd != null;

  Widget _tags((int, int)? age, DateTime? edd) {
    return Wrap(
      spacing: 5,
      runSpacing: 4,
      children: [
        if (patient.visitType.isNotEmpty)
          _tag(
            'الفئة: ${obgynVisitTypeLabel(patient.visitType)}',
            Icons.medical_information_rounded,
          ),
        if (_isToday && patient.queueNumber != null)
          _tag('الدور ${patient.queueNumber}', Icons.format_list_numbered),
        if (_isToday && patient.visitKind.isNotEmpty)
          _tag(patient.visitKindLabel, Icons.medical_services),
        if (age != null) _tag('${age.$1}w ${age.$2}d', Icons.timelapse_rounded),
        if (edd != null)
          _tag('الولادة ${_formatDate(edd)}', Icons.event_available_rounded),
      ],
    );
  }

  Widget _tag(String label, IconData? icon) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    decoration: BoxDecoration(
      color: Colors.white.withValues(alpha: 0.16),
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: Colors.white.withValues(alpha: 0.28)),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (icon != null)
          Icon(icon, size: 13, color: Colors.white)
        else
          Container(
            width: 6,
            height: 6,
            decoration: const BoxDecoration(
              color: _rosePale,
              shape: BoxShape.circle,
            ),
          ),
        const SizedBox(width: 5),
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white,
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
        minHeight: 4,
        backgroundColor: Colors.white.withValues(alpha: 0.22),
        valueColor: const AlwaysStoppedAnimation(Color(0xFFFFD166)),
      ),
    );
  }

  String _formatDate(DateTime date) =>
      '${date.day.toString().padLeft(2, '0')}/'
      '${date.month.toString().padLeft(2, '0')}/${date.year}';
}
