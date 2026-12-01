import 'parsed_receipt.dart';

/// Swap point: [MlKitOcrEngine] (default) vs [CloudOcrEngine] later.
abstract class OcrEngine {
  String get name;

  Future<OcrRawResult> recognizeFromPath(String imagePath);
}
