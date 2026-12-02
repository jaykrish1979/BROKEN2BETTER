import 'dart:io';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';

import '../data/attachments_api.dart';
import '../data/mlkit_ocr_engine.dart';
import '../data/receipt_ocr_pipeline.dart';
import '../data/receipt_parser.dart';
import '../domain/ocr_engine.dart';
import '../domain/parsed_receipt.dart';
import 'bill_camera_screen.dart';
import 'receipt_prefill.dart';

/// Camera / gallery OCR. Review raw text + mapped fields before save.
class ReceiptCaptureScreen extends StatefulWidget {
  const ReceiptCaptureScreen({
    super.key,
    required this.ocrEngine,
    required this.parser,
    required this.api,
    this.picker,
    this.returnPrefill = false,
    this.autoLaunchCamera = false,
    this.initialRawText,
    this.pipeline,
  });

  final OcrEngine ocrEngine;
  final ReceiptParser parser;
  final AttachmentsApi api;
  final ImagePicker? picker;
  final bool returnPrefill;
  final bool autoLaunchCamera;
  final String? initialRawText;
  final ReceiptOcrPipeline? pipeline;

  @override
  State<ReceiptCaptureScreen> createState() => _ReceiptCaptureScreenState();
}

class _ReceiptCaptureScreenState extends State<ReceiptCaptureScreen> {
  final _prefill = ReceiptPrefillController();
  final _amount = TextEditingController();
  final _merchant = TextEditingController();
  final _date = TextEditingController();
  final _raw = TextEditingController();
  final _notes = TextEditingController();
  final _payment = TextEditingController();
  final _category = TextEditingController();

  bool _busy = false;
  bool _rawOpen = true;
  String? _status;
  String? _attachmentId;
  String? _imagePath;
  ParsedReceipt? _parsed;

  ReceiptOcrPipeline get _pipeline =>
      widget.pipeline ?? ReceiptOcrPipeline(engine: widget.ocrEngine, parser: widget.parser);

