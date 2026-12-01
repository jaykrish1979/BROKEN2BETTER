import '../domain/ocr_engine.dart';
import '../domain/parsed_receipt.dart';
import 'attachments_api.dart';

/// Cloud Vision / Textract swap. Calls POST /v1/ocr/cloud which is 501 until
/// the Nest stub is implemented. Keep [MlKitOcrEngine] as the default.
class CloudOcrEngine implements OcrEngine {
  CloudOcrEngine(this._api);

  final AttachmentsApi _api;

  @override
  String get name => 'cloud_vision';

  @override
  Future<OcrRawResult> recognizeFromPath(String imagePath) async {
    await _api.requestCloudOcr(imagePath);
    throw StateError(
      'Cloud OCR is not enabled. Use MlKitOcrEngine or implement POST /v1/ocr/cloud.',
    );
  }
}
