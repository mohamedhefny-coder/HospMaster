import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class BloodPressureInputFormatter extends TextInputFormatter {
  const BloodPressureInputFormatter();

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final value = newValue.text.replaceAll(RegExp(r'[^0-9/]'), '');
    final slash = value.indexOf('/');
    final normalized = slash < 0
        ? value
        : '${value.substring(0, slash)}/'
              '${value.substring(slash + 1).replaceAll('/', '')}';
    final parts = normalized.split('/');
    final bounded = parts.length == 1
        ? normalized.substring(0, normalized.length.clamp(0, 3))
        : '${parts.first.substring(0, parts.first.length.clamp(0, 3))}/'
              '${parts[1].substring(0, parts[1].length.clamp(0, 3))}';
    return TextEditingValue(
      text: bounded,
      selection: TextSelection.collapsed(offset: bounded.length),
    );
  }
}

bool isValidBloodPressure(String value) {
  final normalized = normalizeBloodPressure(value);
  if (normalized.isEmpty) return true;
  final match = RegExp(r'^(\d{2,3})/(\d{2,3})$').firstMatch(normalized);
  if (match == null) return false;
  final systolic = int.parse(match.group(1)!);
  final diastolic = int.parse(match.group(2)!);
  return systolic >= 40 &&
      systolic <= 300 &&
      diastolic >= 20 &&
      diastolic <= 200;
}

String normalizeBloodPressure(String value) =>
    value.trim().replaceAll(RegExp(r'\s+'), '');

String combineBloodPressure(String systolic, String diastolic) {
  final first = systolic.trim();
  final second = diastolic.trim();
  return first.isEmpty && second.isEmpty ? '' : '$first/$second';
}

double? calculateBodyMassIndex({
  required String weight,
  required String height,
}) {
  final weightValue = double.tryParse(weight.trim());
  final heightValue = double.tryParse(height.trim());
  if (weightValue == null ||
      heightValue == null ||
      !weightValue.isFinite ||
      !heightValue.isFinite ||
      weightValue <= 0 ||
      heightValue <= 0) {
    return null;
  }
  final heightInMeters = heightValue / 100;
  final value = weightValue / (heightInMeters * heightInMeters);
  return value.isFinite ? value : null;
}

class SplitBloodPressureField extends StatelessWidget {
  const SplitBloodPressureField({
    super.key,
    required this.systolic,
    required this.diastolic,
    required this.isArabic,
    required this.decoration,
    this.systolicKey,
    this.diastolicKey,
  });

  final TextEditingController systolic;
  final TextEditingController diastolic;
  final bool isArabic;
  final InputDecoration decoration;
  final Key? systolicKey;
  final Key? diastolicKey;

  @override
  Widget build(BuildContext context) {
    Widget part(TextEditingController controller, String label, Key? key) =>
        Expanded(
          child: TextField(
            key: key,
            controller: controller,
            keyboardType: TextInputType.number,
            textAlign: TextAlign.center,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(3),
            ],
            decoration: InputDecoration(
              hintText: label,
              labelText: label,
              isDense: true,
              border: InputBorder.none,
            ),
          ),
        );
    return InputDecorator(
      decoration: decoration,
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: Row(
          children: [
            part(systolic, isArabic ? 'الانقباضي' : 'Systolic', systolicKey),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 6),
              child: Text('/', style: TextStyle(fontSize: 22)),
            ),
            part(diastolic, isArabic ? 'الانبساطي' : 'Diastolic', diastolicKey),
          ],
        ),
      ),
    );
  }
}

class ComplaintDetailsController extends ChangeNotifier {
  String onset = '';
  String course = '';
  String duration = '';
  String durationUnit = 'days';

  void setOnset(String? value) {
    if (value == onset) return;
    onset = value ?? '';
    notifyListeners();
  }

  void setCourse(String value) {
    if (value == course) return;
    course = value;
    notifyListeners();
  }

  void setDuration(String value) {
    if (value == duration) return;
    duration = value;
    notifyListeners();
  }

