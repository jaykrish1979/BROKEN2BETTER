import '../domain/ocr_engine.dart';
import '../domain/parsed_receipt.dart';

/// Test double — no ML Kit / camera.
class ScriptedOcrEngine implements OcrEngine {
  ScriptedOcrEngine(
    this.rawText, {
    this.engineName = 'mlkit',
    this.enhancedText,
    this.lines = const [],
    this.enhancedLines = const [],
  });

  final String rawText;
  final String engineName;
  final String? enhancedText;
  final List<OcrTextLine> lines;
  final List<OcrTextLine> enhancedLines;

  @override
  String get name => engineName;

  @override
  Future<OcrRawResult> recognizeFromPath(String imagePath) async {
    final enhanced = imagePath.contains('-enh');
    final text = enhanced && enhancedText != null ? enhancedText! : rawText;
    final useLines = enhanced && enhancedLines.isNotEmpty ? enhancedLines : lines;
    return OcrRawResult(rawText: text, engine: name, lines: useLines);
  }
}
