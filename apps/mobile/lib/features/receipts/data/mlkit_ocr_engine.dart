import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

import '../domain/ocr_engine.dart';
import '../domain/parsed_receipt.dart';
import 'ocr_layout.dart';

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
    final boxes = <OcrTextLine>[
      for (final block in result.blocks)
        for (final line in block.lines)
          OcrTextLine(
            text: line.text,
            left: line.boundingBox.left.toDouble(),
            top: line.boundingBox.top.toDouble(),
            right: line.boundingBox.right.toDouble(),
            bottom: line.boundingBox.bottom.toDouble(),
          ),
    ];
    final rows = assembleReceiptLines(boxes);
    final raw = rows.isEmpty ? result.text : linesToRawText(rows);
    return OcrRawResult(rawText: raw, engine: name, lines: rows);
  }

  Future<void> close() => _recognizer.close();
}