  void setDurationUnit(String? value) {
    if (value == durationUnit) return;
    durationUnit = value ?? 'days';
    notifyListeners();
  }

  String appendTo(String complaint, {required bool isArabic}) {
    final base = complaint.trim();
    final details = <String>[
      if (onset.isNotEmpty)
        '${isArabic ? 'البداية' : 'Onset'}: '
            '${isArabic ? _onsetAr(onset) : _sentence(onset)}',
      if (course.isNotEmpty)
        '${isArabic ? 'المسار' : 'Course'}: '
            '${isArabic ? _courseAr(course) : _sentence(course)}',
      if (duration.isNotEmpty)
        '${isArabic ? 'المدة' : 'Duration'}: $duration '
            '${isArabic ? _unitAr(durationUnit) : durationUnit}',
    ];
    if (details.isEmpty) return base;
    final suffix = details.join(' · ');
    return base.isEmpty ? suffix : '$base | $suffix';
  }

  /// Reads the details added by [appendTo] back into this controller and
  /// returns the remaining complaint text.
  String restore(String complaint) {
    final split = complaint.lastIndexOf(' | ');
    final suffix = split < 0 ? complaint : complaint.substring(split + 3);
    var restoredOnset = '';
    var restoredCourse = '';
    var restoredDuration = '';
    var restoredUnit = 'days';
    for (final part in suffix.split(' · ')) {
      final separator = part.indexOf(': ');
      if (separator < 0) return complaint;
      final value = part.substring(separator + 2);
      switch (part.substring(0, separator)) {
        case 'البداية' || 'Onset':
          restoredOnset = value == 'مفاجئة' || value == 'Sudden'
              ? 'sudden'
              : 'gradual';
        case 'المسار' || 'Course':
          restoredCourse = value.startsWith('متزايدة') || value == 'Increasing'
              ? 'increasing'
              : 'decreasing';
        case 'المدة' || 'Duration':
          final words = value.split(' ');
          restoredDuration = words.first;
          restoredUnit = switch (words.last) {
            'شهور' || 'months' => 'months',
            'سنوات' || 'years' => 'years',
            _ => 'days',
          };
        default:
          return complaint;
      }
    }
    onset = restoredOnset;
    course = restoredCourse;
    duration = restoredDuration;
    durationUnit = restoredUnit;
    notifyListeners();
    return split < 0 ? '' : complaint.substring(0, split);
  }

  String durationSummary({required bool isArabic}) => duration.isEmpty
      ? ''
      : '$duration ${isArabic ? _unitAr(durationUnit) : durationUnit}';

  static String _sentence(String value) =>
      value.isEmpty ? '' : '${value[0].toUpperCase()}${value.substring(1)}';

  static String _onsetAr(String value) =>
      value == 'sudden' ? 'مفاجئة' : 'تدريجية';

  static String _courseAr(String value) =>
      value == 'increasing' ? 'متزايدة ↑' : 'متناقصة ↓';

  static String _unitAr(String value) => switch (value) {
    'days' => 'أيام',
    'months' => 'شهور',
    'years' => 'سنوات',
    _ => value,
  };
}

class ComplaintDetailsFields extends StatefulWidget {
  const ComplaintDetailsFields({
    super.key,
    required this.controller,
    required this.isArabic,
    this.color,
  });

  final ComplaintDetailsController controller;
  final bool isArabic;
  final Color? color;

  @override
  State<ComplaintDetailsFields> createState() => _ComplaintDetailsFieldsState();
}

