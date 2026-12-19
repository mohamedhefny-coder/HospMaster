import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';

import 'package:hospmaster/shared/photo_tools.dart';

enum ObgynUltrasoundImportSource { image, dicomFile, dicomWeb }

class ObgynUltrasoundImport {
  const ObgynUltrasoundImport({
    required this.source,
    this.scanDate,
    this.gestationalDays,
    this.bpd,
    this.hc,
    this.ac,
    this.fl,
    this.efw,
    this.afi,
    this.fundalHeight,
    this.fetalHeartRate,
    this.placenta = '',
    this.presentation = '',
    this.findings = '',
    this.image,
    this.rawText = '',
  });

  final ObgynUltrasoundImportSource source;
  final DateTime? scanDate;
  final int? gestationalDays;
  final double? bpd;
  final double? hc;
  final double? ac;
  final double? fl;
  final double? efw;
  final double? afi;
  final double? fundalHeight;
  final int? fetalHeartRate;
  final String placenta;
  final String presentation;
  final String findings;
  final XFile? image;
  final String rawText;

  int get populatedFields => [
    scanDate,
    gestationalDays,
    bpd,
    hc,
    ac,
    fl,
    efw,
    afi,
    fundalHeight,
    fetalHeartRate,
    placenta.isEmpty ? null : placenta,
    presentation.isEmpty ? null : presentation,
    findings.isEmpty ? null : findings,
  ].where((value) => value != null).length;
}

ObgynUltrasoundImport parseObgynUltrasoundText(
  String text, {
  required ObgynUltrasoundImportSource source,
  DateTime? scanDate,
  XFile? image,
}) {
  final normalized = text.replaceAll('\r', '\n').replaceAll('\u00a0', ' ');
  double? measurement(List<String> aliases) {
    final labels = aliases.map(RegExp.escape).join('|');
    final match = RegExp(
      '(?:$labels)\\s*(?:[:=]|is)?\\s*([0-9]{1,4}(?:[.,][0-9]+)?)',
      caseSensitive: false,
    ).firstMatch(normalized);
    if (match == null) return null;
    return double.tryParse(match.group(1)!.replaceAll(',', '.'));
  }

  int? wholeNumber(List<String> aliases) => measurement(aliases)?.round();

  int? gestationalDays() {
    final labeledUnit = RegExp(
      r'(?:GA|gestational age|gestation)\s*[:=]?\s*'
      r'([0-9]{1,3}(?:[.,][0-9]+)?)\s*(weeks?|days?)',
      caseSensitive: false,
    ).firstMatch(normalized);
    if (labeledUnit != null) {
      final amount = double.parse(labeledUnit.group(1)!.replaceAll(',', '.'));
      final days = labeledUnit.group(2)!.toLowerCase().startsWith('week')
          ? amount * 7
          : amount;
      return days.round();
    }
    final weekDay = RegExp(
      r'(?:GA|gestational age|gestation)?\s*([0-9]{1,2})\s*'
      r'(?:w(?:eek)?s?|\+)\s*([0-9])?\s*(?:d(?:ay)?s?)?',
      caseSensitive: false,
    ).firstMatch(normalized);
    if (weekDay != null) {
      return int.parse(weekDay.group(1)!) * 7 +
          (int.tryParse(weekDay.group(2) ?? '') ?? 0);
    }
    final days = RegExp(
      r'\b([0-9]{1,3})\s*days?\s*(?:gestation|GA)\b',
      caseSensitive: false,
    ).firstMatch(normalized);
    return days == null ? null : int.tryParse(days.group(1)!);
  }

  DateTime? parsedDate() {
    final compact = RegExp(
      r'(?<![0-9])(20[0-9]{2})[./-]?([01][0-9])[./-]?([0-3][0-9])(?![0-9])',
    ).firstMatch(normalized);
    if (compact != null) {
      return DateTime.tryParse(
        '${compact.group(1)}-${compact.group(2)}-${compact.group(3)}',
      );
    }
    final displayed = RegExp(
      r'(?<![0-9])([0-3][0-9])[./-]([01][0-9])[./-](20[0-9]{2})(?![0-9])',
    ).firstMatch(normalized);
    if (displayed == null) return null;
    return DateTime.tryParse(
      '${displayed.group(3)}-${displayed.group(2)}-${displayed.group(1)}',
    );
  }

  String lineValue(List<String> aliases) {
    final labels = aliases.map(RegExp.escape).join('|');
    final match = RegExp(
      '(?:$labels)\\s*[:=]\\s*([^\\n\\r]{1,100})',
      caseSensitive: false,
    ).firstMatch(normalized);
    return match?.group(1)?.trim() ?? '';
  }

  final presentation = normalized.toLowerCase();
  String parsedPresentation = '';
  if (RegExp(r'\bcephalic\b|رأسي').hasMatch(presentation)) {
    parsedPresentation = 'Cephalic';
  } else if (RegExp(r'\bbreech\b|مقعد').hasMatch(presentation)) {
    parsedPresentation = 'Breech';
  } else if (RegExp(r'\btransverse\b|مستعرض').hasMatch(presentation)) {
    parsedPresentation = 'Transverse';
  } else if (RegExp(r'\boblique\b|مائل').hasMatch(presentation)) {
    parsedPresentation = 'Oblique';
  } else if (RegExp(r'not engaged|غير منطبق').hasMatch(presentation)) {
    parsedPresentation = 'Not engaged';
  }

  return ObgynUltrasoundImport(
    source: source,
    scanDate: scanDate ?? parsedDate(),
    gestationalDays: gestationalDays(),
    bpd: measurement(['BPD', 'biparietal diameter']),
    hc: measurement(['HC', 'head circumference']),
    ac: measurement(['AC', 'abdominal circumference']),
    fl: measurement(['FL', 'femur length']),
    efw: measurement(['EFW', 'estimated fetal weight']),
    afi: measurement(['AFI', 'amniotic fluid index']),
    fundalHeight: measurement(['fundal height', 'uterine height', 'FH']),
    fetalHeartRate: wholeNumber(['FHR', 'fetal heart rate', 'fetal HR']),
    placenta: lineValue(['placenta', 'المشيمة']),
    presentation: parsedPresentation,
    findings: lineValue(['findings', 'impression', 'النتائج', 'الاستنتاج']),
    image: image,
    rawText: text,
  );
}

