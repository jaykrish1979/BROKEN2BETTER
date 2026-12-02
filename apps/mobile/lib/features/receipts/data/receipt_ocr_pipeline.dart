import '../domain/ocr_engine.dart';
import '../domain/parsed_receipt.dart';
import 'ocr_image_enhance.dart';
import 'receipt_parser.dart';

typedef ImageEnhancer = Future<String?> Function(String path);

/// ML Kit first, then a contrast pass if the first read clearly missed the bill.
class ReceiptOcrPipeline {
  ReceiptOcrPipeline({
    required this.engine,
    required this.parser,
    this.enhancer = enhanceReceiptImage,
  });

  final OcrEngine engine;
  final ReceiptParser parser;
  final ImageEnhancer enhancer;

  Future<ParsedReceipt> process(String imagePath) async {
    final first = await engine.recognizeFromPath(imagePath);
    final parsed = parser.parse(first.rawText, lines: first.lines);
    if (!_needsSecondPass(first, parsed)) {
      return parsed.copyWith(enginePass: 'mlkit');
    }
    final enhancedPath = await enhancer(imagePath);
    if (enhancedPath == null) return parsed.copyWith(enginePass: 'mlkit');
    final second = await engine.recognizeFromPath(enhancedPath);
    final parsed2 = parser.parse(second.rawText, lines: second.lines);
    return _better(parsed, parsed2);
  }

  bool _needsSecondPass(OcrRawResult raw, ParsedReceipt parsed) {
    final lines = raw.rawText.trim().split(RegExp(r'\r?\n')).where((l) => l.trim().isNotEmpty).length;
    if (lines < 4) return true;
    if (parsed.amount == null) return true;
    if (parsed.confidence.amount < 0.75 && parsed.merchant == null) return true;
    return false;
  }

  ParsedReceipt _better(ParsedReceipt a, ParsedReceipt b) {
    final scoreA = _score(a);
    final scoreB = _score(b);
    if (scoreB > scoreA) return b.copyWith(enginePass: 'mlkit+enhance');
    return a.copyWith(enginePass: 'mlkit');
  }

  double _score(ParsedReceipt parsed) {
    var score = parsed.rawText.trim().length / 80;
    score += parsed.confidence.amount * 8;
    score += parsed.confidence.merchant * 3;
    score += parsed.confidence.date * 2;
    if (parsed.amount != null) score += 6;
    if (parsed.merchant != null) score += 2;
    score += parsed.lineItems.length;
    return score;
  }
}