class _ComplaintDetailsFieldsState extends State<ComplaintDetailsFields> {
  late final TextEditingController _duration = TextEditingController(
    text: widget.controller.duration,
  );

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_controllerChanged);
  }

  @override
  void didUpdateWidget(covariant ComplaintDetailsFields oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_controllerChanged);
      widget.controller.addListener(_controllerChanged);
      _duration.text = widget.controller.duration;
    }
  }

  void _controllerChanged() {
    if (_duration.text != widget.controller.duration) {
      _duration.value = TextEditingValue(
        text: widget.controller.duration,
        selection: TextSelection.collapsed(
          offset: widget.controller.duration.length,
        ),
      );
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_controllerChanged);
    _duration.dispose();
    super.dispose();
  }

  InputDecoration _decoration(String label) => InputDecoration(
    labelText: label,
    isDense: true,
    contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
  );

  String tr(String ar, String en) => widget.isArabic ? ar : en;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.controller,
    builder: (context, _) {
      final color = widget.color ?? Theme.of(context).colorScheme.primary;
      return LayoutBuilder(
        builder: (context, constraints) {
          final onset = DropdownButtonFormField<String>(
            key: const Key('complaint-onset'),
            initialValue: widget.controller.onset.isEmpty
                ? null
                : widget.controller.onset,
            isExpanded: true,
            decoration: _decoration(tr('البداية · Onset', 'Onset')),
            items: [
              DropdownMenuItem(
                value: 'sudden',
                child: Text(tr('مفاجئة · Sudden', 'Sudden')),
              ),
              DropdownMenuItem(
                value: 'gradual',
                child: Text(tr('تدريجية · Gradual', 'Gradual')),
              ),
            ],
            onChanged: widget.controller.setOnset,
          );
          final course = InputDecorator(
            key: const Key('complaint-course'),
            decoration: _decoration(tr('المسار · Course', 'Course')),
            child: Row(
              children: [
                Expanded(
                  child: IconButton(
                    key: const Key('complaint-course-up'),
                    tooltip: tr('متزايدة', 'Increasing'),
                    onPressed: () => widget.controller.setCourse('increasing'),
                    color: widget.controller.course == 'increasing'
                        ? color
                        : Colors.blueGrey,
                    style: IconButton.styleFrom(
                      backgroundColor: widget.controller.course == 'increasing'
                          ? color.withValues(alpha: 0.14)
                          : null,
                    ),
                    icon: const Icon(Icons.arrow_upward_rounded),
                  ),
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: IconButton(
                    key: const Key('complaint-course-down'),
                    tooltip: tr('متناقصة', 'Decreasing'),
                    onPressed: () => widget.controller.setCourse('decreasing'),
                    color: widget.controller.course == 'decreasing'
                        ? color
                        : Colors.blueGrey,
                    style: IconButton.styleFrom(
                      backgroundColor: widget.controller.course == 'decreasing'
                          ? color.withValues(alpha: 0.14)
                          : null,
                    ),
                    icon: const Icon(Icons.arrow_downward_rounded),
                  ),
                ),
              ],
            ),
          );
          final duration = Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: TextField(
                  key: const Key('complaint-duration-value'),
                  controller: _duration,
                  keyboardType: TextInputType.number,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(3),
                  ],
                  onChanged: widget.controller.setDuration,
                  decoration: _decoration(tr('المدة · Duration', 'Duration')),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: DropdownButtonFormField<String>(
                  key: const Key('complaint-duration-unit'),
                  initialValue: widget.controller.durationUnit,
                  isExpanded: true,
                  decoration: _decoration(tr('الوحدة', 'Unit')),
                  items: [
                    DropdownMenuItem(
                      value: 'days',
                      child: Text(tr('أيام', 'Days')),
                    ),
                    DropdownMenuItem(
                      value: 'months',
                      child: Text(tr('شهور', 'Months')),
                    ),
                    DropdownMenuItem(
                      value: 'years',
                      child: Text(tr('سنوات', 'Years')),
                    ),
                  ],
                  onChanged: widget.controller.setDurationUnit,
                ),
              ),
            ],
          );
          final fields = [onset, course, duration];
          if (constraints.maxWidth < 600) {
            return Column(
              children: [
                onset,
                const SizedBox(height: 10),
                course,
                const SizedBox(height: 10),
                duration,
              ],
            );
          }
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: fields[0]),
              const SizedBox(width: 10),
              Expanded(child: fields[1]),
              const SizedBox(width: 10),
              Expanded(flex: 2, child: fields[2]),
            ],
          );
        },
      );
    },
  );
}
