import 'package:flutter/material.dart';

/// Full-screen viewer for the photo URLs the review API has made available.
class ReviewPhotoViewer extends StatefulWidget {
  ReviewPhotoViewer({
    super.key,
    required List<String> photos,
    this.initialIndex = 0,
  }) : assert(photos.isNotEmpty),
       assert(initialIndex >= 0 && initialIndex < photos.length),
       photos = List.unmodifiable(photos);

  final List<String> photos;
  final int initialIndex;

  @override
  State<ReviewPhotoViewer> createState() => _ReviewPhotoViewerState();
}

class _ReviewPhotoViewerState extends State<ReviewPhotoViewer> {
  late final PageController _pages;
  late final List<TransformationController> _transforms;
  late int _index;
  bool _zoomed = false;
  Offset _tapPosition = Offset.zero;
  int _retry = 0;

  @override
  void initState() {
    super.initState();
    _index = widget.initialIndex;
    _pages = PageController(initialPage: _index);
    _transforms = List.generate(widget.photos.length, (index) {
      final controller = TransformationController();
      controller.addListener(() {
        if (!mounted || index != _index) return;
        final zoomed = controller.value.getMaxScaleOnAxis() > 1.01;
        if (zoomed != _zoomed) setState(() => _zoomed = zoomed);
      });
      return controller;
    });
  }

  @override
  void dispose() {
    _pages.dispose();
    for (final controller in _transforms) {
      controller.dispose();
    }
    super.dispose();
  }

  void _resetZoom() => _transforms[_index].value = Matrix4.identity();

  void _toggleZoom(int index) {
    final controller = _transforms[index];
    if (controller.value.getMaxScaleOnAxis() > 1.01) {
      controller.value = Matrix4.identity();
    } else {
      const scale = 2.5;
      controller.value = Matrix4.diagonal3Values(scale, scale, 1)
        ..setTranslationRaw(
          -_tapPosition.dx * (scale - 1),
          -_tapPosition.dy * (scale - 1),
          0,
        );
    }
  }

  void _changePage(int page) {
    _resetZoom();
    setState(() {
      _index = page;
      _zoomed = false;
    });
  }

  Future<void> _retryPhoto(int index) async {
    await NetworkImage(widget.photos[index]).evict();
    if (mounted) setState(() => _retry++);
  }

  @override
  Widget build(BuildContext context) => Theme(
    data: ThemeData.dark(),
    child: Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        leading: IconButton(
          tooltip: 'Tutup foto',
          icon: const Icon(Icons.close),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(
          'Foto ulasan ${_index + 1} / ${widget.photos.length}',
          style: const TextStyle(fontSize: 16),
        ),
        actions: [
          IconButton(
            tooltip: 'Atur ulang zoom',
            onPressed: _zoomed ? _resetZoom : null,
            icon: const Icon(Icons.zoom_out_map_rounded),
          ),
        ],
      ),
      body: ScrollConfiguration(
        behavior: ScrollConfiguration.of(context).copyWith(overscroll: false),
        child: PageView.builder(
          controller: _pages,
          // While zoomed, horizontal drags pan the image rather than changing it.
          physics: _zoomed
              ? const NeverScrollableScrollPhysics()
              : const ClampingScrollPhysics(),
          itemCount: widget.photos.length,
          onPageChanged: _changePage,
          itemBuilder: (context, index) => InteractiveViewer(
            key: ValueKey('review-photo-zoom-$index'),
            transformationController: _transforms[index],
            minScale: 1,
            maxScale: 4,
            child: SizedBox.expand(
              child: Image.network(
                widget.photos[index],
                key: ValueKey('review-full-photo-$index-$_retry'),
                fit: BoxFit.contain,
                frameBuilder: (_, child, frame, _) => GestureDetector(
                  onDoubleTapDown: (details) =>
                      _tapPosition = details.localPosition,
                  onDoubleTap: () => _toggleZoom(index),
                  child: child,
                ),
                semanticLabel: 'Foto ulasan ${index + 1}',
                loadingBuilder: (_, child, progress) => progress == null
                    ? child
                    : const Center(child: CircularProgressIndicator()),
                errorBuilder: (_, _, _) => Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.broken_image_outlined, size: 40),
                      const SizedBox(height: 12),
                      const Text('Foto belum dapat dimuat.'),
                      TextButton.icon(
                        onPressed: () => _retryPhoto(index),
                        icon: const Icon(Icons.refresh),
                        label: const Text('Coba lagi'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (widget.photos.length > 1)
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    IconButton(
                      tooltip: 'Foto sebelumnya',
                      onPressed: _index > 0
                          ? () => _pages.animateToPage(
                              _index - 1,
                              duration: const Duration(milliseconds: 200),
                              curve: Curves.easeOut,
                            )
                          : null,
                      icon: const Icon(Icons.chevron_left_rounded),
                    ),
                    Text('${_index + 1} / ${widget.photos.length}'),
                    IconButton(
                      tooltip: 'Foto berikutnya',
                      onPressed: _index < widget.photos.length - 1
                          ? () => _pages.animateToPage(
                              _index + 1,
                              duration: const Duration(milliseconds: 200),
                              curve: Curves.easeOut,
                            )
                          : null,
                      icon: const Icon(Icons.chevron_right_rounded),
                    ),
                  ],
                ),
              const Text(
                'Cubit atau ketuk dua kali untuk zoom',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white70, fontSize: 12),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