ObgynUltrasoundImport parseObgynDicomJson(Object? json) {
  final text = <String>[];

  void walk(Object? value) {
    if (value is List) {
      for (final item in value) {
        walk(item);
      }
      return;
    }
    if (value is! Map) return;
    final map = Map<String, dynamic>.from(value);
    final concept = _dicomFirst(map['0040A043']?['Value']);
    final conceptText = _dicomFirst(map['0040A160']?['Value']);
    final measured = map['0040A300']?['Value'];
    final measuredMap =
        measured is List && measured.isNotEmpty && measured.first is Map
        ? measured.first as Map
        : const {};
    final numeric = _dicomValue(measuredMap, '0040A30A');
    final unit =
        _dicomFirst(measuredMap['004008EA']?['Value']) +
        _dicomFirst(map['004008EA']?['Value']);
    final label = concept.isNotEmpty ? concept : conceptText;
    if (label.isNotEmpty && numeric.isNotEmpty) {
      text.add('$label: $numeric ${unit.isEmpty ? '' : unit}'.trim());
    } else if (conceptText.isNotEmpty) {
      final parentConcept = _dicomFirst(map['0040A043']?['Value']);
      text.add(
        parentConcept.isEmpty ? conceptText : '$parentConcept: $conceptText',
      );
    }
    final date = _dicomValue(map, '00080020');
    if (date.isNotEmpty) text.add(date);
    for (final child in map.values) {
      walk(child);
    }
  }

  walk(json);
  return parseObgynUltrasoundText(
    text.join('\n'),
    source: ObgynUltrasoundImportSource.dicomWeb,
  );
}

