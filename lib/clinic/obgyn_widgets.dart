import 'dart:ui';

import 'dart:convert';

import 'package:flutter/material.dart';

const _ink = Color(0xFF1E1B3A);
const _muted = Color(0xFF6B7280);
const _blue = Color(0xFF3B82F6);

/// A frosted-glass card with a colored icon header, used across the OB/GYN
/// patient profile.
class ObgynGlassSection extends StatelessWidget {
  const ObgynGlassSection({
    super.key,
    required this.title,
    required this.icon,
    required this.color,
    required this.child,
    this.trailing,
  });

  final String title;
  final IconData icon;
  final Color color;
  final Widget child;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(24);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.14),
            blurRadius: 22,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  Colors.white.withValues(alpha: 0.72),
                  Colors.white.withValues(alpha: 0.45),
                ],
                begin: AlignmentDirectional.topStart,
                end: AlignmentDirectional.bottomEnd,
              ),
              borderRadius: radius,
              border: Border.all(color: Colors.white.withValues(alpha: 0.85)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Container(
                      width: 30,
                      height: 30,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [color, color.withValues(alpha: 0.65)],
                        ),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(icon, color: Colors.white, size: 17),
                    ),
                    const SizedBox(width: 9),
                    Expanded(
                      child: Text(
                        title,
                        style: const TextStyle(
                          color: _ink,
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    ?trailing,
                  ],
                ),
                const SizedBox(height: 10),
                child,
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A network image whose (signed) URL is resolved asynchronously.
class ObgynPhotoImage extends StatelessWidget {
  const ObgynPhotoImage({
    super.key,
    required this.url,
    required this.fit,
    this.onRetry,
  });

  final Future<String> url;
  final BoxFit fit;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<String>(
      future: url,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _placeholder(Icons.broken_image_rounded, retry: onRetry);
        }
        final data = snapshot.data;
        if (data == null) return _placeholder(null);
        if (data.startsWith('data:')) {
          try {
            return Image.memory(
              base64Decode(data.substring(data.indexOf(',') + 1)),
              fit: fit,
              errorBuilder: (context, error, stack) =>
                  _placeholder(Icons.broken_image_rounded, retry: onRetry),
            );
          } on FormatException {
            return _placeholder(Icons.broken_image_rounded, retry: onRetry);
          }
        }
        return Image.network(
          data,
          fit: fit,
          loadingBuilder: (context, child, progress) =>
              progress == null ? child : _placeholder(null),
          errorBuilder: (context, error, stack) =>
              _placeholder(Icons.broken_image_rounded, retry: onRetry),
        );
      },
    );
  }

  Widget _placeholder(IconData? icon, {VoidCallback? retry}) => ColoredBox(
    color: _blue.withValues(alpha: 0.10),
    child: Center(
      child: icon == null
          ? const SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : retry == null
          ? Icon(icon, color: _muted)
          : InkWell(
              onTap: retry,
              child: Padding(
                padding: const EdgeInsets.all(6),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.refresh_rounded, color: _muted, size: 22),
                    const SizedBox(height: 3),
                    Text(
                      'إعادة المحاولة',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: _muted,
                        fontSize: 9,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ),
    ),
  );
}

/// Full-screen, zoomable gallery over [count] images.
class ObgynPhotoViewer extends StatefulWidget {
  const ObgynPhotoViewer({
    super.key,
    required this.count,
    required this.initialIndex,
    required this.urlAt,
  });

  final int count;
  final int initialIndex;
  final Future<String> Function(int index) urlAt;

  @override
  State<ObgynPhotoViewer> createState() => _ObgynPhotoViewerState();
}

class _ObgynPhotoViewerState extends State<ObgynPhotoViewer> {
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
              maxScale: 5,
              child: ObgynPhotoImage(url: widget.urlAt(i), fit: BoxFit.contain),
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
