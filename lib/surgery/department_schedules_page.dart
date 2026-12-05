import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:hospmaster/shared/photo_tools.dart';

import 'department_schedule.dart';
import 'patient_repository.dart';

const _ink = Color(0xFF16324F);
const _muted = Color(0xFF6B7C93);
const _maxImageBytes = 10 * 1024 * 1024;

/// "الجداول" tab: one card per month, the current month always first.
class DepartmentSchedulesTab extends StatefulWidget {
  const DepartmentSchedulesTab({
    super.key,
    required this.repository,
    required this.department,
    required this.accent,
  });

  final SurgeryPatientRepository repository;
  final String department;
  final Color accent;

  @override
  State<DepartmentSchedulesTab> createState() => _DepartmentSchedulesTabState();
}

class _DepartmentSchedulesTabState extends State<DepartmentSchedulesTab> {
  List<DepartmentSchedule> _schedules = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final schedules = await widget.repository.fetchSchedules(
        widget.department,
      );
      if (!mounted) return;
      setState(() {
        _schedules = schedules;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = describeSupabaseError(error);
        _loading = false;
      });
    }
  }

  List<DateTime> get _months {
    final current = scheduleMonthOf(DateTime.now());
    final months = {current, for (final item in _schedules) item.month}.toList()
      ..sort((a, b) => b.compareTo(a));
    return months;
  }

  Future<void> _openMonth(DateTime month) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => DepartmentMonthSchedulePage(
          repository: widget.repository,
          department: widget.department,
          month: month,
        ),
      ),
    );
    if (mounted) _load();
  }

  @override
  Widget build(BuildContext context) {
    if (_loading && _schedules.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null && _schedules.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('تعذر تحميل الجداول'),
              const SizedBox(height: 8),
              Text(_error!, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: _load,
                icon: const Icon(Icons.refresh),
                label: const Text('إعادة المحاولة'),
              ),
            ],
          ),
        ),
      );
    }
    final current = scheduleMonthOf(DateTime.now());
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        itemCount: _months.length,
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          final month = _months[index];
          final items = _schedules.where((item) => item.month == month);
          return _MonthCard(
            month: month,
            isCurrent: month == current,
            imageCount: items.length,
            filledSections: items.map((item) => item.section).toSet(),
            onTap: () => _openMonth(month),
          );
        },
      ),
    );
  }
}

class _MonthCard extends StatelessWidget {
  const _MonthCard({
    required this.month,
    required this.isCurrent,
    required this.imageCount,
    required this.filledSections,
    required this.onTap,
  });

