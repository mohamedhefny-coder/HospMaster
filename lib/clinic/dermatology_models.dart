const dermatologySkinTypes = <(String, String)>[
  ('I', 'Type I · شديدة الفاتحة، تحترق دائمًا'),
  ('II', 'Type II · فاتحة، تحترق بسهولة'),
  ('III', 'Type III · متوسطة، تحترق أحيانًا'),
  ('IV', 'Type IV · قمحية، نادرًا ما تحترق'),
  ('V', 'Type V · داكنة'),
  ('VI', 'Type VI · شديدة الداكنة'),
];

const dermatologyBodyAreas = <(String, String)>[
  ('الوجه', 'Face'),
  ('فروة الرأس', 'Scalp'),
  ('الرقبة', 'Neck'),
  ('الصدر', 'Chest'),
  ('الظهر', 'Back'),
  ('البطن', 'Abdomen'),
  ('الذراعين', 'Arms'),
  ('اليدين', 'Hands'),
  ('الأظافر', 'Nails'),
  ('الفخذين', 'Thighs'),
  ('الساقين', 'Legs'),
  ('القدمين', 'Feet'),
  ('المنطقة الحساسة', 'Genital area'),
];

const dermatologyLesionTypes = <(String, String)>[
  ('بقع مسطحة', 'Macules'),
  ('حطاطات', 'Papules'),
  ('بثور', 'Pustules'),
  ('حويصلات', 'Vesicles'),
  ('عقد', 'Nodules'),
  ('لويحات', 'Plaques'),
  ('قشور', 'Scales'),
  ('قشرة جافة', 'Crusts'),
  ('تقرحات', 'Ulcers'),
  ('ندبات', 'Scars'),
  ('احمرار', 'Erythema'),
  ('تصبغات', 'Pigmentation'),
];

const dermatologySeverityScales = <(String, String)>[
  ('', 'غير محدد'),
  ('PASI', 'PASI · الصدفية'),
  ('GAGS', 'GAGS · حب الشباب'),
  ('SCORAD', 'SCORAD · الإكزيما'),
  ('SALT', 'SALT · تساقط الشعر'),
  ('DLQI', 'DLQI · جودة الحياة'),
];

class DermatologyProcedure {
  const DermatologyProcedure({
    required this.name,
    this.totalSessions = 1,
    this.completedSessions = 0,
    this.sessionPrice = 0,
  });

  final String name;
  final int totalSessions;
  final int completedSessions;
  final double sessionPrice;

  int get remainingSessions =>
      (totalSessions - completedSessions).clamp(0, totalSessions);
  double get revenue => sessionPrice * completedSessions;
  double get packageValue => sessionPrice * totalSessions;

  DermatologyProcedure copyWith({int? completedSessions}) =>
      DermatologyProcedure(
        name: name,
        totalSessions: totalSessions,
        completedSessions: completedSessions ?? this.completedSessions,
        sessionPrice: sessionPrice,
      );

  factory DermatologyProcedure.fromJson(Map<String, dynamic> json) =>
      DermatologyProcedure(
        name: json['name'] as String? ?? '',
        totalSessions: (json['total_sessions'] as num?)?.toInt() ?? 1,
        completedSessions: (json['completed_sessions'] as num?)?.toInt() ?? 0,
        sessionPrice: (json['session_price'] as num?)?.toDouble() ?? 0,
      );

  Map<String, dynamic> toJson() => {
    'name': name,
    'total_sessions': totalSessions,
    'completed_sessions': completedSessions,
    'session_price': sessionPrice,
  };
}

class DermatologyPrescriptionItem {
  const DermatologyPrescriptionItem({
    required this.drug,
    this.dose = '',
    this.duration = '',
  });

  final String drug;
  final String dose;
  final String duration;

  factory DermatologyPrescriptionItem.fromJson(Map<String, dynamic> json) =>
      DermatologyPrescriptionItem(
        drug: json['drug'] as String? ?? '',
        dose: json['dose'] as String? ?? '',
        duration: json['duration'] as String? ?? '',
      );