  @override
  void initState() {
    super.initState();
    if (widget.initialRawText != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _apply(widget.parser.parse(widget.initialRawText!), imagePath: null);
      });
    } else if (widget.autoLaunchCamera) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _openCamera();
      });
    }
  }

  @override
  void dispose() {
    _amount.dispose();
    _merchant.dispose();
    _date.dispose();
    _raw.dispose();
    _notes.dispose();
    _payment.dispose();
    _category.dispose();
    super.dispose();
  }

  Future<void> _openCamera() async {
    if (!mounted) return;
    final path = await Navigator.of(context).push<String>(
      MaterialPageRoute(builder: (_) => BillCameraScreen(picker: widget.picker)),
    );
    if (path == null) return;
    await _ocr(path);
  }

  Future<void> _gallery() async {
    final picker = widget.picker ?? ImagePicker();
    final file = await picker.pickImage(source: ImageSource.gallery, imageQuality: 95);
    if (file == null) return;
    await _ocr(file.path);
  }

  Future<void> _ocr(String path) async {
    setState(() {
      _busy = true;
      _imagePath = path;
      _status = 'Reading text…';
    });
    try {
      final parsed = await _pipeline.process(path);
      _apply(parsed, imagePath: path);
      setState(() {
        _status = parsed.amount == null
            ? 'Could not find a total. Edit the fields from the raw text — numbers are never guessed.'
            : 'Review the mapped fields, then save. Raw OCR is below.';
      });
    } catch (e) {
      setState(() => _status = 'OCR failed: $e');
    } finally {
      setState(() => _busy = false);
    }
  }

  void _apply(ParsedReceipt parsed, {String? imagePath}) {
    final draft = _prefill.fromParsed(parsed, attachmentId: _attachmentId, imagePath: imagePath ?? _imagePath);
    _parsed = parsed;
    _amount.text = draft.amountInr ?? '';
    _merchant.text = draft.merchant ?? '';
    _date.text = draft.date == null ? '' : DateFormat('yyyy-MM-dd').format(draft.date!);
    _raw.text = draft.rawText ?? '';
    _notes.text = draft.notes ?? '';
    _payment.text = draft.paymentMethodName ?? '';
    _category.text = draft.categoryName ?? '';
    if (imagePath != null) _imagePath = imagePath;
    if (mounted) setState(() {});
  }

  void _reparseRaw() {
    final parsed = widget.parser.parse(_raw.text);
    _apply(parsed, imagePath: _imagePath);
    setState(() => _status = 'Re-mapped from the raw text. Check amount and merchant.');
  }

  ExpensePrefill _currentDraft() {
    DateTime? date;
    if (_date.text.trim().isNotEmpty) {
      date = DateTime.tryParse(_date.text.trim());
    }
    return ExpensePrefill(
      amountInr: _amount.text.trim().isEmpty ? null : _amount.text.trim(),
      merchant: _merchant.text.trim().isEmpty ? null : _merchant.text.trim(),
      date: date ?? _parsed?.date,
      attachmentId: _attachmentId,
      rawText: _raw.text,
      categoryName: _category.text.trim().isEmpty ? null : _category.text.trim(),
      paymentMethodName: _payment.text.trim().isEmpty ? null : _payment.text.trim(),
      notes: _notes.text.trim().isEmpty ? null : _notes.text.trim(),
      source: _parsed?.source,
      upiApp: _parsed?.upiApp,
      imagePath: _imagePath,
    );
  }

  Future<void> _attachMetadata() async {
    setState(() {
      _busy = true;
      _status = 'Posting metadata…';
    });
    try {
      final meta = await widget.api.createMetadata(
        originalFilename: 'receipt.jpg',
        mimeType: 'image/jpeg',
        byteSize: _raw.text.length,
      );
      _attachmentId = meta['id'] as String?;
      if (_attachmentId != null && _raw.text.isNotEmpty) {
        await widget.api.postOcr(
          attachmentId: _attachmentId!,
          engine: widget.ocrEngine.name,
          parsed: widget.parser.parse(_raw.text),
        );
      }
      setState(() => _status = 'Saved attachment $_attachmentId');
    } catch (e) {
      setState(() => _status = 'API not reachable (ok in local OCR-only tests): $e');
    } finally {
      setState(() => _busy = false);
    }
  }

  String _confidenceLabel(double value) {
    if (value >= 0.85) return 'high';
    if (value >= 0.6) return 'ok';
    if (value > 0) return 'low';
    return 'missing';
  }

  @override
  Widget build(BuildContext context) {
    final conf = _parsed?.confidence;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Scan bill'),
        actions: [
          TextButton(
            onPressed: _busy ? null : _openCamera,
            child: const Text('Retake'),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'On-device ML Kit. Amounts are only filled when they appear on the bill or UPI screenshot.',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: 12),
          if (_imagePath == null && _parsed == null)
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed: _busy ? null : _openCamera,
                    icon: const Icon(Icons.photo_camera),
                    label: const Text('Camera'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _busy ? null : _gallery,
                    icon: const Icon(Icons.photo_library),
                    label: const Text('Gallery'),
                  ),
                ),
              ],
            ),
          if (_imagePath != null) ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: AspectRatio(
                aspectRatio: 4 / 3,
                child: Image.file(File(_imagePath!), fit: BoxFit.cover),
              ),
            ),
            const SizedBox(height: 12),
          ],
          if (_parsed != null) ...[
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                Chip(label: Text(_parsed!.source == ReceiptSource.upi ? 'UPI screenshot' : 'Printed bill')),
                Chip(label: Text('Amount ${_confidenceLabel(conf?.amount ?? 0)}')),
                Chip(label: Text('Merchant ${_confidenceLabel(conf?.merchant ?? 0)}')),
                Chip(label: Text(_parsed!.enginePass == 'mlkit+enhance' ? 'Enhanced pass' : 'ML Kit')),
              ],
            ),
            const SizedBox(height: 12),
            Text('Mapped fields', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            TextField(
              controller: _merchant,
              decoration: const InputDecoration(
                labelText: 'Merchant',
                helperText: 'Blank if OCR was not sure. Type over anything that looks wrong.',
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _amount,
              decoration: const InputDecoration(
                labelText: 'Amount INR',
                prefixText: '₹ ',
                helperText: 'Only filled from a printed total / paid line. Not summed from items.',
              ),
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _date,
              decoration: const InputDecoration(labelText: 'Date YYYY-MM-DD'),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _payment,
              decoration: const InputDecoration(labelText: 'Payment method'),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _category,
              decoration: const InputDecoration(labelText: 'Suggested category'),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _notes,
              decoration: const InputDecoration(
                labelText: 'Line items / notes',
                helperText: 'Copied onto the expense. Personal vs Roavan is not inferred.',
              ),
              maxLines: 5,
            ),
            const SizedBox(height: 12),
            ExpansionTile(
              initiallyExpanded: true,
              title: const Text('Raw OCR text'),
              subtitle: const Text('Fix the text and tap Re-map if the fields are wrong'),
              onExpansionChanged: (open) => setState(() => _rawOpen = open),
              children: [
                TextField(
                  controller: _raw,
                  decoration: const InputDecoration(labelText: 'Raw text'),
                  maxLines: _rawOpen ? 10 : 3,
                ),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton.icon(
                    onPressed: _reparseRaw,
                    icon: const Icon(Icons.refresh),
                    label: const Text('Re-map fields'),
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: 16),
          if (widget.returnPrefill)
            FilledButton(
              onPressed: _parsed == null && _amount.text.isEmpty && _merchant.text.isEmpty
                  ? null
                  : () => context.pop(_currentDraft()),
              child: const Text('Use on expense'),
            ),
          const SizedBox(height: 8),
          FilledButton.tonal(
            onPressed: _busy || _raw.text.isEmpty ? null : _attachMetadata,
            child: const Text('Post metadata + OCR (optional API)'),
          ),
          if (_busy) const Padding(padding: EdgeInsets.all(16), child: LinearProgressIndicator()),
          if (_status != null)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Text(_status!),
            ),
        ],
      ),
    );
  }
}

/// Lets tests inject a scripted engine without Android.
class ReceiptCaptureHarness extends StatelessWidget {
  const ReceiptCaptureHarness({super.key, required this.engine, this.initialRawText});

  final OcrEngine engine;
  final String? initialRawText;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      theme: ThemeData(useMaterial3: true, colorSchemeSeed: Colors.teal),
      darkTheme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: Colors.teal,
        brightness: Brightness.dark,
      ),
      home: ReceiptCaptureScreen(
        ocrEngine: engine,
        parser: ReceiptParser(),
        api: AttachmentsApi(baseUrl: 'http://127.0.0.1:3000/v1'),
        initialRawText: initialRawText,
      ),
    );
  }
}

/// Standalone OCR demo. The full app uses [JaspApp] instead.
Widget buildOcrApp() {
  return ReceiptCaptureHarness(engine: MlKitOcrEngine());
}