  final DateTime month;
  final bool isCurrent;
  final int imageCount;
  final Set<ScheduleSection> filledSections;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = isCurrent
        ? const [Color(0xFF1E6FD9), Color(0xFF22A38A)]
        : const [Color(0xFF64748B), Color(0xFF475569)];
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(24),
        child: Ink(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: colors,
              begin: AlignmentDirectional.topStart,
              end: AlignmentDirectional.bottomEnd,
            ),
            borderRadius: BorderRadius.circular(24),
            boxShadow: [
              BoxShadow(
                color: colors.last.withValues(alpha: 0.30),
                blurRadius: 20,
                offset: const Offset(0, 9),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(24),
            child: Stack(
              children: [
                PositionedDirectional(
                  top: -40,
                  end: -30,
                  child: _circle(140, 0.10),
                ),
                PositionedDirectional(
                  bottom: -50,
                  start: -30,
                  child: _circle(120, 0.07),
                ),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 48,
                            height: 48,
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.20),
                              borderRadius: BorderRadius.circular(15),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.35),
                              ),
                            ),
                            child: const Icon(
                              Icons.calendar_month_rounded,
                              color: Colors.white,
                              size: 27,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'جداول شهر ${scheduleMonthName(month)}',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 18,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  imageCount == 0
                                      ? 'اضغط لإضافة جداول الشهر'
                                      : '$imageCount ${imageCount == 1 ? 'صورة' : 'صور'}',
                                  style: TextStyle(
                                    color: Colors.white.withValues(alpha: 0.85),
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (isCurrent) _badge('الشهر الحالي'),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          for (final section in ScheduleSection.values)
                            Expanded(
                              child: Padding(
                                padding: const EdgeInsetsDirectional.only(
                                  end: 6,
                                ),
                                child: _sectionChip(
                                  section,
                                  filledSections.contains(section),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _circle(double size, double alpha) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: Colors.white.withValues(alpha: alpha),
    ),
  );

  Widget _badge(String text) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
    ),
    child: Text(
      text,
      style: const TextStyle(
        color: Color(0xFF1E6FD9),
        fontSize: 10.5,
        fontWeight: FontWeight.w800,
      ),
    ),
  );

  Widget _sectionChip(ScheduleSection section, bool filled) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 7),
    decoration: BoxDecoration(
      color: Colors.white.withValues(alpha: filled ? 0.28 : 0.13),
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: Colors.white.withValues(alpha: 0.28)),
    ),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(
          filled ? Icons.check_circle_rounded : section.icon,
          size: 14,
          color: Colors.white,
        ),
        const SizedBox(width: 4),
        Flexible(
          child: Text(
            section.label.replaceFirst('جدول ', ''),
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
}

/// The three schedule sections (emergency, inpatient, clinics) of one month.
class DepartmentMonthSchedulePage extends StatefulWidget {
  const DepartmentMonthSchedulePage({
    super.key,
    required this.repository,
    required this.department,
    required this.month,
  });

  final SurgeryPatientRepository repository;
  final String department;
  final DateTime month;

  @override
  State<DepartmentMonthSchedulePage> createState() =>
      _DepartmentMonthSchedulePageState();
}

class _DepartmentMonthSchedulePageState
    extends State<DepartmentMonthSchedulePage> {
  List<DepartmentSchedule> _schedules = [];
  final Map<String, Future<Uint8List>> _images = {};
  ScheduleSection? _busySection;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final all = await widget.repository.fetchSchedules(widget.department);
      if (!mounted) return;
      setState(() {
        _schedules = all
            .where((item) => item.month == widget.month)
            .toList(growable: false);
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = describeSupabaseError(error);
        _loading = false;
      });
    }
  }

  List<DepartmentSchedule> _of(ScheduleSection section) => _schedules
      .where((item) => item.section == section)
      .toList(growable: false);

  Future<Uint8List> _imageFor(String path) =>
      _images.putIfAbsent(path, () => widget.repository.downloadFile(path));

  Future<void> _upload(ScheduleSection section) async {
    final picked = await pickPhotos(
      context,
      imageQuality: 85,
      maxWidth: 2400,
      maxHeight: 2400,
    );
    if (picked.isEmpty || !mounted) return;

    final messenger = ScaffoldMessenger.of(context);
    setState(() => _busySection = section);
    var saved = 0;
    try {
      for (final file in picked) {
        final bytes = await file.readAsBytes();
        if (bytes.lengthInBytes > _maxImageBytes) {
          throw Exception('حجم الصورة يتجاوز الحد المسموح (10 ميجابايت)');
        }
        final path = await widget.repository.uploadFile(
          bytes,
          file.name,
          department: widget.department,
        );
        try {
          final schedule = await widget.repository.addSchedule(
            DepartmentSchedule(
              department: widget.department,
              month: widget.month,
              section: section,
              imagePath: path,
            ),
          );
          _images[path] = Future.value(bytes);
          saved++;
          if (mounted) setState(() => _schedules = [..._schedules, schedule]);
        } catch (_) {
          await widget.repository.removeFiles([path]);
          rethrow;
        }
      }
      if (saved > 0) {
        messenger.showSnackBar(
          SnackBar(content: Text('تم رفع ${section.label} بنجاح')),
        );
      }
    } catch (error) {
      messenger.showSnackBar(
        SnackBar(content: Text(describeSupabaseError(error))),
      );
    } finally {
      if (mounted) setState(() => _busySection = null);
    }
  }

  Future<void> _delete(DepartmentSchedule schedule) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: const Text('حذف الجدول؟'),
          content: const Text('سيتم حذف صورة الجدول نهائيًا.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('إلغاء'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('حذف'),
            ),
          ],
        ),
      ),
    );
    if (confirmed != true || !mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    try {
      await widget.repository.deleteSchedule(schedule);
      if (!mounted) return;
      setState(
        () => _schedules = _schedules
            .where((item) => item.id != schedule.id)
            .toList(growable: false),
      );
    } catch (error) {
      messenger.showSnackBar(
        SnackBar(content: Text(describeSupabaseError(error))),
      );
    }
  }

  Future<void> _view(List<DepartmentSchedule> items, int index) {
    return showDialog<void>(
      context: context,
      builder: (_) => _ScheduleViewer(
        count: items.length,
        initialIndex: index,
        imageAt: (i) => _imageFor(items[i].imagePath),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color(0xFFF5F7FB),
        appBar: AppBar(
          title: Text('جداول شهر ${scheduleMonthName(widget.month)}'),
          actions: [
            IconButton(
              tooltip: 'تحديث',
              onPressed: _loading ? null : _load,
              icon: const Icon(Icons.refresh),
            ),
          ],
        ),
        body: _loading && _schedules.isEmpty
            ? const Center(child: CircularProgressIndicator())
            : _error != null && _schedules.isEmpty
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(_error!, textAlign: TextAlign.center),
                      const SizedBox(height: 12),
                      FilledButton.icon(
                        onPressed: _load,
                        icon: const Icon(Icons.refresh),
                        label: const Text('إعادة المحاولة'),
                      ),
                    ],
                  ),
                ),
              )
            : ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
                children: [
                  for (final section in ScheduleSection.values) ...[
                    _sectionCard(section),
                    const SizedBox(height: 14),
                  ],
                ],
              ),
      ),
    );
  }

  Widget _sectionCard(ScheduleSection section) {
    final items = _of(section);
    final color = section.color;
    final busy = _busySection == section;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Colors.white, color.withValues(alpha: 0.07)],
          begin: AlignmentDirectional.topStart,
          end: AlignmentDirectional.bottomEnd,
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: color.withValues(alpha: 0.22)),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.12),
            blurRadius: 18,
            offset: const Offset(0, 7),
          ),
        ],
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
                  gradient: LinearGradient(
                    colors: [color, color.withValues(alpha: 0.65)],
                  ),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(section.icon, color: Colors.white, size: 23),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      section.label,
                      style: const TextStyle(
                        color: _ink,
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      items.isEmpty
                          ? 'لم يُرفع جدول بعد'
                          : '${items.length} ${items.length == 1 ? 'صورة' : 'صور'}',
                      style: const TextStyle(
                        color: _muted,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              busy
                  ? const Padding(
                      padding: EdgeInsets.all(10),
                      child: SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(strokeWidth: 2.5),
                      ),
                    )
                  : IconButton.filled(
                      tooltip: 'رفع صورة ${section.label}',
                      onPressed: _busySection == null
                          ? () => _upload(section)
                          : null,
                      style: IconButton.styleFrom(backgroundColor: color),
                      icon: const Icon(Icons.add_photo_alternate_rounded),
                    ),
            ],
          ),
          if (items.isNotEmpty) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                for (final (index, item) in items.indexed)
                  _thumbnail(items, index, item),
              ],
            ),
          ] else ...[
            const SizedBox(height: 12),
            InkWell(
              onTap: _busySection == null ? () => _upload(section) : null,
              borderRadius: BorderRadius.circular(16),
              child: Container(
                height: 84,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.06),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: color.withValues(alpha: 0.25)),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.cloud_upload_rounded, color: color, size: 28),
                    const SizedBox(height: 4),
                    Text(
                      'اضغط لرفع صورة الجدول',
                      style: TextStyle(
                        color: color,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _thumbnail(
    List<DepartmentSchedule> items,
    int index,
    DepartmentSchedule item,
  ) {
    const size = 104.0;
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        children: [
          Positioned.fill(
            child: InkWell(
              onTap: () => _view(items, index),
              borderRadius: BorderRadius.circular(16),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: _ScheduleImage(
                  image: _imageFor(item.imagePath),
                  fit: BoxFit.cover,
                ),
              ),
            ),
          ),
          PositionedDirectional(
            top: 4,
            end: 4,
            child: InkWell(
              onTap: () => _delete(item),
              customBorder: const CircleBorder(),
              child: Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.55),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.close_rounded,
                  color: Colors.white,
                  size: 15,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ScheduleImage extends StatelessWidget {
  const _ScheduleImage({required this.image, required this.fit});

  final Future<Uint8List> image;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Uint8List>(
      future: image,
      builder: (context, snapshot) {
        final bytes = snapshot.data;
        if (bytes != null) {
          return Image.memory(
            bytes,
            fit: fit,
            errorBuilder: (_, _, _) => _placeholder(Icons.broken_image_rounded),
          );
        }
        return _placeholder(
          snapshot.hasError ? Icons.broken_image_rounded : null,
        );
      },
    );
  }

  Widget _placeholder(IconData? icon) => ColoredBox(
    color: const Color(0xFFE8EEF5),
    child: Center(
      child: icon == null
          ? const SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : Icon(icon, color: _muted),
    ),
  );
}

class _ScheduleViewer extends StatefulWidget {
  const _ScheduleViewer({
    required this.count,
    required this.initialIndex,
    required this.imageAt,
  });

  final int count;
  final int initialIndex;
  final Future<Uint8List> Function(int index) imageAt;

  @override
  State<_ScheduleViewer> createState() => _ScheduleViewerState();
}

class _ScheduleViewerState extends State<_ScheduleViewer> {
  late final PageController _controller = PageController(
    initialPage: widget.initialIndex,
  );
  late int _index = widget.initialIndex;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog.fullscreen(
      backgroundColor: Colors.black,
      child: Stack(
        children: [
          PageView.builder(
            controller: _controller,
            itemCount: widget.count,
            onPageChanged: (i) => setState(() => _index = i),
            itemBuilder: (context, i) => InteractiveViewer(
              maxScale: 6,
              child: _ScheduleImage(
                image: widget.imageAt(i),
                fit: BoxFit.contain,
              ),
            ),
          ),
          PositionedDirectional(
            top: 12,
            end: 12,
            child: SafeArea(
              child: IconButton.filled(
                style: IconButton.styleFrom(
                  backgroundColor: Colors.white24,
                  foregroundColor: Colors.white,
                ),
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.close_rounded),
              ),
            ),
          ),
          if (widget.count > 1)
            Positioned(
              bottom: 20,
              left: 0,
              right: 0,
              child: SafeArea(
                child: Center(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white24,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      '${_index + 1} / ${widget.count}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
