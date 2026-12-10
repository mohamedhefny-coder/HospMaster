class EgyptianFormulaOption {
  const EgyptianFormulaOption({
    required this.name,
    required this.category,
    required this.minMonths,
    required this.maxMonths,
    this.tags = const [],
    this.note = '',
  });

  final String name;
  final String category;
  final double minMonths;
  final double maxMonths;
  final List<String> tags;
  final String note;
}

const egyptianFormulaCatalog = <EgyptianFormulaOption>[
  EgyptianFormulaOption(
    name: 'NAN OPTIPRO 1',
    category: 'Standard',
    minMonths: 0,
    maxMonths: 6,
  ),
  EgyptianFormulaOption(
    name: 'NAN OPTIPRO 2',
    category: 'Standard',
    minMonths: 6,
    maxMonths: 12,
  ),
  EgyptianFormulaOption(
    name: 'NAN OPTIPRO 3',
    category: 'Growing-up',
    minMonths: 12,
    maxMonths: 36,
  ),
  EgyptianFormulaOption(
    name: 'NAN Comfort 1',
    category: 'Comfort',
    minMonths: 0,
    maxMonths: 6,
    tags: ['colic', 'comfort', 'stool'],
  ),
  EgyptianFormulaOption(
    name: 'NAN Comfort 2',
    category: 'Comfort',
    minMonths: 6,
    maxMonths: 12,
    tags: ['colic', 'comfort', 'stool'],
  ),
  EgyptianFormulaOption(
    name: 'NAN Comfort 3',
    category: 'Comfort',
    minMonths: 12,
    maxMonths: 36,
    tags: ['colic', 'comfort', 'stool'],
  ),
  EgyptianFormulaOption(
    name: 'Bebelac 1',
    category: 'Standard',
    minMonths: 0,
    maxMonths: 6,
  ),
  EgyptianFormulaOption(
    name: 'Bebelac 2',
    category: 'Standard',
    minMonths: 6,
    maxMonths: 12,
  ),
  EgyptianFormulaOption(
    name: 'Bebelac 3 / Junior',
    category: 'Growing-up',
    minMonths: 12,
    maxMonths: 36,
  ),
  EgyptianFormulaOption(
    name: 'Bebelac LF Lactose Free',
    category: 'Lactose-free',
    minMonths: 0,
    maxMonths: 24,
    tags: ['lactose', 'diarrhea'],
    note: 'Medical supervision required',
  ),
  EgyptianFormulaOption(
    name: 'Bebelac AR Anti-Regurgitation',
    category: 'Anti-regurgitation',
    minMonths: 0,
    maxMonths: 12,
    tags: ['reflux', 'regurgitation', 'vomit'],
    note: 'Medical supervision required',
  ),
  EgyptianFormulaOption(
    name: 'Aptamil 1 Advance / Pronutra',
    category: 'Standard',
    minMonths: 0,
    maxMonths: 6,
  ),
  EgyptianFormulaOption(
    name: 'Aptamil 2 Advance / Pronutra',
    category: 'Standard',
    minMonths: 6,
    maxMonths: 12,
  ),
  EgyptianFormulaOption(
    name: 'Aptamil 3 Junior',
    category: 'Growing-up',
    minMonths: 12,
    maxMonths: 36,
  ),
  EgyptianFormulaOption(
    name: 'Aptamil Comfort',
    category: 'Comfort',
    minMonths: 0,
    maxMonths: 12,
    tags: ['colic', 'constipation', 'comfort'],
    note: 'Medical supervision required',
  ),
  EgyptianFormulaOption(
    name: 'Aptamil AR',
    category: 'Anti-regurgitation',
    minMonths: 0,
    maxMonths: 12,
    tags: ['reflux', 'regurgitation', 'vomit'],
    note: 'Medical supervision required',
  ),
  EgyptianFormulaOption(
    name: 'Aptamil Lactose Free',
    category: 'Lactose-free',
    minMonths: 0,
    maxMonths: 12,
    tags: ['lactose', 'diarrhea'],
    note: 'Medical supervision required',
  ),
  EgyptianFormulaOption(
    name: 'Aptamil Pepti / Pepti Junior',
    category: 'Extensively hydrolyzed',
    minMonths: 0,
    maxMonths: 36,
    tags: ['allergy', 'cmpa', 'protein'],
    note: 'Therapeutic formula; clinician only',
  ),
  EgyptianFormulaOption(
    name: 'Similac 1 / Advance 1',
    category: 'Standard',
    minMonths: 0,
    maxMonths: 6,
  ),
  EgyptianFormulaOption(
    name: 'Similac 2 / Advance 2',
    category: 'Standard',
    minMonths: 6,
    maxMonths: 12,
  ),
  EgyptianFormulaOption(
    name: 'Similac 3 / Gain 3',
    category: 'Growing-up',
    minMonths: 12,
    maxMonths: 36,
  ),
  EgyptianFormulaOption(
    name: 'Similac Total Comfort 1 / 2',
    category: 'Comfort',
    minMonths: 0,
    maxMonths: 12,
    tags: ['comfort', 'colic', 'stool'],
    note: 'Medical supervision required',
  ),
  EgyptianFormulaOption(
    name: 'Similac Isomil Soy',
    category: 'Soy',
    minMonths: 0,
    maxMonths: 12,
    tags: ['lactose', 'soy', 'galactosemia'],
    note: 'Therapeutic formula; clinician only',
  ),
  EgyptianFormulaOption(
    name: 'Similac Alimentum',
    category: 'Extensively hydrolyzed',
    minMonths: 0,
    maxMonths: 12,
    tags: ['allergy', 'cmpa', 'protein'],
    note: 'Therapeutic formula; clinician only',
  ),
  EgyptianFormulaOption(
    name: 'S-26 1 Gold',
    category: 'Standard',
    minMonths: 0,
    maxMonths: 6,
  ),
  EgyptianFormulaOption(
    name: 'S-26 2 Gold',
    category: 'Standard',
    minMonths: 6,
    maxMonths: 12,
  ),
  EgyptianFormulaOption(
    name: 'S-26 3 Gold',
    category: 'Growing-up',
    minMonths: 12,
    maxMonths: 36,
  ),
  EgyptianFormulaOption(
    name: 'Humana 1',
    category: 'Standard',
    minMonths: 0,
    maxMonths: 6,
  ),
  EgyptianFormulaOption(
    name: 'Humana 2',
    category: 'Standard',
    minMonths: 6,
    maxMonths: 12,
  ),
  EgyptianFormulaOption(
    name: 'Humana 3',
    category: 'Growing-up',
    minMonths: 12,
    maxMonths: 36,
  ),
  EgyptianFormulaOption(
    name: 'Humana Comfort / HA',
    category: 'Hydrolyzed comfort',
    minMonths: 0,
    maxMonths: 12,
    tags: ['allergy-risk', 'comfort', 'colic'],
    note: 'Medical supervision required',
  ),
  EgyptianFormulaOption(
    name: 'Hero Baby Nutrasense 1',
    category: 'Standard',
    minMonths: 0,
    maxMonths: 6,
  ),
  EgyptianFormulaOption(
    name: 'Hero Baby Nutrasense 2',
    category: 'Standard',
    minMonths: 6,
    maxMonths: 12,
  ),
  EgyptianFormulaOption(
    name: 'Hero Baby 3',
    category: 'Growing-up',
    minMonths: 12,
    maxMonths: 36,
  ),
  EgyptianFormulaOption(
    name: 'Kabrita 1 Goat Milk',
    category: 'Goat milk',
    minMonths: 0,
    maxMonths: 6,
    tags: ['goat'],
    note: 'Not suitable for confirmed cow-milk protein allergy',
  ),
  EgyptianFormulaOption(
    name: 'Kabrita 2 Goat Milk',
    category: 'Goat milk',
    minMonths: 6,
    maxMonths: 12,
    tags: ['goat'],
    note: 'Not suitable for confirmed cow-milk protein allergy',
  ),
  EgyptianFormulaOption(
    name: 'Kabrita 3 Goat Milk',
    category: 'Goat milk',
    minMonths: 12,
    maxMonths: 36,
    tags: ['goat'],
  ),
  EgyptianFormulaOption(
    name: 'Novalac 1',
    category: 'Standard',
    minMonths: 0,
    maxMonths: 6,
  ),
  EgyptianFormulaOption(
    name: 'Novalac 2',
    category: 'Standard',
    minMonths: 6,
    maxMonths: 12,
  ),
  EgyptianFormulaOption(
    name: 'Novalac 3',
    category: 'Growing-up',
    minMonths: 12,
    maxMonths: 36,
  ),
  EgyptianFormulaOption(
    name: 'Novalac AR / Novalac IT',
    category: 'Therapeutic',
    minMonths: 0,
    maxMonths: 12,
    tags: ['reflux', 'regurgitation', 'constipation', 'vomit'],
    note: 'Medical supervision required',
  ),
  EgyptianFormulaOption(
    name: 'Novalac Allernova',
    category: 'Extensively hydrolyzed',
    minMonths: 0,
    maxMonths: 12,
    tags: ['allergy', 'cmpa', 'protein'],
    note: 'Therapeutic formula; clinician only',
  ),
  EgyptianFormulaOption(
    name: 'Novalac Aminova',
    category: 'Amino acid',
    minMonths: 0,
    maxMonths: 36,
    tags: ['allergy', 'cmpa', 'severe-allergy'],
    note: 'Therapeutic formula; clinician only',
  ),
  EgyptianFormulaOption(
    name: 'Nutrilon 1 / Comfort 1',
    category: 'Standard / comfort',
    minMonths: 0,
    maxMonths: 6,
    tags: ['comfort', 'colic'],
  ),
  EgyptianFormulaOption(
    name: 'Nutrilon 2 / Comfort 2',
    category: 'Standard / comfort',
    minMonths: 6,
    maxMonths: 12,
    tags: ['comfort', 'colic'],
  ),
  EgyptianFormulaOption(
    name: 'Neocate / Alfamino',
    category: 'Amino acid',
    minMonths: 0,
    maxMonths: 12,
    tags: ['allergy', 'cmpa', 'severe-allergy'],
    note: 'Therapeutic formula; clinician only',
  ),
  EgyptianFormulaOption(
    name: 'مركب مدعم حكومي - المرحلة 1',
    category: 'Standard',
    minMonths: 0,
    maxMonths: 6,
    note: 'Subject to current Ministry of Health availability',
  ),
  EgyptianFormulaOption(
    name: 'مركب مدعم حكومي - المرحلة 2',
    category: 'Standard',
    minMonths: 6,
    maxMonths: 12,
    note: 'Subject to current Ministry of Health availability',
  ),
];