String _dicomFirst(Object? value) {
  if (value is! List || value.isEmpty) return '';
  final first = value.first;
  if (first is Map) {
    return (first['00080104']?['Value'] as List?)?.first?.toString() ?? '';
  }
  return first.toString();
}

ObgynUltrasoundImport parseObgynDicomFile(Uint8List bytes) {
  if (bytes.length < 132 ||
      String.fromCharCodes(bytes.sublist(128, 132)) != 'DICM') {
    throw const FormatException('الملف المحدد ليس ملف DICOM صالحًا.');
  }
  final text = String.fromCharCodes(bytes);
  final runs = RegExp(
    r'[ -~]{3,}',
  ).allMatches(text).map((match) => match.group(0)!).join('\n');
  final result = parseObgynUltrasoundText(
    runs,
    source: ObgynUltrasoundImportSource.dicomFile,
  );
  if (result.populatedFields == 0) {
    throw const FormatException(
      'لم يتضمن ملف DICOM قياسات سونار منظمة يمكن استخراجها.',
    );
  }
  return result;
}

Future<ObgynUltrasoundImport?> showObgynUltrasoundImportSheet(
  BuildContext context, {
  required String patientLookup,
}) => showModalBottomSheet<ObgynUltrasoundImport>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  showDragHandle: true,
  builder: (_) => _UltrasoundImportSheet(patientLookup: patientLookup),
);

class _UltrasoundImportSheet extends StatefulWidget {
  const _UltrasoundImportSheet({required this.patientLookup});

  final String patientLookup;

  @override
  State<_UltrasoundImportSheet> createState() => _UltrasoundImportSheetState();
}

class _UltrasoundImportSheetState extends State<_UltrasoundImportSheet> {
  static const _storage = FlutterSecureStorage();
  static const _urlKey = 'obgyn_dicomweb_url';
  static const _tokenKey = 'obgyn_dicomweb_token';
  bool _busy = false;
  String? _error;

