import 'package:google_mlkit_document_scanner/google_mlkit_document_scanner.dart';

/// Play services document scanner: crop + perspective. Free, on-device.
Future<String?> scanDocumentToJpeg() async {
  final scanner = DocumentScanner(
    options: DocumentScannerOptions(
      documentFormats: const {DocumentFormat.jpeg},
      mode: ScannerMode.full,
      isGalleryImport: true,
      pageLimit: 1,
    ),
  );
  try {
    final result = await scanner.scanDocument();
    final images = result.images ?? const <String>[];
    if (images.isEmpty) return null;
    return images.first;
  } catch (_) {
    return null;
  } finally {
    await scanner.close();
  }
}
