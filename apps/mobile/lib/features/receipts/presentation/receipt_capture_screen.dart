import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../../seed/phase1_users.dart';
import '../data/attachments_api.dart';
import '../data/mlkit_ocr_engine.dart';
import '../data/receipt_parser.dart';
import '../domain/ocr_engine.dart';
import '../domain/parsed_receipt.dart';
import 'receipt_prefill.dart';

/// Camera / gallery OCR. When [returnPrefill] is true, "Use on expense"
/// pops an [ExpensePrefill] for the Add Expense form.
class ReceiptCaptureScreen extends StatefulWidget {
  const ReceiptCaptureScreen({
    super.key,
    required this.ocrEngine,
    required this.parser,
    required this.api,
    this.picker,
    this.returnPrefill = false,
  });

  final OcrEngine ocrEngine;
  final ReceiptParser parser;
  final AttachmentsApi api;
  final ImagePicker? picker;
  final bool returnPrefill;

  @override
  State<ReceiptCaptureScreen> createState() => _ReceiptCaptureScreenState();
}

class _ReceiptCaptureScreenState extends State<ReceiptCaptureScreen> {
  final _prefill = ReceiptPrefillController();
  final _amount = TextEditingController();
  final _merchant = TextEditingController();
  final _date = TextEditingController();
  final _raw = TextEditingController();
  final _category = TextEditingController();
  final _payment = TextEditingController();
  final _notes = TextEditingController();

  bool _busy = false;
  String? _status;
  String? _attachmentId;
  Phase1User _user = phase1Jayan;
  ExpensePrefill? _draft;
  List<ReceiptLineItem> _lineItems = const [];

  @override
  void dispose() {
    _amount.dispose();
    _merchant.dispose();
    _date.dispose();
    _raw.dispose();
    _category.dispose();
    _payment.dispose();
    _notes.dispose();
    super.dispose();
  }

  Future<void> _pick(ImageSource source) async {
    final permission = source == ImageSource.camera ? Permission.camera : Permission.photos;
    final status = await permission.request();
    if (!status.isGranted && !status.isLimited) {
      setState(() => _status = 'Permission denied for ${source.name}');
      return;
    }

    final picker = widget.picker ?? ImagePicker();
    final file = await picker.pickImage(source: source, imageQuality: 85);
    if (file == null) return;

    setState(() {
      _busy = true;
      _status = 'Running ${widget.ocrEngine.name}…';
    });

    try {
      final ocr = await widget.ocrEngine.recognizeFromPath(file.path);
      final parsed = widget.parser.parse(ocr.rawText);
      _apply(parsed);
      setState(() => _status = 'Parsed. Review prefill, then attach.');
    } catch (e) {
      setState(() => _status = 'OCR failed: $e');
    } finally {
      setState(() => _busy = false);
    }
  }

  void _apply(ParsedReceipt parsed) {
    final draft = _prefill.fromParsed(parsed, attachmentId: _attachmentId);
    _draft = draft;
    _lineItems = parsed.lineItems;
    _amount.text = draft.amountInr ?? '';
    _merchant.text = draft.merchant ?? '';
    _date.text = draft.date == null
        ? ''
        : '${draft.date!.year.toString().padLeft(4, '0')}-${draft.date!.month.toString().padLeft(2, '0')}-${draft.date!.day.toString().padLeft(2, '0')}';
    _raw.text = draft.rawText ?? '';
    _category.text = draft.categoryName ?? '';
    _payment.text = draft.paymentMethodName ?? '';
    _notes.text = draft.notes ?? '';
  }

  ExpensePrefill _currentDraft() {
    DateTime? date;
    if (_date.text.trim().isNotEmpty) {
      date = DateTime.tryParse(_date.text.trim());
    }
    return ExpensePrefill(
      amountInr: _amount.text.trim().isEmpty ? null : _amount.text.trim(),
      merchant: _merchant.text.trim().isEmpty ? null : _merchant.text.trim(),
      date: date ?? _draft?.date,
      attachmentId: _attachmentId,
      rawText: _raw.text,
      categoryName: _category.text.trim().isEmpty ? null : _category.text.trim(),
      paymentMethodName: _payment.text.trim().isEmpty ? null : _payment.text.trim(),
      notes: _notes.text.trim().isEmpty ? null : _notes.text.trim(),
      source: _draft?.source,
      upiApp: _draft?.upiApp,
    );
  }

  Future<void> _attachMetadata() async {
    widget.api.user = _user;
    setState(() {
      _busy = true;
      _status = 'Posting metadata…';
    });
    try {
      final meta = await widget.api.createMetadata(
        originalFilename: 'receipt.jpg',
        mimeType: 'image/jpeg',
        byteSize: utf8Length(_raw.text),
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

  int utf8Length(String s) => s.length;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Scan receipt')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SegmentedButton<Phase1User>(
            segments: const [
              ButtonSegment(value: phase1Jayan, label: Text('Jayan')),
              ButtonSegment(value: phase1Shinoj, label: Text('Shinoj')),
            ],
            selected: {_user},
            onSelectionChanged: (set) => setState(() => _user = set.first),
          ),
          const SizedBox(height: 12),
          Text(
            'On-device ML Kit. Receipts and UPI screenshots (GPay, PhonePe, Paytm) prefill amount, merchant, date, category, and payment method. Line items are added to notes when they can be read. Personal vs Roavan is unchanged.',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: _busy ? null : () => _pick(ImageSource.camera),
                  icon: const Icon(Icons.photo_camera),
                  label: const Text('Camera'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _busy ? null : () => _pick(ImageSource.gallery),
                  icon: const Icon(Icons.photo_library),
                  label: const Text('Gallery'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _merchant,
            decoration: const InputDecoration(labelText: 'Merchant (prefill)'),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _amount,
            decoration: const InputDecoration(labelText: 'Amount INR (prefill)'),
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _date,
            decoration: const InputDecoration(labelText: 'Date YYYY-MM-DD (prefill)'),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _category,
            decoration: const InputDecoration(labelText: 'Category (suggested)'),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _payment,
            decoration: const InputDecoration(labelText: 'Payment method (from UPI app or receipt)'),
          ),
          const SizedBox(height: 8),
          if (_lineItems.isNotEmpty) ...[
            Text('Line items', style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: 4),
            for (final item in _lineItems)
              ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                title: Text(item.description),
                trailing: Text(item.amount.label),
              ),
            const SizedBox(height: 8),
          ],
          TextField(
            controller: _notes,
            decoration: const InputDecoration(labelText: 'Notes (line items / paid via)'),
            maxLines: 4,
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _raw,
            decoration: const InputDecoration(labelText: 'Raw OCR text'),
            maxLines: 8,
          ),
          const SizedBox(height: 16),
          if (widget.returnPrefill)
            FilledButton(
              onPressed: () => context.pop(_currentDraft()),
              child: const Text('Use on expense'),
            ),
          const SizedBox(height: 8),
          FilledButton.tonal(
            onPressed: _busy ? null : _attachMetadata,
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
  const ReceiptCaptureHarness({super.key, required this.engine});

  final OcrEngine engine;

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
        api: AttachmentsApi(),
      ),
    );
  }
}

/// Standalone OCR demo. The full app uses [JaspApp] instead.
Widget buildOcrApp() {
  return ReceiptCaptureHarness(engine: MlKitOcrEngine());
}