  Future<void> _run(Future<ObgynUltrasoundImport?> Function() action) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final result = await action();
      if (!mounted || result == null) return;
      if (result.populatedFields == 0) {
        setState(
          () => _error = 'تعذر التعرف على قياسات السونار. راجع وضوح الصورة.',
        );
        return;
      }
      Navigator.pop(context, result);
    } on Exception catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<ObgynUltrasoundImport?> _fromImage() async {
    final image = await pickPhoto(context, imageQuality: 100);
    if (image == null) return null;
    if (kIsWeb ||
        (defaultTargetPlatform != TargetPlatform.android &&
            defaultTargetPlatform != TargetPlatform.iOS)) {
      throw UnsupportedError(
        'قراءة صور السونار متاحة حاليًا على Android وiOS.',
      );
    }
    final recognizer = TextRecognizer();
    try {
      final text = await recognizer.processImage(
        InputImage.fromFilePath(image.path),
      );
      return parseObgynUltrasoundText(
        text.text,
        source: ObgynUltrasoundImportSource.image,
        image: image,
      );
    } finally {
      await recognizer.close();
    }
  }

  Future<ObgynUltrasoundImport?> _fromDicomFile() async {
    final file = await FilePicker.pickFile(
      dialogTitle: 'اختيار ملف DICOM للسونار',
      type: FileType.custom,
      allowedExtensions: const ['dcm', 'dicom'],
    );
    if (file == null) return null;
    return parseObgynDicomFile(await file.readAsBytes());
  }

  Future<ObgynUltrasoundImport?> _fromDicomWeb() async {
    final urlController = TextEditingController(
      text: await _storage.read(key: _urlKey) ?? '',
    );
    final tokenController = TextEditingController(
      text: await _storage.read(key: _tokenKey) ?? '',
    );
    final patientController = TextEditingController(text: widget.patientLookup);
    if (!mounted) return null;
    final connection = await showDialog<_DicomConnection>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('الاتصال بجهاز السونار عبر DICOMweb'),
        content: SizedBox(
          width: 480,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: urlController,
                keyboardType: TextInputType.url,
                decoration: const InputDecoration(
                  labelText: 'عنوان DICOMweb',
                  hintText: 'http://192.168.1.50:8042/dicom-web',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: patientController,
                decoration: const InputDecoration(
                  labelText: 'Patient ID / الهاتف المسجل على الجهاز',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: tokenController,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'رمز الدخول (اختياري)',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'يجب توصيل جهاز السونار بخادم PACS أو Orthanc يدعم DICOMweb.',
                style: TextStyle(fontSize: 12, color: Color(0xFF718096)),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            onPressed: () {
              final url = urlController.text.trim();
              if (url.isEmpty || Uri.tryParse(url) == null) return;
              Navigator.pop(
                context,
                _DicomConnection(
                  url: url,
                  token: tokenController.text.trim(),
                  patientLookup: patientController.text.trim(),
                ),
              );
            },
            child: const Text('بحث عن الفحوصات'),
          ),
        ],
      ),
    );
    urlController.dispose();
    tokenController.dispose();
    patientController.dispose();
    if (connection == null) return null;

    await _storage.write(key: _urlKey, value: connection.url);
    await _storage.write(key: _tokenKey, value: connection.token);
    final client = _DicomWebClient(
      baseUrl: connection.url,
      token: connection.token,
    );
    final studies = await client.findStudies(connection.patientLookup);
    if (studies.isEmpty) {
      throw StateError('لا توجد فحوصات سونار مرتبطة بهذا المعرف على الخادم.');
    }
    if (!mounted) return null;
    final study = await showDialog<_DicomStudy>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('اختر فحص السونار'),
        children: [
          for (final item in studies)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, item),
              child: ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.medical_information_outlined),
                title: Text(
                  item.description.isEmpty
                      ? 'Ultrasound study'
                      : item.description,
                ),
                subtitle: Text(
                  [
                    item.date,
                    item.patientName,
                  ].where((value) => value.isNotEmpty).join(' · '),
                ),
              ),
            ),
        ],
      ),
    );
    if (study == null) return null;
    return client.fetchStudyMeasurements(study.uid);
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(18, 0, 18, 24),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'استيراد بيانات السونار',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
        ),
        const SizedBox(height: 5),
        const Text(
          'تُضاف القيم إلى النموذج للمراجعة، ولا يتم الحفظ إلا بعد تأكيد الطبيب.',
          style: TextStyle(color: Color(0xFF718096), fontSize: 12.5),
        ),
        const SizedBox(height: 16),
        if (_error != null) ...[
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.red.shade50,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(_error!, style: TextStyle(color: Colors.red.shade800)),
          ),
          const SizedBox(height: 12),
        ],
        _ImportOption(
          icon: Icons.document_scanner_outlined,
          title: 'قراءة صورة أو تصوير شاشة الجهاز',
          subtitle: 'OCR تلقائي لـ BPD وHC وAC وFL وEFW وAFI وFHR',
          busy: _busy,
          onTap: () => _run(_fromImage),
        ),
        const SizedBox(height: 10),
        _ImportOption(
          icon: Icons.cable_rounded,
          title: 'الاتصال بجهاز السونار',
          subtitle: 'DICOMweb عبر PACS أو Orthanc داخل العيادة',
          busy: _busy,
          onTap: () => _run(_fromDicomWeb),
        ),
        const SizedBox(height: 10),
        _ImportOption(
          icon: Icons.folder_open_rounded,
          title: 'اختيار ملف DICOM',
          subtitle: 'استيراد البيانات مباشرة من ملف .dcm أو Structured Report',
          busy: _busy,
          onTap: () => _run(_fromDicomFile),
        ),
      ],
    ),
  );
}

