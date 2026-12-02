import '../domain/parsed_receipt.dart';

/// Rebuild receipt-style rows from ML Kit blocks so left-column items and
/// right-column amounts land on the same line instead of jumbled `result.text`.
List<OcrTextLine> assembleReceiptLines(List<OcrTextLine> raw) {
  if (raw.isEmpty) return const [];
  final sorted = [...raw]..sort((a, b) {
      final dy = a.top.compareTo(b.top);
      if (dy != 0) return dy;
      return a.left.compareTo(b.left);
    });

  final rows = <List<OcrTextLine>>[];
  for (final line in sorted) {
    if (rows.isEmpty) {
      rows.add([line]);
      continue;
    }
    final row = rows.last;
    var rowTop = row.first.top;
    var rowBottom = row.first.bottom;
    for (final item in row) {
      if (item.top < rowTop) rowTop = item.top;
      if (item.bottom > rowBottom) rowBottom = item.bottom;
    }
    final rowMid = (rowTop + rowBottom) / 2;
    final height = (rowBottom - rowTop).abs();
    final threshold = height < 12 ? 12.0 : height * 0.55;
    if ((line.midY - rowMid).abs() <= threshold) {
      row.add(line);
    } else {
      rows.add([line]);
    }
  }

  return [
    for (final row in rows) _mergeRow(row),
  ];
}

String linesToRawText(List<OcrTextLine> lines) {
  return lines.map((l) => l.text.trim()).where((t) => t.isNotEmpty).join('\n');
}

OcrTextLine _mergeRow(List<OcrTextLine> row) {
  final ordered = [...row]..sort((a, b) => a.left.compareTo(b.left));
  final text = ordered.map((e) => e.text.trim()).where((t) => t.isNotEmpty).join('  ');
  var left = ordered.first.left;
  var top = ordered.first.top;
  var right = ordered.first.right;
  var bottom = ordered.first.bottom;
  for (final item in ordered) {
    if (item.left < left) left = item.left;
    if (item.top < top) top = item.top;
    if (item.right > right) right = item.right;
    if (item.bottom > bottom) bottom = item.bottom;
  }
  return OcrTextLine(text: text, left: left, top: top, right: right, bottom: bottom);
}
