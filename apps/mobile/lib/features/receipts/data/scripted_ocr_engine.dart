import '../domain/ocr_engine.dart';
import '../domain/parsed_receipt.dart';

/// Test double — no ML Kit / camera.
class ScriptedOcrEngine implements OcrEngine {
  ScriptedOcrEngine(this.rawText, {this.engineName = 'mlkit'});

  final String rawText;
  final String engineName;

  @override
  String get name => engineName;

  @override
  Future<OcrRawResult> recognizeFromPath(String imagePath) async {
    return OcrRawResult(rawText: rawText, engine: name);
  }
}
