import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:hospmaster/clinic/clinic_patient_repository.dart';
import 'package:hospmaster/clinic/plastic_surgery_photo_gallery.dart';
import 'package:hospmaster/clinic/specialty_clinic_patient_form_page.dart';
import 'package:hospmaster/shared/photo_tools.dart';

const _vascularAccent = Color(0xFF397A98);
const _vascularService = 'vascular_surgery_clinic';

class VascularSurgeryPhotoGallery extends StatefulWidget {
  const VascularSurgeryPhotoGallery({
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
  State<VascularSurgeryPhotoGallery> createState() =>
      _VascularSurgeryPhotoGalleryState();
}

class _VascularSurgeryPhotoGalleryState
    extends State<VascularSurgeryPhotoGallery> {
  late SpecialtyClinicPatient _patient = widget.patient;
  bool _busy = false;
  final Map<String, Future<Uint8List>> _loads = {};

  String tr(String ar, String en) => widget.isArabic ? ar : en;

  @override
  void didUpdateWidget(covariant VascularSurgeryPhotoGallery oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.patient != widget.patient) _patient = widget.patient;
  }

  Future<Uint8List> _load(String path) => _loads.putIfAbsent(
    path,
    () => widget.repository.loadPlasticSurgeryPhoto(
      path,
      service: _vascularService,
    ),
  );

  Future<SpecialtyClinicPatient> _save(SpecialtyClinicPatient patient) async {
    final id = patient.id;
    if (id == null) throw StateError('Save the patient file first.');
    final row = await widget.repository.savePatient(
      service: _vascularService,
      name: patient.name,
      details: patient.toJson(),
      id: id,
      createdAt: patient.createdAt,
    );
    return SpecialtyClinicPatient.fromJson(row);
  }

  SpecialtyClinicPatient _withImages({
    required List<String> complaint,
    required List<String> tests,
    required List<String> scans,
  }) => SpecialtyClinicPatient.fromJson({
    'id': _patient.id,
    'patient_name': _patient.name,
    'service': _vascularService,
    'created_at': _patient.createdAt?.toIso8601String(),
    'details': {
      ..._patient.toJson(),
      'complaint_image_paths': complaint,
      'medical_test_image_paths': tests,
      'medical_scan_image_paths': scans,
    },
  });

  Future<void> _addImages(
    String category,
    List<String> Function(SpecialtyClinicPatient) getPaths,
  ) async {
    if (_busy || _patient.id == null) return;
    final files = await pickPhotos(
      context,
      imageQuality: 82,
      maxWidth: 1800,
      maxHeight: 1800,
    );
    if (files.isEmpty || !mounted) return;
    setState(() => _busy = true);
    var uploaded = <String>[];
    try {
      for (final file in files) {
        final bytes = await file.readAsBytes();
        if (bytes.lengthInBytes > 10 * 1024 * 1024) {
          throw Exception(
            tr(
              'حجم الصورة يتجاوز الحد المسموح 10 ميجابايت.',
              'Image exceeds the 10 MB limit.',
            ),
          );
        }
        final now = DateTime.now().microsecondsSinceEpoch;
        final path = await widget.repository.uploadPlasticSurgeryPhoto(
          patientId: _patient.id!,
          comparisonId: '${category}_$now',
          stage: category,
          fileName: file.name,
          bytes: bytes,
          contentType: file.mimeType ?? 'image/jpeg',
          service: _vascularService,
        );
        uploaded.add(path);
      }
      final updated = _withImages(
        complaint: category == 'complaint'
            ? [...getPaths(_patient), ...uploaded]
            : _patient.complaintImagePaths,
        tests: category == 'tests'
            ? [...getPaths(_patient), ...uploaded]
            : _patient.medicalTestImagePaths,
        scans: category == 'scans'
            ? [...getPaths(_patient), ...uploaded]
            : _patient.medicalScanImagePaths,
      );
      final saved = await _save(updated);
      if (!mounted) return;
      setState(() => _patient = saved);
      widget.onPatientChanged(saved);
      uploaded = [];
    } on Exception catch (error) {
      if (uploaded.isNotEmpty) {
        await widget.repository.removePlasticSurgeryPhotos(
          uploaded,
          service: _vascularService,
        );
      }
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('$error')));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _removeImage(
    String path,
    List<String> remaining,
    String category,
  ) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final updated = _withImages(
        complaint: category == 'complaint'
            ? remaining
            : _patient.complaintImagePaths,
        tests: category == 'tests' ? remaining : _patient.medicalTestImagePaths,
        scans: category == 'scans' ? remaining : _patient.medicalScanImagePaths,
      );
      final saved = await _save(updated);
      await widget.repository.removePlasticSurgeryPhotos([
        path,
      ], service: _vascularService);
      _loads.remove(path);
      if (!mounted) return;
      setState(() => _patient = saved);
      widget.onPatientChanged(saved);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _imageSection({
    required String title,
    required IconData icon,
    required String category,
    required List<String> paths,
  }) {
    final getter = switch (category) {
      'complaint' => (SpecialtyClinicPatient p) => p.complaintImagePaths,
      'tests' => (SpecialtyClinicPatient p) => p.medicalTestImagePaths,
      _ => (SpecialtyClinicPatient p) => p.medicalScanImagePaths,
    };
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE3EAF0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(icon, color: _vascularAccent),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    color: Color(0xFF26384A),
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              IconButton(
                tooltip: tr('إضافة صور', 'Add images'),
                onPressed: _busy ? null : () => _addImages(category, getter),
                icon: const Icon(Icons.add_photo_alternate_outlined),
                color: _vascularAccent,
              ),
            ],
          ),
          if (paths.isEmpty)
            Text(
              tr('لا توجد صور مرفقة', 'No attached images'),
              style: const TextStyle(color: Color(0xFF718096)),
            )
          else
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final path in paths)
                  SizedBox(
                    width: 100,
                    height: 100,
                    child: FutureBuilder<Uint8List>(
                      future: _load(path),
                      builder: (context, snapshot) {
                        final bytes = snapshot.data;
                        return Stack(
                          children: [
                            Positioned.fill(
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(12),
                                child: Material(
                                  color: const Color(0xFFEAF0F5),
                                  child: bytes == null
                                      ? const Center(
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                          ),
                                        )
                                      : InkWell(
                                          onTap: () => showPhotoViewer(
                                            context,
                                            image: Image.memory(
                                              bytes,
                                              fit: BoxFit.contain,
                                            ),
                                          ),
                                          child: Image.memory(
                                            bytes,
                                            fit: BoxFit.cover,
                                          ),
                                        ),
                                ),
                              ),
                            ),
                            PositionedDirectional(
                              top: 3,
                              end: 3,
                              child: IconButton(
                                onPressed: _busy
                                    ? null
                                    : () => _removeImage(
                                        path,
                                        paths
                                            .where((item) => item != path)
                                            .toList(),
                                        category,
                                      ),
                                style: IconButton.styleFrom(
                                  backgroundColor: Colors.black54,
                                  foregroundColor: Colors.white,
                                  minimumSize: const Size(28, 28),
                                  fixedSize: const Size(28, 28),
                                ),
                                icon: const Icon(Icons.close_rounded, size: 16),
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  ),
              ],
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _imageSection(
        title: tr('صور توضح الشكوى', 'Images showing the complaint'),
        icon: Icons.add_a_photo_outlined,
        category: 'complaint',
        paths: _patient.complaintImagePaths,
      ),
      _imageSection(
        title: tr('صور التحاليل الطبية', 'Medical lab reports'),
        icon: Icons.biotech_outlined,
        category: 'tests',
        paths: _patient.medicalTestImagePaths,
      ),
      _imageSection(
        title: tr('صور الأشعة والفحوصات', 'Radiology & imaging'),
        icon: Icons.document_scanner_outlined,
        category: 'scans',
        paths: _patient.medicalScanImagePaths,
      ),
      Container(
        margin: const EdgeInsets.only(bottom: 10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: const Color(0xFFE3EAF0)),
        ),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const Icon(Icons.compare_rounded, color: _vascularAccent),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      tr('قبل وبعد العملية', 'Before and after surgery'),
                      style: const TextStyle(
                        color: Color(0xFF26384A),
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                ],
              ),
              PlasticSurgeryPhotoGallery(
                patient: _patient,
                repository: widget.repository,
                isArabic: widget.isArabic,
                onPatientChanged: (patient) {
                  setState(() => _patient = patient);
                  widget.onPatientChanged(patient);
                },
                service: _vascularService,
              ),
            ],
          ),
        ),
      ),
    ],
  );
}
