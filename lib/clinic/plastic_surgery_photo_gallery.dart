import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:hospmaster/clinic/clinic_patient_repository.dart';
import 'package:hospmaster/clinic/specialty_clinic_patient_form_page.dart';
import 'package:hospmaster/shared/photo_tools.dart';
import 'package:image_picker/image_picker.dart';

const _galleryAccent = Color(0xFFB05D8C);
const _maxPhotoBytes = 10 * 1024 * 1024;

class PlasticSurgeryPhotoGallery extends StatefulWidget {
  const PlasticSurgeryPhotoGallery({
    super.key,
    required this.patient,
    required this.repository,
    required this.isArabic,
    required this.onPatientChanged,
    this.service = 'plastic_surgery_clinic',
    this.visitId,
  });

  final String? visitId;
  final String service;
  final SpecialtyClinicPatient patient;
  final ClinicPatientRepository repository;
  final bool isArabic;
  final ValueChanged<SpecialtyClinicPatient> onPatientChanged;

  @override
  State<PlasticSurgeryPhotoGallery> createState() =>
      _PlasticSurgeryPhotoGalleryState();
}

class _PlasticSurgeryPhotoGalleryState
    extends State<PlasticSurgeryPhotoGallery> {
  late SpecialtyClinicPatient _patient = widget.patient;
  final Map<String, Future<Uint8List>> _photoLoads = {};
  bool _busy = false;

  String tr(String ar, String en) => widget.isArabic ? ar : en;

  @override
  void didUpdateWidget(covariant PlasticSurgeryPhotoGallery oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.patient != widget.patient) _patient = widget.patient;
  }

  List<PlasticSurgeryPhotoComparison> get _scoped => [
    for (final c in _patient.photoComparisons)
      if (c.visitId == widget.visitId) c,
  ];

  Future<Uint8List> _loadPhoto(String path) => _photoLoads.putIfAbsent(
    path,
    () => widget.repository.loadPlasticSurgeryPhoto(
      path,
      service: widget.service,
    ),
  );

  Future<SpecialtyClinicPatient> _save(SpecialtyClinicPatient patient) async {
    final id = patient.id;
    if (id == null) {
      throw StateError(
        'Save the patient file before adding comparison photos.',
      );
    }
    final row = await widget.repository.savePatient(
      service: widget.service,
      name: patient.name,
      details: patient.toJson(),
      id: id,
      createdAt: patient.createdAt,
    );
    return SpecialtyClinicPatient.fromJson(row);
  }

  SpecialtyClinicPatient _withComparisons(
    SpecialtyClinicPatient patient,
    List<PlasticSurgeryPhotoComparison> comparisons,
  ) => SpecialtyClinicPatient.fromJson({
    'id': patient.id,
    'patient_name': patient.name,
    'service': widget.service,
    'created_at': patient.createdAt?.toIso8601String(),
    'details': {
      ...patient.toJson(),
      'photo_comparisons': [
        for (final c in patient.photoComparisons)
          if (c.visitId != widget.visitId) c.toJson(),
        for (final comparison in comparisons) comparison.toJson(),
      ],
    },
  });

  void _applyPatient(SpecialtyClinicPatient patient) {
    if (!mounted) return;
    setState(() => _patient = patient);
    widget.onPatientChanged(patient);
  }

  Future<XFile?> _pickPhoto() =>
      pickPhoto(context, imageQuality: 82, maxWidth: 1800, maxHeight: 1800);

  Future<String> _uploadPhoto(
    XFile file,
    PlasticSurgeryPhotoComparison comparison,
    String stage,
  ) async {
    final bytes = await file.readAsBytes();
    if (bytes.lengthInBytes > _maxPhotoBytes) {
      throw Exception(
        tr(
          'حجم الصورة يتجاوز الحد المسموح (10 ميجابايت).',
          'Image exceeds the 10 MB limit.',
        ),
      );
    }
    final extension = file.name.split('.').last.toLowerCase();
    final contentType =
        file.mimeType ??
        switch (extension) {
          'png' => 'image/png',
          'webp' => 'image/webp',
          'heic' => 'image/heic',
          _ => 'image/jpeg',
        };
    return widget.repository.uploadPlasticSurgeryPhoto(
      patientId: _patient.id!,
      comparisonId: comparison.id,
      stage: stage,
      fileName: file.name,
      bytes: bytes,
      contentType: contentType,
      service: widget.service,
    );
  }

  Future<void> _addComparison() async {
    if (_busy || _patient.id == null) return;
    String? uploadedPath;
    try {
      final file = await _pickPhoto();
      if (file == null || !mounted) return;
      setState(() => _busy = true);
      final now = DateTime.now();
      final comparison = PlasticSurgeryPhotoComparison(
        id: now.microsecondsSinceEpoch.toString(),
        createdAt: now,
        visitId: widget.visitId,
      );
      uploadedPath = await _uploadPhoto(file, comparison, 'before');
      final updated = _withComparisons(_patient, [
        ..._scoped,
        comparison.copyWith(beforeImagePath: uploadedPath),
      ]);
      final saved = await _save(updated);
      uploadedPath = null;
      _applyPatient(saved);
    } on Exception catch (error) {
      if (uploadedPath != null) {
        try {
          await widget.repository.removePlasticSurgeryPhotos([
            uploadedPath,
          ], service: widget.service);
        } on Exception catch (cleanupError) {
          _showError(cleanupError);
        }
      }
      _showError(error);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _replacePhoto(
    PlasticSurgeryPhotoComparison comparison, {
    required bool before,
  }) async {
    if (_busy) return;
    String? uploadedPath;
    try {
      final file = await _pickPhoto();
      if (file == null || !mounted) return;
      setState(() => _busy = true);
      final stage = before ? 'before' : 'after';
      uploadedPath = await _uploadPhoto(file, comparison, stage);
      final updatedComparison = comparison.copyWith(
        beforeImagePath: before ? uploadedPath : null,
        afterImagePath: before ? null : uploadedPath,
      );
      final updated = _withComparisons(
        _patient,
        _scoped
            .map((item) => item.id == comparison.id ? updatedComparison : item)
            .toList(),
      );
      final saved = await _save(updated);
      final previousPath = before
          ? comparison.beforeImagePath
          : comparison.afterImagePath;
      _applyPatient(saved);
      uploadedPath = null;
      if (previousPath != null) {
        await widget.repository.removePlasticSurgeryPhotos([
          previousPath,
        ], service: widget.service);
        _photoLoads.remove(previousPath);
      }
    } on Exception catch (error) {
      if (uploadedPath != null) {
        try {
          await widget.repository.removePlasticSurgeryPhotos([
            uploadedPath,
          ], service: widget.service);
        } on Exception catch (cleanupError) {
          _showError(cleanupError);
        }
      }
      _showError(error);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _deleteComparison(
    PlasticSurgeryPhotoComparison comparison,
  ) async {
    if (_busy) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(tr('حذف المقارنة؟', 'Delete comparison?')),
        content: Text(
          tr(
            'سيتم حذف صور قبل وبعد هذه المقارنة.',
            'Both photos in this comparison will be deleted.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(tr('إلغاء', 'Cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(tr('حذف', 'Delete')),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _busy = true);
    try {
      final updated = _withComparisons(
        _patient,
        _scoped.where((item) => item.id != comparison.id).toList(),
      );
      final saved = await _save(updated);
      _applyPatient(saved);
      final paths = [
        if (comparison.beforeImagePath != null) comparison.beforeImagePath!,
        if (comparison.afterImagePath != null) comparison.afterImagePath!,
      ];
      await widget.repository.removePlasticSurgeryPhotos(
        paths,
        service: widget.service,
      );
      for (final path in paths) {
        _photoLoads.remove(path);
      }
    } on Exception catch (error) {
      _showError(error);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _showError(Object error) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          '${tr('تعذر تحديث معرض الصور', 'Could not update gallery')}: $error',
        ),
      ),
    );
  }

  String _date(DateTime value) =>
      '${value.day.toString().padLeft(2, '0')}/'
      '${value.month.toString().padLeft(2, '0')}/'
      '${value.year}';

  @override
  Widget build(BuildContext context) {
    final canEdit = _patient.id != null;
    return Container(
      margin: const EdgeInsets.fromLTRB(14, 8, 14, 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF9FC),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _galleryAccent.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: _galleryAccent.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(Icons.compare_rounded, color: _galleryAccent),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      tr('معرض قبل وبعد', 'Before & after gallery'),
                      style: const TextStyle(
                        color: Color(0xFF332334),
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      tr(
                        'مقارنات موثقة لمراحل العلاج',
                        'Documented comparisons across treatment stages',
                      ),
                      style: const TextStyle(
                        color: Color(0xFF806F7B),
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: FilledButton.tonalIcon(
              onPressed: _busy || !canEdit ? null : _addComparison,
              icon: _busy
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.add_photo_alternate_outlined, size: 18),
              label: Text(
                canEdit
                    ? tr('مقارنة جديدة', 'New comparison')
                    : tr('احفظ الملف أولاً', 'Save file first'),
              ),
              style: FilledButton.styleFrom(
                foregroundColor: _galleryAccent,
                backgroundColor: _galleryAccent.withValues(alpha: 0.1),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(
                Icons.lock_outline_rounded,
                size: 16,
                color: Color(0xFF806F7B),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  tr(
                    'صور سريرية خاصة ومحفوظة ضمن مساحة العيادة. تأكد من موافقة المريض قبل التصوير.',
                    'Private clinical images, restricted to this clinic workspace. Obtain patient consent before capturing.',
                  ),
                  style: const TextStyle(
                    color: Color(0xFF806F7B),
                    fontSize: 11,
                    height: 1.4,
                  ),
                ),
              ),
            ],
          ),
          if (_scoped.isEmpty) ...[
            const SizedBox(height: 18),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 22),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFF0E2EA)),
              ),
              child: Column(
                children: [
                  const Icon(
                    Icons.photo_library_outlined,
                    size: 34,
                    color: _galleryAccent,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    canEdit
                        ? tr(
                            'ابدأ بإضافة صورة قبل العلاج',
                            'Start with a pre-treatment photo',
                          )
                        : tr(
                            'احفظ ملف المريض لإضافة الصور',
                            'Save the patient file to add photos',
                          ),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Color(0xFF665360),
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ],
          for (var index = 0; index < _scoped.length; index++)
            _comparisonCard(_scoped[index], index),
        ],
      ),
    );
  }

  Widget _comparisonCard(PlasticSurgeryPhotoComparison comparison, int index) {
    final before = comparison.beforeImagePath;
    final after = comparison.afterImagePath;
    final complete = before != null && after != null;
    return Container(
      key: ValueKey('comparison-${comparison.id}'),
      margin: const EdgeInsets.only(top: 14),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: const Color(0xFFF0E2EA)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '${tr('مقارنة', 'Comparison')} ${index + 1}  ·  '
                  '${_date(comparison.createdAt)}',
                  style: const TextStyle(
                    color: Color(0xFF493744),
                    fontWeight: FontWeight.w800,
                    fontSize: 13,
                  ),
                ),
              ),
              IconButton(
                tooltip: tr('حذف المقارنة', 'Delete comparison'),
                onPressed: _busy ? null : () => _deleteComparison(comparison),
                icon: const Icon(Icons.delete_outline_rounded),
                color: const Color(0xFF9B536E),
              ),
            ],
          ),
          if (complete)
            _BeforeAfterComparison(
              key: ValueKey('compare-${comparison.id}-$before-$after'),
              beforeImage: _loadPhoto(before),
              afterImage: _loadPhoto(after),
              isArabic: widget.isArabic,
            )
          else
            Row(
              children: [
                Expanded(
                  child: _photoSlot(
                    tr('قبل التدخل', 'Before'),
                    before,
                    () => _replacePhoto(comparison, before: true),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _photoSlot(
                    tr('بعد التدخل', 'After'),
                    after,
                    () => _replacePhoto(comparison, before: false),
                  ),
                ),
              ],
            ),
          if (complete) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              alignment: WrapAlignment.end,
              children: [
                TextButton.icon(
                  onPressed: _busy
                      ? null
                      : () => _replacePhoto(comparison, before: true),
                  icon: const Icon(Icons.edit_outlined, size: 16),
                  label: Text(tr('تغيير صورة قبل', 'Change before')),
                ),
                TextButton.icon(
                  onPressed: _busy
                      ? null
                      : () => _replacePhoto(comparison, before: false),
                  icon: const Icon(Icons.edit_outlined, size: 16),
                  label: Text(tr('تغيير صورة بعد', 'Change after')),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _photoSlot(String title, String? path, VoidCallback onTap) => InkWell(
    onTap: _busy ? null : onTap,
    borderRadius: BorderRadius.circular(13),
    child: Container(
      height: 148,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: const Color(0xFFF8F3F6),
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: const Color(0xFFEADDE5)),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (path != null)
            FutureBuilder<Uint8List>(
              future: _loadPhoto(path),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return const Center(
                    child: Icon(Icons.broken_image_outlined, size: 32),
                  );
                }
                final bytes = snapshot.data;
                return bytes == null
                    ? const Center(
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Image.memory(bytes, fit: BoxFit.cover);
              },
            )
          else
            const Center(
              child: Icon(
                Icons.add_a_photo_outlined,
                color: _galleryAccent,
                size: 30,
              ),
            ),
          PositionedDirectional(
            top: 7,
            start: 7,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.58),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                title,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
          if (path != null)
            PositionedDirectional(
              bottom: 7,
              end: 7,
              child: Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.58),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.edit_outlined,
                  color: Colors.white,
                  size: 15,
                ),
              ),
            ),
        ],
      ),
    ),
  );
}

