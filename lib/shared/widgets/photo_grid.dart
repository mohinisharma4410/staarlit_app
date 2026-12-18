import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:image_picker/image_picker.dart';

class PickedPhoto {
  const PickedPhoto(this.bytes, this.contentType);
  final Uint8List bytes;
  final String contentType;
}

/// Opens the gallery. Resized and compressed on-device before upload.
/// With [cropWith], the person then frames it 4:5 (pinch and drag) before
/// it uploads. Returns null if the user cancels.
Future<PickedPhoto?> pickPhoto({BuildContext? cropWith}) async {
  final file = await ImagePicker().pickImage(
    source: ImageSource.gallery,
    maxWidth: 1440,
    maxHeight: 1440,
    imageQuality: 85,
  );
  if (file == null) return null;
  final bytes = await file.readAsBytes();
  final isPng = file.name.toLowerCase().endsWith('.png');
  final picked = PickedPhoto(bytes, isPng ? 'image/png' : 'image/jpeg');
  if (cropWith == null || !cropWith.mounted) return picked;
  return Navigator.of(cropWith).push<PickedPhoto>(
    MaterialPageRoute(fullscreenDialog: true, builder: (_) => PhotoCropScreen(photo: picked)),
  );
}

/// Frame a photo 4:5 like the cards: pinch to zoom, drag to move. Pure
/// Flutter (no native cropper), so there's nothing to set up per platform.
class PhotoCropScreen extends StatefulWidget {
  const PhotoCropScreen({super.key, required this.photo, this.outputWidth = 960});
  final PickedPhoto photo;
  final double outputWidth;

  @override
  State<PhotoCropScreen> createState() => _PhotoCropScreenState();
}

class _PhotoCropScreenState extends State<PhotoCropScreen> {
  final _frame = GlobalKey();
  final _transform = TransformationController();
  Size? _imageSize;
  Size? _centeredFor;
  var _saving = false;

  @override
  void initState() {
    super.initState();
    ui.decodeImageFromList(widget.photo.bytes, (img) {
      if (mounted) setState(() => _imageSize = Size(img.width.toDouble(), img.height.toDouble()));
    });
  }

  @override
  void dispose() {
    _transform.dispose();
    super.dispose();
  }

  Future<void> _done() async {
    setState(() => _saving = true);
    try {
      final boundary = _frame.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await boundary.toImage(pixelRatio: widget.outputWidth / boundary.size.width);
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      if (!mounted || data == null) return;
      Navigator.of(context).pop(PickedPhoto(data.buffer.asUint8List(), 'image/png'));
    } catch (_) {
      // Couldn't render the crop: fall back to the whole photo.
      if (mounted) Navigator.of(context).pop(widget.photo);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: const Text('Move and scale'),
        actions: [
          TextButton(
            key: const Key('crop-done'),
            onPressed: _saving || _imageSize == null ? null : _done,
            child: const Text('Done', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: AspectRatio(
            aspectRatio: 4 / 5,
            child: LayoutBuilder(builder: (context, box) {
              final img = _imageSize;
              if (img == null) return const Center(child: CircularProgressIndicator());
              // The photo at "cover" size: fills the frame, overflowing one way.
              final scale = [box.maxWidth / img.width, box.maxHeight / img.height].reduce((a, b) => a > b ? a : b);
              final child = Size(img.width * scale, img.height * scale);
              if (_centeredFor != box.biggest) {
                _centeredFor = box.biggest;
                _transform.value = Matrix4.translationValues(
                    -(child.width - box.maxWidth) / 2, -(child.height - box.maxHeight) / 2, 0);
              }
              return RepaintBoundary(
                key: _frame,
                child: ClipRect(
                  child: InteractiveViewer(
                    transformationController: _transform,
                    constrained: false,
                    minScale: 1,
                    maxScale: 4,
                    boundaryMargin: EdgeInsets.zero,
                    child: SizedBox.fromSize(
                      size: child,
                      child: Image.memory(widget.photo.bytes, fit: BoxFit.cover),
                    ),
                  ),
                ),
              );
            }),
          ),
        ),
      ),
      bottomNavigationBar: const SafeArea(
        child: Padding(
          padding: EdgeInsets.all(16),
          child: Text(
            'This is how your photo shows on your card.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.white70),
          ),
        ),
      ),
    );
  }
}

/// Up to [max] photo slots; the first photo is the main one.
class PhotoGrid extends StatelessWidget {
  const PhotoGrid({
    super.key,
    required this.photos,
    required this.imageFor,
    required this.onAdd,
    required this.onRemove,
    this.onMakeMain,
    this.busy = false,
    this.max = 6,
  });