Set<String> formulaSuggestionTags(String text) {
  final lower = text.toLowerCase();
  final tags = <String>{};
  if (RegExp(r'reflux|regurg|vomit|ارتجاع|قيء|ترجيع').hasMatch(lower)) {
    tags.addAll(['reflux', 'regurgitation', 'vomit']);
  }
  if (RegExp(r'colic|مغص|غازات').hasMatch(lower)) {
    tags.addAll(['colic', 'comfort']);
  }
  if (RegExp(r'constipat|إمساك').hasMatch(lower)) {
    tags.addAll(['constipation', 'stool']);
  }
  if (RegExp(r'diarr|إسهال|lactose|لاكتوز').hasMatch(lower)) {
    tags.addAll(['diarrhea', 'lactose']);
  }
  if (RegExp(r'allerg|cmpa|cow.?milk|حساسية|بروتين حليب').hasMatch(lower)) {
    tags.addAll(['allergy', 'cmpa', 'protein']);
  }
  if (RegExp(r'severe|شديدة').hasMatch(lower)) {
    tags.add('severe-allergy');
  }
  return tags;
}

List<EgyptianFormulaOption> formulaOptionsFor({
  required double? ageMonths,
  required String complaint,
  required String diagnosis,
}) {
  final tags = formulaSuggestionTags('$complaint $diagnosis');
  final options = egyptianFormulaCatalog.where((option) {
    final ageMatches =
        ageMonths == null ||
        (ageMonths >= option.minMonths && ageMonths <= option.maxMonths);
    return ageMatches;
  }).toList();
  int score(EgyptianFormulaOption option) {
    var value = 0;
    if (tags.isNotEmpty && option.tags.any(tags.contains)) value += 20;
    if (tags.isEmpty && option.category == 'Standard') value += 8;
    if (tags.isEmpty && option.category == 'Growing-up') value += 6;
    return value;
  }

  options.sort((a, b) {
    final scoreDifference = score(b).compareTo(score(a));
    return scoreDifference != 0 ? scoreDifference : a.name.compareTo(b.name);
  });
  return options;
}
