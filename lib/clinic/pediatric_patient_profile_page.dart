import 'package:flutter/material.dart';

import 'pediatric_patient_form_page.dart';
import 'pediatric_patient_profile_dashboard.dart';

class PediatricPatientProfilePage extends StatelessWidget {
  const PediatricPatientProfilePage({
    super.key,
    required this.patient,
    required this.isArabic,
    this.onEdit,
  });

  final PediatricPatient patient;
  final bool isArabic;
  final VoidCallback? onEdit;

  @override
  Widget build(BuildContext context) => PediatricPatientProfileDashboard(
    patient: patient,
    isArabic: isArabic,
    onEdit: onEdit,
  );
}