  final List<String> photos;
  final ImageProvider Function(String url) imageFor;
  final VoidCallback onAdd;
  final ValueChanged<String> onRemove;

  /// Moves a photo to the front (Phase 11). Tap a photo to see the options.
  final ValueChanged<String>? onMakeMain;
  final bool busy;
  final int max;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return GridView.count(
      crossAxisCount: 3,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 10,
      crossAxisSpacing: 10,
      childAspectRatio: 0.8,
      children: [
        for (var i = 0; i < max; i++)
          if (i < photos.length)
            _PhotoTile(
              key: ValueKey('photo-$i'),
              image: imageFor(photos[i]),
              isMain: i == 0,
              onRemove: () => onRemove(photos[i]),
              onMakeMain: i == 0 || onMakeMain == null ? null : () => onMakeMain!(photos[i]),
            )
          else
            Material(
              color: scheme.secondaryContainer.withValues(alpha: i == photos.length ? 1 : 0.45),
              borderRadius: BorderRadius.circular(16),
              child: InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: (busy || i != photos.length) ? null : onAdd,
                child: Center(
                  child: busy && i == photos.length
                      ? const SizedBox.square(dimension: 24, child: CircularProgressIndicator(strokeWidth: 2.5))
                      : Icon(Icons.add_a_photo_outlined, color: scheme.tertiary),
                ),
              ),
            ),
      ],
    );
  }
}

class _PhotoTile extends StatelessWidget {
  const _PhotoTile({super.key, required this.image, required this.isMain, required this.onRemove, this.onMakeMain});
  final ImageProvider image;
  final bool isMain;
  final VoidCallback onRemove;
  final VoidCallback? onMakeMain;

  Future<void> _options(BuildContext context) async {
    final pick = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              key: const Key('photo-make-main'),
              leading: const Icon(Icons.star_outline_rounded),
              title: const Text('Make this my main photo'),
              onTap: () => Navigator.of(context).pop('main'),
            ),
            ListTile(
              leading: const Icon(Icons.delete_outline_rounded),
              title: const Text('Remove'),
              onTap: () => Navigator.of(context).pop('remove'),
            ),
          ],
        ),
      ),
    );
    if (pick == 'main') onMakeMain?.call();
    if (pick == 'remove') onRemove();
  }

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: Stack(
        fit: StackFit.expand,
        children: [
          GestureDetector(
            onTap: onMakeMain == null ? null : () => _options(context),
            child: Image(image: image, fit: BoxFit.cover, errorBuilder: (context, e, s) => const ColoredBox(color: Colors.black12)),
          ),
          if (isMain)
            Positioned(
              left: 6,
              bottom: 6,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.circular(8)),
                child: const Text('Main', style: TextStyle(color: Colors.white, fontSize: 11)),
              ),
            ),
          Positioned(
            right: 4,
            top: 4,
            child: IconButton.filledTonal(
              visualDensity: VisualDensity.compact,
              iconSize: 16,
              tooltip: 'Remove photo',
              onPressed: onRemove,
              icon: const Icon(Icons.close),
            ),
          ),
        ],
      ),
    );
  }
}
