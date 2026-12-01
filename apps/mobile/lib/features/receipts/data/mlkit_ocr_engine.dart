import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

import '../domain/ocr_engine.dart';
import '../domain/parsed_receipt.dart';

/// Default engine: on-device Google ML Kit (Latin script).
/// No paid cloud API. Requires Google Play services on the device for the
/// unbundled model (the Flutter plugin's default).
class MlKitOcrEngine implements OcrEngine {
  MlKitOcrEngine({TextRecognizer? recognizer})
      : _recognizer = recognizer ?? TextRecognizer(script: TextRecognitionScript.latin);

  final TextRecognizer _recognizer;

  @override
  String get name => 'mlkit';

  @override
  Future<OcrRawResult> recognizeFromPath(String imagePath) async {
    final input = InputImage.fromFilePath(imagePath);
    final result = await _recognizer.processImage(input);
    return OcrRawResult(rawText: result.text, engine: name);
  }

  Future<void> close() => _recognizer.close();
}