class _BeforeAfterComparison extends StatefulWidget {
  const _BeforeAfterComparison({
    super.key,
    required this.beforeImage,
    required this.afterImage,
    required this.isArabic,
  });

  final Future<Uint8List> beforeImage;
  final Future<Uint8List> afterImage;
  final bool isArabic;

  @override
  State<_BeforeAfterComparison> createState() => _BeforeAfterComparisonState();
}

class _BeforeAfterComparisonState extends State<_BeforeAfterComparison> {
  late Future<List<Uint8List>> _images = _loadImages();
  double _fraction = 0.5;

  Future<List<Uint8List>> _loadImages() async => [
    await widget.beforeImage,
    await widget.afterImage,
  ];

  @override
  void didUpdateWidget(covariant _BeforeAfterComparison oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.beforeImage != widget.beforeImage ||
        oldWidget.afterImage != widget.afterImage) {
      _images = _loadImages();
    }
  }

  String tr(String ar, String en) => widget.isArabic ? ar : en;

  @override
  Widget build(BuildContext context) => FutureBuilder<List<Uint8List>>(
    future: _images,
    builder: (context, snapshot) {
      if (snapshot.hasError) {
        return Container(
          height: 220,
          decoration: BoxDecoration(
            color: const Color(0xFFF8F3F6),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Center(
            child: Text(
              tr('تعذر تحميل إحدى الصورتين', 'Could not load a photo'),
            ),
          ),
        );
      }
      final images = snapshot.data;
      if (images == null) {
        return const SizedBox(
          height: 220,
          child: Center(child: CircularProgressIndicator()),
        );
      }
      return LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth;
          return GestureDetector(
            onHorizontalDragUpdate: (details) => setState(
              () => _fraction = (_fraction + details.delta.dx / width).clamp(
                0.04,
                0.96,
              ),
            ),
            onTapDown: (details) => setState(
              () => _fraction = (details.localPosition.dx / width).clamp(
                0.04,
                0.96,
              ),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: SizedBox(
                height: 240,
                width: double.infinity,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Image.memory(images[1], fit: BoxFit.cover),
                    ClipRect(
                      clipper: _BeforeImageClipper(_fraction),
                      child: Image.memory(images[0], fit: BoxFit.cover),
                    ),
                    Positioned(
                      top: 9,
                      left: 9,
                      child: _imageTag(tr('قبل', 'Before')),
                    ),
                    Positioned(
                      top: 9,
                      right: 9,
                      child: _imageTag(tr('بعد', 'After')),
                    ),
                    Positioned(
                      left: width * _fraction - 1,
                      top: 0,
                      bottom: 0,
                      child: Container(
                        width: 2,
                        color: Colors.white,
                        child: Center(
                          child: Container(
                            width: 38,
                            height: 38,
                            decoration: BoxDecoration(
                              color: Colors.white,
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.25),
                                  blurRadius: 8,
                                ),
                              ],
                            ),
                            child: const Icon(
                              Icons.drag_indicator_rounded,
                              color: _galleryAccent,
                              size: 22,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      );
    },
  );

  Widget _imageTag(String text) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
    decoration: BoxDecoration(
      color: Colors.black.withValues(alpha: 0.62),
      borderRadius: BorderRadius.circular(20),
    ),
    child: Text(
      text,
      style: const TextStyle(
        color: Colors.white,
        fontSize: 12,
        fontWeight: FontWeight.w800,
      ),
    ),
  );
}

class _BeforeImageClipper extends CustomClipper<Rect> {
  const _BeforeImageClipper(this.fraction);

  final double fraction;

  @override
  Rect getClip(Size size) =>
      Rect.fromLTWH(0, 0, size.width * fraction, size.height);

  @override
  bool shouldReclip(covariant _BeforeImageClipper oldClipper) =>
      oldClipper.fraction != fraction;
}
