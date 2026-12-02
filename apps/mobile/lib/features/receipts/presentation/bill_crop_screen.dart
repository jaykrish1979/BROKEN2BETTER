import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../data/ocr_image_enhance.dart';

/// Drag a crop box over the captured photo, then retake or use.
class BillCropScreen extends StatefulWidget {
  const BillCropScreen({super.key, required this.imagePath});

  final String imagePath;

  @override
  State<BillCropScreen> createState() => _BillCropScreenState();
}

class _BillCropScreenState extends State<BillCropScreen> {
  Rect _norm = const Rect.fromLTRB(0.06, 0.08, 0.94, 0.92);
  bool _busy = false;

  Future<void> _use() async {
    setState(() => _busy = true);
    final cropped = await cropReceiptImage(
      path: widget.imagePath,
      left: _norm.left,
      top: _norm.top,
      right: _norm.right,
      bottom: _norm.bottom,
    );
    if (!mounted) return;
    Navigator.pop(context, cropped ?? widget.imagePath);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: const Text('Crop bill'),
      ),
      body: Column(
        children: [
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: _Cropper(
                imagePath: widget.imagePath,
                normalized: _norm,
                onChanged: (rect) => setState(() => _norm = rect),
              ),
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _busy ? null : () => Navigator.pop(context),
                      child: const Text('Retake'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton(
                      onPressed: _busy ? null : _use,
                      child: _busy
                          ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                          : const Text('Use photo'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Cropper extends StatelessWidget {
  const _Cropper({
    required this.imagePath,
    required this.normalized,
    required this.onChanged,
  });

  final String imagePath;
  final Rect normalized;
  final ValueChanged<Rect> onChanged;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        return FutureBuilder<Size>(
          future: _imageSize(imagePath),
          builder: (context, snap) {
            final img = snap.data;
            if (img == null) {
              return const Center(child: CircularProgressIndicator());
            }
            final fitted = _contain(Size(constraints.maxWidth, constraints.maxHeight), img);
            return Stack(
              children: [
                Positioned(
                  left: fitted.left,
                  top: fitted.top,
                  width: fitted.width,
                  height: fitted.height,
                  child: Image.file(File(imagePath), fit: BoxFit.fill),
                ),
                Positioned(
                  left: fitted.left,
                  top: fitted.top,
                  width: fitted.width,
                  height: fitted.height,
                  child: _CropOverlay(
                    normalized: normalized,
                    onChanged: onChanged,
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }
}

class _CropOverlay extends StatelessWidget {
  const _CropOverlay({required this.normalized, required this.onChanged});

  final Rect normalized;
  final ValueChanged<Rect> onChanged;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final box = Size(constraints.maxWidth, constraints.maxHeight);
        Rect fromNorm(Rect r) => Rect.fromLTRB(
              r.left * box.width,
              r.top * box.height,
              r.right * box.width,
              r.bottom * box.height,
            );
        final crop = fromNorm(normalized);
        return Stack(
          children: [
            IgnorePointer(
              child: CustomPaint(size: box, painter: _DimPainter(crop)),
            ),
            Positioned.fromRect(
              rect: crop,
              child: GestureDetector(
                onPanUpdate: (d) {
                  final dx = d.delta.dx / box.width;
                  final dy = d.delta.dy / box.height;
                  onChanged(
                    Rect.fromLTRB(
                      (normalized.left + dx).clamp(0, 0.9),
                      (normalized.top + dy).clamp(0, 0.9),
                      (normalized.right + dx).clamp(0.1, 1),
                      (normalized.bottom + dy).clamp(0.1, 1),
                    ),
                  );
                },
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.white, width: 2),
                  ),
                ),
              ),
            ),
            ..._corners(box, crop),
          ],
        );
      },
    );
  }

  List<Widget> _corners(Size box, Rect crop) {
    const handles = [
      Alignment.topLeft,
      Alignment.topRight,
      Alignment.bottomLeft,
      Alignment.bottomRight,
    ];
    return [
      for (final align in handles)
        Positioned(
          left: (align.x < 0 ? crop.left : crop.right) - 14,
          top: (align.y < 0 ? crop.top : crop.bottom) - 14,
          child: GestureDetector(
            onPanUpdate: (d) {
              var left = normalized.left;
              var top = normalized.top;
              var right = normalized.right;
              var bottom = normalized.bottom;
              final dx = d.delta.dx / box.width;
              final dy = d.delta.dy / box.height;
              if (align.x < 0) left = (left + dx).clamp(0, right - 0.08);
              if (align.x > 0) right = (right + dx).clamp(left + 0.08, 1);
              if (align.y < 0) top = (top + dy).clamp(0, bottom - 0.08);
              if (align.y > 0) bottom = (bottom + dy).clamp(top + 0.08, 1);
              onChanged(Rect.fromLTRB(left, top, right, bottom));
            },
            child: Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
          ),
        ),
    ];
  }
}

class _DimPainter extends CustomPainter {
  _DimPainter(this.hole);
  final Rect hole;

  @override
  void paint(Canvas canvas, Size size) {
    final overlay = Path()..addRect(Offset.zero & size);
    final cut = Path()..addRect(hole);
    final path = Path.combine(PathOperation.difference, overlay, cut);
    canvas.drawPath(path, Paint()..color = Colors.black54);
  }

  @override
  bool shouldRepaint(covariant _DimPainter oldDelegate) => oldDelegate.hole != hole;
}

Future<Size> _imageSize(String path) async {
  final file = File(path);
  final bytes = await file.readAsBytes();
  final codec = await ui.instantiateImageCodec(bytes);
  final frame = await codec.getNextFrame();
  return Size(frame.image.width.toDouble(), frame.image.height.toDouble());
}

Rect _contain(Size box, Size image) {
  final scale = (box.width / image.width < box.height / image.height)
      ? box.width / image.width
      : box.height / image.height;
  final w = image.width * scale;
  final h = image.height * scale;
  return Rect.fromLTWH((box.width - w) / 2, (box.height - h) / 2, w, h);
}