  Map<String, dynamic> toJson() => {
    'drug': drug,
    'dose': dose,
    'duration': duration,
  };
}

/// Dermatology-specific findings stored with the patient file.
class DermatologyExam {
  const DermatologyExam({
    this.skinType = '',
    this.bodyAreas = const [],
    this.lesionTypes = const [],
    this.lesionSize = '',
    this.lesionColor = '',
    this.lesionDistribution = '',
    this.severityScale = '',
    this.severityScore = '',
    this.sunExposure = '',
    this.familyHistory = '',
    this.procedures = const [],
    this.prescriptions = const [],
  });

  final String skinType;
  final List<String> bodyAreas;
  final List<String> lesionTypes;
  final String lesionSize;
  final String lesionColor;
  final String lesionDistribution;
  final String severityScale;
  final String severityScore;
  final String sunExposure;
  final String familyHistory;
  final List<DermatologyProcedure> procedures;
  final List<DermatologyPrescriptionItem> prescriptions;

  bool get hasFindings =>
      skinType.isNotEmpty ||
      bodyAreas.isNotEmpty ||
      lesionTypes.isNotEmpty ||
      lesionSize.isNotEmpty ||
      lesionColor.isNotEmpty ||
      lesionDistribution.isNotEmpty ||
      severityScore.isNotEmpty ||
      sunExposure.isNotEmpty ||
      familyHistory.isNotEmpty;

  DermatologyExam copyWith({
    List<DermatologyProcedure>? procedures,
    List<DermatologyPrescriptionItem>? prescriptions,
  }) => DermatologyExam(
    skinType: skinType,
    bodyAreas: bodyAreas,
    lesionTypes: lesionTypes,
    lesionSize: lesionSize,
    lesionColor: lesionColor,
    lesionDistribution: lesionDistribution,
    severityScale: severityScale,
    severityScore: severityScore,
    sunExposure: sunExposure,
    familyHistory: familyHistory,
    procedures: procedures ?? this.procedures,
    prescriptions: prescriptions ?? this.prescriptions,
  );

  factory DermatologyExam.fromJson(Object? source) {
    if (source is! Map) return const DermatologyExam();
    final json = Map<String, dynamic>.from(source);
    List<String> strings(String key) =>
        (json[key] as List? ?? const []).whereType<String>().toList();
    return DermatologyExam(
      skinType: json['skin_type'] as String? ?? '',
      bodyAreas: strings('body_areas'),
      lesionTypes: strings('lesion_types'),
      lesionSize: json['lesion_size'] as String? ?? '',
      lesionColor: json['lesion_color'] as String? ?? '',
      lesionDistribution: json['lesion_distribution'] as String? ?? '',
      severityScale: json['severity_scale'] as String? ?? '',
      severityScore: json['severity_score'] as String? ?? '',
      sunExposure: json['sun_exposure'] as String? ?? '',
      familyHistory: json['family_history'] as String? ?? '',
      procedures: (json['procedures'] as List? ?? const [])
          .whereType<Map>()
          .map(
            (item) =>
                DermatologyProcedure.fromJson(Map<String, dynamic>.from(item)),
          )
          .toList(),
      prescriptions: (json['prescriptions'] as List? ?? const [])
          .whereType<Map>()
          .map(
            (item) => DermatologyPrescriptionItem.fromJson(
              Map<String, dynamic>.from(item),
            ),
          )
          .toList(),
    );
  }

  Map<String, dynamic> toJson() => {
    'skin_type': skinType,
    'body_areas': bodyAreas,
    'lesion_types': lesionTypes,
    'lesion_size': lesionSize,
    'lesion_color': lesionColor,
    'lesion_distribution': lesionDistribution,
    'severity_scale': severityScale,
    'severity_score': severityScore,
    'sun_exposure': sunExposure,
    'family_history': familyHistory,
    'procedures': [for (final item in procedures) item.toJson()],
    'prescriptions': [for (final item in prescriptions) item.toJson()],
  };
}
