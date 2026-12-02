import 'dart:io';

import 'package:image/image.dart' as img;

/// Contrast / grayscale pass for a second ML Kit read. No cloud APIs.
Future<String?> enhanceReceiptImage(String path) async {
  try {
    final bytes = await File(path).readAsBytes();
    final decoded = img.decodeImage(bytes);
    if (decoded == null) return null;
    var work = img.grayscale(decoded);
    work = img.adjustColor(work, contrast: 1.4, brightness: 1.04);
    work = img.normalize(work, min: 0, max: 255);
    final outPath = _enhancedPath(path);
    await File(outPath).writeAsBytes(img.encodeJpg(work, quality: 92));
    return outPath;
  } catch (_) {
    return null;
  }
}

Future<String?> cropReceiptImage({
  required String path,
  required double left,
  required double top,
  required double right,
  required double bottom,
}) async {
  try {
    final bytes = await File(path).readAsBytes();
    final decoded = img.decodeImage(bytes);
    if (decoded == null) return null;
    final x = (left.clamp(0, 1) * decoded.width).round();
    final y = (top.clamp(0, 1) * decoded.height).round();
    final w = ((right.clamp(0, 1) * decoded.width).round() - x).clamp(8, decoded.width - x);
    final h = ((bottom.clamp(0, 1) * decoded.height).round() - y).clamp(8, decoded.height - y);
    final cropped = img.copyCrop(decoded, x: x, y: y, width: w, height: h);
    final outPath = path.replaceFirst(RegExp(r'\.(jpg|jpeg|png|webp)$', caseSensitive: false), '-crop.jpg');
    final dest = outPath == path ? '$path-crop.jpg' : outPath;
    await File(dest).writeAsBytes(img.encodeJpg(cropped, quality: 92));
    return dest;
  } catch (_) {
    return null;
  }
}

String _enhancedPath(String path) {
  final replaced = path.replaceFirst(RegExp(r'\.(jpg|jpeg|png|webp)$', caseSensitive: false), '-enh.jpg');
  return replaced == path ? '$path-enh.jpg' : replaced;
}
