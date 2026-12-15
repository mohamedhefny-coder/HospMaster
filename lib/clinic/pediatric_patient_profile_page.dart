import 'package:flutter/material.dart';

import 'pediatric_patient_form_page.dart';
import 'pediatric_patient_profile_dashboard.dart';
import 'pediatric_vaccinations.dart';

class PediatricPatientProfilePage extends StatelessWidget {
  const PediatricPatientProfilePage({
    super.key,
    required this.patient,
    required this.isArabic,
    this.onEdit,
    this.onNewVisit,
    this.onAddAdditionalVaccination,
  });

  final PediatricPatient patient;
  final bool isArabic;
  final VoidCallback? onEdit;
  final VoidCallback? onNewVisit;
  final ValueChanged<PediatricAdditionalVaccination>?
  onAddAdditionalVaccination;

  @override
  Widget build(BuildContext context) => PediatricPatientProfileDashboard(
    patient: patient,
    isArabic: isArabic,
    onEdit: onEdit,
    onNewVisit: onNewVisit,
    onAddAdditionalVaccination: onAddAdditionalVaccination,
  );
}
