import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

Future<ImageSource?> _choosePhotoSource(
  BuildContext context, {
  required bool allowMultiple,
}) {
  final canUseCamera =
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);
  if (!canUseCamera) return Future.value(ImageSource.gallery);
  return showModalBottomSheet<ImageSource>(
    context: context,
    builder: (context) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            leading: const Icon(Icons.photo_library_outlined),
            title: const Text('اختيار صور من المعرض'),
            subtitle: allowMultiple
                ? const Text('يمكن تحديد أكثر من صورة')
                : null,
            onTap: () => Navigator.pop(context, ImageSource.gallery),
          ),
          ListTile(
            leading: const Icon(Icons.photo_camera_outlined),
            title: const Text('التقاط صورة بالكاميرا'),
            onTap: () => Navigator.pop(context, ImageSource.camera),
          ),
        ],
      ),
    ),
  );
}

Future<XFile?> pickPhoto(
  BuildContext context, {
  int imageQuality = 85,
  double? maxWidth = 2048,
  double? maxHeight = 2048,
}) async {
  final source = await _choosePhotoSource(context, allowMultiple: false);
  if (source == null || !context.mounted) return null;
  return ImagePicker().pickImage(
    source: source,
    imageQuality: imageQuality,
    maxWidth: maxWidth,
    maxHeight: maxHeight,
  );
}

Future<List<XFile>> pickPhotos(
  BuildContext context, {
  int imageQuality = 85,
  double? maxWidth = 2048,
  double? maxHeight = 2048,
}) async {
  final source = await _choosePhotoSource(context, allowMultiple: true);
  if (source == null || !context.mounted) return const [];

  final picker = ImagePicker();
  if (source == ImageSource.camera) {
    final photo = await picker.pickImage(
      source: source,
      imageQuality: imageQuality,
      maxWidth: maxWidth,
      maxHeight: maxHeight,
    );
    return photo == null ? const [] : [photo];
  }
  return picker.pickMultiImage(
    imageQuality: imageQuality,
    maxWidth: maxWidth,
    maxHeight: maxHeight,
  );
}

Future<void> showPhotoViewer(
  BuildContext context, {
  required Widget image,
  String? title,
}) => Navigator.of(context).push<void>(
  MaterialPageRoute(
    fullscreenDialog: true,
    builder: (_) => _PhotoViewerPage(image: image, title: title),
  ),
);

Future<void> showPhotoGalleryViewer(
  BuildContext context, {
  required List<Future<Uint8List>> images,
  required int initialIndex,
}) {
  assert(images.isNotEmpty);
  assert(initialIndex >= 0 && initialIndex < images.length);
  return Navigator.of(context).push<void>(
    MaterialPageRoute(
      fullscreenDialog: true,
      builder: (_) =>
          _PhotoGalleryViewerPage(images: images, initialIndex: initialIndex),
    ),
  );
}

class PhotoSelectionGallery extends StatelessWidget {
  const PhotoSelectionGallery({
    super.key,
    required this.files,
    required this.onRemove,
    this.size = 92,
  });

  final List<XFile> files;
  final ValueChanged<int> onRemove;
  final double size;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 8,
    runSpacing: 8,
    children: [
      for (final (index, file) in files.indexed)
        _PhotoSelectionTile(
          file: file,
          size: size,
          onRemove: () => onRemove(index),
        ),
    ],
  );
}

class _PhotoSelectionTile extends StatefulWidget {
  const _PhotoSelectionTile({
    required this.file,
    required this.size,
    required this.onRemove,
  });

  final XFile file;
  final double size;
  final VoidCallback onRemove;

  @override
  State<_PhotoSelectionTile> createState() => _PhotoSelectionTileState();
}

class _PhotoSelectionTileState extends State<_PhotoSelectionTile> {
  late Future<Uint8List> _bytes;

  @override
  void initState() {
    super.initState();
    _bytes = widget.file.readAsBytes();
  }

  @override
  void didUpdateWidget(covariant _PhotoSelectionTile oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.file != widget.file) _bytes = widget.file.readAsBytes();
  }

  @override
  Widget build(BuildContext context) => SizedBox(
    width: widget.size,
    height: widget.size,
    child: FutureBuilder<Uint8List>(
      future: _bytes,
      builder: (context, snapshot) {
        final bytes = snapshot.data;
        return Stack(
          children: [
            Positioned.fill(
              child: Material(
                color: const Color(0xFFEAF0F5),
                borderRadius: BorderRadius.circular(14),
                clipBehavior: Clip.antiAlias,
                child: bytes == null
                    ? Center(
                        child: Icon(
                          snapshot.hasError
                              ? Icons.broken_image_outlined
                              : Icons.image_outlined,
                          color: Colors.blueGrey,
                        ),
                      )
                    : InkWell(
                        onTap: () => showPhotoViewer(
                          context,
                          image: Image.memory(bytes, fit: BoxFit.contain),
                          title: widget.file.name,
                        ),
                        child: Image.memory(bytes, fit: BoxFit.cover),
                      ),
              ),
            ),
            PositionedDirectional(
              top: 3,
              end: 3,
              child: IconButton(
                visualDensity: VisualDensity.compact,
                style: IconButton.styleFrom(
                  backgroundColor: Colors.black54,
                  foregroundColor: Colors.white,
                  minimumSize: const Size(28, 28),
                  fixedSize: const Size(28, 28),
                  padding: EdgeInsets.zero,
                ),
                onPressed: widget.onRemove,
                icon: const Icon(Icons.close_rounded, size: 16),
              ),
            ),
          ],
        );
      },
    ),
  );
}

class _PhotoViewerPage extends StatelessWidget {
  const _PhotoViewerPage({required this.image, this.title});

  final Widget image;
  final String? title;

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: Text(title ?? 'عرض الصورة'),
      ),
      body: Center(
        child: InteractiveViewer(
          minScale: 1,
          maxScale: 6,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: size.width,
              maxHeight:
                  size.height -
                  kToolbarHeight -
                  MediaQuery.paddingOf(context).top -
                  MediaQuery.paddingOf(context).bottom,
            ),
            child: image,
          ),
        ),
      ),
    );
  }
}

class _PhotoGalleryViewerPage extends StatefulWidget {
  const _PhotoGalleryViewerPage({
    required this.images,
    required this.initialIndex,
  });

  final List<Future<Uint8List>> images;
  final int initialIndex;

  @override
  State<_PhotoGalleryViewerPage> createState() =>
      _PhotoGalleryViewerPageState();
}

class _PhotoGalleryViewerPageState extends State<_PhotoGalleryViewerPage> {
  late final PageController _pageController = PageController(
    initialPage: widget.initialIndex,
  );
  late int _currentIndex = widget.initialIndex;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Colors.black,
    appBar: AppBar(
      backgroundColor: Colors.black,
      foregroundColor: Colors.white,
      title: Text('${_currentIndex + 1} / ${widget.images.length}'),
    ),
    body: PageView.builder(
      controller: _pageController,
      itemCount: widget.images.length,
      onPageChanged: (index) => setState(() => _currentIndex = index),
      itemBuilder: (context, index) => FutureBuilder<Uint8List>(
        future: widget.images[index],
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(
              child: Text(
                'تعذر تحميل الصورة',
                style: TextStyle(color: Colors.white),
              ),
            );
          }
          final bytes = snapshot.data;
          if (bytes == null) {
            return const Center(child: CircularProgressIndicator());
          }
          return Center(
            child: InteractiveViewer(
              minScale: 1,
              maxScale: 6,
              child: Image.memory(bytes, fit: BoxFit.contain),
            ),
          );
        },
      ),
    ),
  );
}