class _ImportOption extends StatelessWidget {
  const _ImportOption({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.busy,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool busy;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => OutlinedButton(
    onPressed: busy ? null : onTap,
    style: OutlinedButton.styleFrom(
      padding: const EdgeInsets.all(14),
      alignment: AlignmentDirectional.centerStart,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
    child: Row(
      children: [
        Icon(icon, size: 30),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: const TextStyle(
                  fontSize: 11.5,
                  color: Color(0xFF718096),
                ),
              ),
            ],
          ),
        ),
        if (busy)
          const SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(strokeWidth: 2),
          )
        else
          const Icon(Icons.arrow_forward_ios_rounded, size: 15),
      ],
    ),
  );
}

class _DicomConnection {
  const _DicomConnection({
    required this.url,
    required this.token,
    required this.patientLookup,
  });

  final String url;
  final String token;
  final String patientLookup;
}

class _DicomStudy {
  const _DicomStudy({
    required this.uid,
    required this.date,
    required this.description,
    required this.patientName,
  });

  final String uid;
  final String date;
  final String description;
  final String patientName;
}

class _DicomWebClient {
  const _DicomWebClient({required this.baseUrl, required this.token});

  final String baseUrl;
  final String token;

  Map<String, String> get _headers => {
    'Accept': 'application/dicom+json',
    if (token.isNotEmpty)
      'Authorization': token.startsWith('Basic ') || token.startsWith('Bearer ')
          ? token
          : 'Bearer $token',
  };

  Uri _uri(String path, [Map<String, String>? query]) {
    final base = Uri.parse(baseUrl);
    if (base.scheme != 'http' && base.scheme != 'https') {
      throw const FormatException(
        'عنوان DICOMweb يجب أن يبدأ بـ http أو https.',
      );
    }
    final segments = [
      ...base.pathSegments.where((segment) => segment.isNotEmpty),
      ...path.split('/').where((segment) => segment.isNotEmpty),
    ];
    return base.replace(pathSegments: segments, queryParameters: query);
  }

  Future<List<_DicomStudy>> findStudies(String patientLookup) async {
    final response = await http
        .get(
          _uri('studies', {
            if (patientLookup.trim().isNotEmpty)
              '00100020': patientLookup.trim(),
            'limit': '20',
          }),
          headers: _headers,
        )
        .timeout(const Duration(seconds: 30));
    _checkResponse(response);
    final values = jsonDecode(response.body) as List<dynamic>;
    final studies = <_DicomStudy>[];
    for (final value in values.whereType<Map>()) {
      final uid = _dicomValue(value, '0020000D');
      if (uid.isEmpty) continue;
      studies.add(
        _DicomStudy(
          uid: uid,
          date: _formatDicomDate(_dicomValue(value, '00080020')),
          description: _dicomValue(value, '00081030'),
          patientName: _dicomValue(value, '00100010').replaceAll('^', ' '),
        ),
      );
    }
    studies.sort((left, right) => right.date.compareTo(left.date));
    return studies;
  }

  Future<ObgynUltrasoundImport> fetchStudyMeasurements(String studyUid) async {
    final metadata = await http
        .get(_uri('studies/$studyUid/metadata'), headers: _headers)
        .timeout(const Duration(seconds: 30));
    _checkResponse(metadata);
    final parsed = parseObgynDicomJson(jsonDecode(metadata.body));
    if (parsed.populatedFields > 0) return parsed;
    throw StateError(
      'الفحص متصل، لكن الخادم لا يحتوي على Structured Report للقياسات.',
    );
  }

  void _checkResponse(http.Response response) {
    if (response.statusCode >= 200 && response.statusCode < 300) return;
    throw StateError(
      'فشل اتصال DICOMweb (${response.statusCode}): ${response.reasonPhrase}',
    );
  }
}

String _dicomValue(Map<dynamic, dynamic> json, String tag) {
  final element = json[tag];
  if (element is! Map) return '';
  final values = element['Value'];
  return values is List && values.isNotEmpty ? values.first.toString() : '';
}

String _formatDicomDate(String value) {
  if (value.length != 8) return value;
  return '${value.substring(6, 8)}/${value.substring(4, 6)}/${value.substring(0, 4)}';
}
