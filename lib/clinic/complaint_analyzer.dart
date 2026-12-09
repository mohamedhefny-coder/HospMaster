enum ComplaintSignal {
  pain,
  swelling,
  bleeding,
  redness,
  itching,
  numbness,
  discharge,
  woundOrScarChange,
}

enum ComplaintDetail { location, onset, severity, progression }

class ClinicComplaintAnalysis {
  const ClinicComplaintAnalysis({
    required this.signals,
    required this.missingDetails,
  });

  final List<ComplaintSignal> signals;
  final List<ComplaintDetail> missingDetails;
}

ClinicComplaintAnalysis analyzeClinicComplaint({
  required String complaint,
  required String duration,
}) {
  final text = complaint.toLowerCase();
  final signals = <ComplaintSignal>[
    if (_containsAny(text, ['ألم', 'وجع', 'مؤلم', 'pain', 'ache']))
      ComplaintSignal.pain,
    if (_containsAny(text, ['تورم', 'انتفاخ', 'swelling', 'swollen']))
      ComplaintSignal.swelling,
    if (_containsAny(text, ['نزيف', 'ينزف', 'bleeding']))
      ComplaintSignal.bleeding,
    if (_containsAny(text, ['احمرار', 'أحمر', 'redness', 'red']))
      ComplaintSignal.redness,
    if (_containsAny(text, ['حكة', 'حكّة', 'itching', 'itchy']))
      ComplaintSignal.itching,
    if (_containsAny(text, ['تنميل', 'خدر', 'numbness', 'tingling']))
      ComplaintSignal.numbness,
    if (_containsAny(text, ['إفراز', 'افراز', 'صديد', 'discharge', 'pus']))
      ComplaintSignal.discharge,
    if (_containsAny(text, ['ندبة', 'ندبات', 'جرح', 'scar', 'wound']))
      ComplaintSignal.woundOrScarChange,
  ];

  final missingDetails = <ComplaintDetail>[
    if (!_containsAny(text, [
      'في ',
      'حول ',
      'منطقة',
      'موضع',
      'near ',
      'around ',
      'location',
    ]))
      ComplaintDetail.location,
    if (duration.trim().isEmpty &&
        !_containsAny(text, ['منذ', 'بدأ', 'ابتدأ', 'since ', 'for ']))
      ComplaintDetail.onset,
    if (!_containsAny(text, [
      'شديد',
      'خفيف',
      'متوسط',
      'قوي',
      'mild',
      'moderate',
      'severe',
      'severity',
    ]))
      ComplaintDetail.severity,
    if (!_containsAny(text, [
      'يزداد',
      'يتحسن',
      'ثابت',
      'تطور',
      'worsening',
      'improving',
      'stable',
      'progression',
    ]))
      ComplaintDetail.progression,
  ];

  return ClinicComplaintAnalysis(
    signals: signals,
    missingDetails: missingDetails,
  );
}

bool _containsAny(String text, List<String> terms) => terms.any((term) {
  if (RegExp(r'^[a-z0-9 ]+$', caseSensitive: false).hasMatch(term)) {
    return RegExp(
      r'\b' + RegExp.escape(term) + r'\b',
      caseSensitive: false,
    ).hasMatch(text);
  }
  return text.contains(term);
});
