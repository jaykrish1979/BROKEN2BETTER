import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:permission_handler/permission_handler.dart';

import '../data/document_scan_capture.dart';
import 'bill_crop_screen.dart';

/// Live camera with tap-to-focus, torch, gallery, auto-crop, then crop/retake.
class BillCameraScreen extends StatefulWidget {
  const BillCameraScreen({super.key, this.picker});

  final ImagePicker? picker;

  @override
  State<BillCameraScreen> createState() => _BillCameraScreenState();
}

class _BillCameraScreenState extends State<BillCameraScreen> with WidgetsBindingObserver {
  CameraController? _controller;
  Future<void>? _ready;
  String? _error;
  bool _torch = false;
  Offset? _focus;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _ready = _open();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller?.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final cam = _controller;
    if (cam == null || !cam.value.isInitialized) return;
    if (state == AppLifecycleState.inactive) {
      cam.dispose();
      _controller = null;
    } else if (state == AppLifecycleState.resumed) {
      _ready = _open();
      setState(() {});
    }
  }

  Future<void> _open() async {
    final status = await Permission.camera.request();
    if (!status.isGranted) {
      setState(() => _error = 'Camera permission denied');
      return;
    }
    try {
      final cameras = await availableCameras();
      final back = cameras.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.back,
        orElse: () => cameras.first,
      );
      final controller = CameraController(
        back,
        ResolutionPreset.high,
        enableAudio: false,
        imageFormatGroup: ImageFormatGroup.jpeg,
      );
      await controller.initialize();
      await controller.setFocusMode(FocusMode.auto);
      if (!mounted) {
        await controller.dispose();
        return;
      }
      await _controller?.dispose();
      setState(() {
        _controller = controller;
        _error = null;
      });
    } catch (e) {
      setState(() => _error = 'Camera failed: $e');
    }
  }

  Future<void> _toggleTorch() async {
    final cam = _controller;
    if (cam == null) return;
    try {
      _torch = !_torch;
      await cam.setFlashMode(_torch ? FlashMode.torch : FlashMode.off);
      setState(() {});
    } catch (_) {
      setState(() => _torch = false);
    }
  }

  Future<void> _tapFocus(TapDownDetails details, Size preview) async {
    final cam = _controller;
    if (cam == null || !cam.value.isInitialized) return;
    final offset = Offset(
      (details.localPosition.dx / preview.width).clamp(0.0, 1.0),
      (details.localPosition.dy / preview.height).clamp(0.0, 1.0),
    );
    try {
      await cam.setFocusPoint(offset);
      await cam.setExposurePoint(offset);
      setState(() => _focus = details.localPosition);
      Future<void>.delayed(const Duration(milliseconds: 700), () {
        if (mounted) setState(() => _focus = null);
      });
    } catch (_) {}
  }

  Future<void> _shoot() async {
    final cam = _controller;
    if (cam == null || !cam.value.isInitialized || cam.value.isTakingPicture) return;
    try {
      if (_torch) {
        // Keep torch; some devices reset flash on capture.
        await cam.setFlashMode(FlashMode.torch);
      }
      final file = await cam.takePicture();
      await _review(file.path, alreadyCropped: false);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Capture failed: $e')));
    }
  }

  Future<void> _gallery() async {
    final picker = widget.picker ?? ImagePicker();
    final file = await picker.pickImage(source: ImageSource.gallery, imageQuality: 95);
    if (file == null) return;
    await _review(file.path, alreadyCropped: false);
  }

  Future<void> _autoCrop() async {
    final path = await scanDocumentToJpeg();
    if (path == null) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Auto-crop is not available on this device. Use the camera frame instead.')),
      );
      return;
    }
    if (!mounted) return;
    Navigator.pop(context, path);
  }

  Future<void> _review(String path, {required bool alreadyCropped}) async {
    if (!mounted) return;
    if (alreadyCropped) {
      Navigator.pop(context, path);
      return;
    }
    final cropped = await Navigator.push<String>(
      context,
      MaterialPageRoute(builder: (_) => BillCropScreen(imagePath: path)),
    );
    if (cropped == null || !mounted) return;
    Navigator.pop(context, cropped);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: FutureBuilder<void>(
        future: _ready,
        builder: (context, snap) {
          final cam = _controller;
          if (_error != null) {
            return _ErrorPane(
              message: _error!,
              onGallery: _gallery,
              onClose: () => Navigator.pop(context),
            );
          }
          if (cam == null || !cam.value.isInitialized) {
            return const Center(child: CircularProgressIndicator());
          }
          return Stack(
            fit: StackFit.expand,
            children: [
              LayoutBuilder(
                builder: (context, constraints) {
                  final size = Size(constraints.maxWidth, constraints.maxHeight);
                  return GestureDetector(
                    onTapDown: (d) => _tapFocus(d, size),
                    child: CameraPreview(cam),
                  );
                },
              ),
              const IgnorePointer(child: _BillFrame()),
              if (_focus != null)
                Positioned(
                  left: _focus!.dx - 22,
                  top: _focus!.dy - 22,
                  child: IgnorePointer(
                    child: Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        border: Border.all(color: Colors.amber, width: 2),
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
                ),
              SafeArea(
                child: Column(
                  children: [
                    Row(
                      children: [
                        IconButton(
                          color: Colors.white,
                          onPressed: () => Navigator.pop(context),
                          icon: const Icon(Icons.close),
                        ),
                        const Spacer(),
                        IconButton(
                          color: Colors.white,
                          tooltip: 'Auto-crop bill',
                          onPressed: _autoCrop,
                          icon: const Icon(Icons.auto_fix_high_outlined),
                        ),
                        IconButton(
                          color: _torch ? Colors.amber : Colors.white,
                          tooltip: 'Torch',
                          onPressed: _toggleTorch,
                          icon: Icon(_torch ? Icons.flash_on : Icons.flash_off),
                        ),
                      ],
                    ),
                    const Spacer(),
                    const Text(
                      'Fit the bill in the frame. Tap to focus.',
                      style: TextStyle(color: Colors.white70),
                    ),
                    const SizedBox(height: 16),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                      child: Row(
                        children: [
                          IconButton.filledTonal(
                            onPressed: _gallery,
                            icon: const Icon(Icons.photo_library_outlined),
                            tooltip: 'Gallery',
                          ),
                          const Spacer(),
                          GestureDetector(
                            onTap: _shoot,
                            child: Container(
                              width: 74,
                              height: 74,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(color: Colors.white, width: 4),
                              ),
                              child: Center(
                                child: Container(
                                  width: 58,
                                  height: 58,
                                  decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                                ),
                              ),
                            ),
                          ),
                          const Spacer(),
                          const SizedBox(width: 48),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _BillFrame extends StatelessWidget {
  const _BillFrame();

  @override
  Widget build(BuildContext context) {
    return CustomPaint(painter: _FramePainter(), child: const SizedBox.expand());
  }
}

class _FramePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final hole = Rect.fromLTWH(size.width * 0.08, size.height * 0.16, size.width * 0.84, size.height * 0.56);
    final overlay = Path()..addRect(Offset.zero & size);
    final cut = Path()..addRRect(RRect.fromRectXY(hole, 16, 16));
    canvas.drawPath(
      Path.combine(PathOperation.difference, overlay, cut),
      Paint()..color = Colors.black45,
    );
    canvas.drawRRect(
      RRect.fromRectXY(hole, 16, 16),
      Paint()
        ..color = Colors.white70
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _ErrorPane extends StatelessWidget {
  const _ErrorPane({required this.message, required this.onGallery, required this.onClose});

  final String message;
  final VoidCallback onGallery;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: IconButton(onPressed: onClose, icon: const Icon(Icons.close, color: Colors.white)),
            ),
            const Spacer(),
            Text(message, style: const TextStyle(color: Colors.white), textAlign: TextAlign.center),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: onGallery,
              icon: const Icon(Icons.photo_library_outlined),
              label: const Text('Pick from gallery'),
            ),
            const Spacer(),
          ],
        ),
      ),
    );
  }
}
