import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../data/catalog_match.dart';
import '../../data/controller.dart';
import '../../data/defaults.dart';
import '../../data/models.dart';
import '../../data/money.dart';
import '../../features/receipts/presentation/receipt_prefill.dart';
import '../../ui/widgets.dart';

class AddExpenseScreen extends StatefulWidget {
  const AddExpenseScreen({
    super.key,
    this.expenseId,
    this.initialKind,
    this.initialTripId,
    this.openScanner = false,
    this.isMileage = false,
    this.receiptId,
    this.initialMerchant,
    this.initialAmountPaise,
  });

  final String? expenseId;
  final ExpenseKind? initialKind;
  final String? initialTripId;
  final bool openScanner;
  final bool isMileage;
  final String? receiptId;
  final String? initialMerchant;
  final int? initialAmountPaise;

  @override
  State<AddExpenseScreen> createState() => _AddExpenseScreenState();
}

class _AddExpenseScreenState extends State<AddExpenseScreen> {
  final _form = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _merchant = TextEditingController();
  final _amount = TextEditingController();
  final _notes = TextEditingController();
  late DateTime _spentAt;
  late ExpenseKind _kind;
  Necessity _necessity = Necessity.necessary;
  String? _categoryId;
  String? _paymentId;
  String? _tripId;
  String? _paidBy;
  SplitMethod _split = SplitMethod.equal;
  final Map<String, bool> _selected = {};
  final Map<String, TextEditingController> _exact = {};
  final Map<String, TextEditingController> _pct = {};
  final Map<String, TextEditingController> _shares = {};
  String? _attachmentId;
  bool _didOpenScanner = false;
  bool _mileage = false;
  final _km = TextEditingController();
  final _rate = TextEditingController(text: kDefaultMileageRateInr.toStringAsFixed(0));

  @override
  void initState() {
    super.initState();
    final app = context.read<JaspController>();
    _spentAt = DateTime.now();
    _kind = widget.initialKind ?? ExpenseKind.personal;
    _mileage = widget.isMileage;
    if (_mileage) {
      _title.text = 'Mileage';
      _categoryId = app.categories.any((c) => c.id == 'cat-mileage')
          ? 'cat-mileage'
          : app.categories.first.id;
    }
    if (widget.initialMerchant != null) {
      _merchant.text = widget.initialMerchant!;
      if (_title.text.isEmpty) _title.text = widget.initialMerchant!;
    }
    if (widget.initialAmountPaise != null) {
      _amount.text = (widget.initialAmountPaise! / 100).toStringAsFixed(2);
    }
    _attachmentId = widget.receiptId;
    _categoryId ??= app.categories.first.id;
    _paymentId = app.paymentMethods.first.id;
    _paidBy = app.me?.id;
    _tripId = widget.initialTripId;
    for (final u in app.users) {
      _selected[u.id] = u.id == app.me?.id || u.id != app.me?.id;
      _exact[u.id] = TextEditingController();
      _pct[u.id] = TextEditingController();
      _shares[u.id] = TextEditingController(text: '1');
    }
    if (_kind == ExpenseKind.personal) {
      for (final id in _selected.keys) {
        _selected[id] = id == app.me?.id;
      }
    }
    final existing = widget.expenseId == null ? null : app.expenseById(widget.expenseId!);
    if (existing != null) {
      _title.text = existing.title;
      _merchant.text = existing.merchant ?? '';
      _amount.text = (existing.amountPaise / 100).toStringAsFixed(2);
      _notes.text = existing.notes ?? '';
      _spentAt = existing.spentAt;
      _kind = existing.kind;
      _necessity = existing.necessity;
      _categoryId = existing.categoryId;
      _paymentId = existing.paymentMethodId;
      _tripId = existing.tripId;
      _paidBy = existing.paidByUserId;
      _split = existing.splitMethod;
      _attachmentId = existing.attachmentId;
      if (existing.distanceKm != null) {
        _mileage = true;
        _km.text = '${existing.distanceKm}';
        if (existing.ratePaisePerKm != null) {
          _rate.text = (existing.ratePaisePerKm! / 100).toStringAsFixed(2);
        }
      }
      for (final id in _selected.keys) {
        _selected[id] = existing.participants.any((p) => p.userId == id);
      }
      for (final p in existing.participants) {
        if (p.exactPaise != null) _exact[p.userId]?.text = (p.exactPaise! / 100).toStringAsFixed(2);
        if (p.percent != null) _pct[p.userId]?.text = p.percent!.toString();
        if (p.shares != null) _shares[p.userId]?.text = '${p.shares}';
      }
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (widget.openScanner && !_didOpenScanner) {
      _didOpenScanner = true;
      WidgetsBinding.instance.addPostFrameCallback((_) => _scan());
    }
  }

  @override
  void dispose() {
    _title.dispose();
    _merchant.dispose();
    _amount.dispose();
    _notes.dispose();
    _km.dispose();
    _rate.dispose();
    for (final c in [..._exact.values, ..._pct.values, ..._shares.values]) {
      c.dispose();
    }
    super.dispose();
  }

  void _recomputeMileage() {
    final km = double.tryParse(_km.text.trim());
    final rate = double.tryParse(_rate.text.trim());
    if (km == null || rate == null || km <= 0 || rate <= 0) return;
    _amount.text = (km * rate).toStringAsFixed(2);
    setState(() {});
  }

  Future<void> _scan() async {
    final prefill = await context.push<ExpensePrefill>('/receipts/scan');
    if (prefill == null || !mounted) return;
    final app = context.read<JaspController>();
    setState(() {
      if (prefill.amountInr != null) _amount.text = prefill.amountInr!;
      if (prefill.merchant != null) {
        _merchant.text = prefill.merchant!;
        if (_title.text.isEmpty) _title.text = prefill.merchant!;
      }
      if (prefill.date != null) _spentAt = prefill.date!;
      _attachmentId = prefill.attachmentId;
      if (prefill.notes != null && _notes.text.trim().isEmpty) {
        _notes.text = prefill.notes!;
      }
      final category = matchCatalog(app.categories, categoryLookupNames(prefill.categoryName));
      if (category != null) _categoryId = category.id;
      final payment = matchCatalog(app.paymentMethods, paymentLookupNames(prefill.paymentMethodName));
      if (payment != null) _paymentId = payment.id;
    });
  }

  List<ExpenseParticipant> _participants() {
    final ids = _selected.entries.where((e) => e.value).map((e) => e.key).toList();
    return [
      for (final id in ids)
        ExpenseParticipant(
          userId: id,
          exactPaise: _split == SplitMethod.exact ? parseRupeesToPaise(_exact[id]?.text ?? '0') : null,
          percent: _split == SplitMethod.percentage ? double.tryParse(_pct[id]?.text ?? '0') : null,
          shares: _split == SplitMethod.shares ? int.tryParse(_shares[id]?.text ?? '1') : null,
        ),
    ];
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final app = context.read<JaspController>();
    final me = app.me!;
    try {
      var amount = parseRupeesToPaise(_amount.text);
      double? km;
      int? ratePaise;
      if (_mileage) {
        km = double.tryParse(_km.text.trim());
        final rateInr = double.tryParse(_rate.text.trim());
        if (km == null || km <= 0 || rateInr == null || rateInr <= 0) {
          throw const FormatException('Enter kilometres and rate');
        }
        ratePaise = (rateInr * 100).round();
        amount = (km * ratePaise).round();
      }
      final draft = Expense(
        id: widget.expenseId ?? app.newId(),
        title: _title.text.trim().isEmpty ? (_merchant.text.trim().isEmpty ? 'Expense' : _merchant.text.trim()) : _title.text.trim(),
        merchant: _merchant.text.trim().isEmpty ? null : _merchant.text.trim(),
        amountPaise: amount,
        kind: _kind,
        necessity: _necessity,
        categoryId: _categoryId!,
        paymentMethodId: _paymentId!,
        spentAt: _spentAt,
        notes: _notes.text.trim().isEmpty ? null : _notes.text.trim(),
        ownerId: me.id,
        paidByUserId: _kind == ExpenseKind.shared ? (_paidBy ?? me.id) : me.id,
        tripId: _tripId,
        attachmentId: _attachmentId,
        distanceKm: km,
        ratePaisePerKm: ratePaise,
        splitMethod: _kind == ExpenseKind.shared ? _split : SplitMethod.equal,
        participants: _kind == ExpenseKind.shared
            ? _participants()
            : [ExpenseParticipant(userId: me.id, sharePaise: amount)],
        createdAt: DateTime.now(),
      );
      final saved = await app.saveExpense(draft, isNew: widget.expenseId == null);
      if (_attachmentId != null) {
        await app.attachReceiptToExpense(_attachmentId!, saved.id);
      }
      if (mounted) context.pop();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<JaspController>();
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.expenseId == null ? 'Add expense' : 'Edit expense'),
        actions: [
          TextButton.icon(
            onPressed: _scan,
            icon: const Icon(Icons.document_scanner_outlined),
            label: const Text('OCR'),
          ),
        ],
      ),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _title,
              decoration: const InputDecoration(labelText: 'Title'),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _merchant,
              decoration: const InputDecoration(labelText: 'Merchant'),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _amount,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(labelText: 'Amount (INR)', prefixText: '₹ '),
              validator: (v) {
                try {
                  if (parseRupeesToPaise(v ?? '') <= 0) return 'Enter an amount';
                } catch (_) {
                  return 'Invalid amount';
                }
                return null;
              },
            ),
            const SizedBox(height: 12),
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Date'),
              subtitle: Text(ymd(_spentAt)),
              trailing: const Icon(Icons.calendar_today_outlined),
              onTap: () async {
                final picked = await showDatePicker(
                  context: context,
                  initialDate: _spentAt,
                  firstDate: DateTime(2020),
                  lastDate: DateTime.now().add(const Duration(days: 1)),
                );
                if (picked != null) setState(() => _spentAt = picked);
              },
            ),
            const SizedBox(height: 8),
            SegmentedButton<ExpenseKind>(
              segments: const [
                ButtonSegment(value: ExpenseKind.personal, label: Text('Personal'), icon: Icon(Icons.lock_outline)),
                ButtonSegment(value: ExpenseKind.shared, label: Text('Roavan'), icon: Icon(Icons.groups_outlined)),
              ],
              selected: {_kind},
              onSelectionChanged: (set) => setState(() => _kind = set.first),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Mileage'),
              subtitle: const Text('km × INR/km. GPS later.'),
              value: _mileage,
              onChanged: (v) => setState(() {
                _mileage = v;
                if (v) {
                  _title.text = _title.text.isEmpty ? 'Mileage' : _title.text;
                  final mileageCat = app.categories.where((c) => c.id == 'cat-mileage');
                  if (mileageCat.isNotEmpty) _categoryId = mileageCat.first.id;
                  _recomputeMileage();
                }
              }),
            ),
            if (_mileage) ...[
              TextFormField(
                controller: _km,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(labelText: 'Kilometres'),
                onChanged: (_) => _recomputeMileage(),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _rate,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(labelText: 'Rate (INR per km)'),
                onChanged: (_) => _recomputeMileage(),
              ),
              const SizedBox(height: 12),
            ],
            const SizedBox(height: 12),
            DropdownButtonFormField<Necessity>(
              value: _necessity,
              decoration: const InputDecoration(labelText: 'Necessary / optional / luxury'),
              items: [
                for (final n in Necessity.values)
                  DropdownMenuItem(value: n, child: Text(necessityLabel(n))),
              ],
              onChanged: (v) => setState(() => _necessity = v ?? _necessity),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              value: _categoryId,
              decoration: const InputDecoration(labelText: 'Category'),
              items: [
                for (final c in app.categories) DropdownMenuItem(value: c.id, child: Text(c.name)),
              ],
              onChanged: (v) => setState(() => _categoryId = v),
            ),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                onPressed: () async {
                  final name = await _prompt(context, 'Custom category');
                  if (name != null && name.trim().isNotEmpty) {
                    final item = await app.addCustomCategory(name.trim());
                    setState(() => _categoryId = item.id);
                  }
                },
                child: const Text('Add custom category'),
              ),
            ),
            DropdownButtonFormField<String>(
              value: _paymentId,
              decoration: const InputDecoration(labelText: 'Payment method'),
              items: [
                for (final c in app.paymentMethods) DropdownMenuItem(value: c.id, child: Text(c.name)),
              ],
              onChanged: (v) => setState(() => _paymentId = v),
            ),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                onPressed: () async {
                  final name = await _prompt(context, 'Custom payment method');
                  if (name != null && name.trim().isNotEmpty) {
                    final item = await app.addCustomPayment(name.trim());
                    setState(() => _paymentId = item.id);
                  }
                },
                child: const Text('Add custom payment method'),
              ),
            ),
            DropdownButtonFormField<String?>(
              value: _tripId,
              decoration: const InputDecoration(labelText: 'Trip (optional)'),
              items: [
                const DropdownMenuItem(value: null, child: Text('None')),
                for (final t in app.trips) DropdownMenuItem(value: t.id, child: Text(t.name)),
              ],
              onChanged: (v) => setState(() => _tripId = v),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _notes,
              maxLines: 3,
              decoration: const InputDecoration(labelText: 'Notes'),
            ),
            if (_kind == ExpenseKind.shared) ...[
              const SizedBox(height: 16),
              Text('Split', style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                value: _paidBy,
                decoration: const InputDecoration(labelText: 'Paid by'),
                items: [
                  for (final u in app.users) DropdownMenuItem(value: u.id, child: Text(u.displayName)),
                ],
                onChanged: (v) => setState(() => _paidBy = v),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                children: [
                  for (final m in SplitMethod.values)
                    ChoiceChip(
                      label: Text(splitLabel(m)),
                      selected: _split == m,
                      onSelected: (_) => setState(() => _split = m),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              ...app.users.map((u) {
                return Column(
                  children: [
                    CheckboxListTile(
                      value: _selected[u.id] ?? false,
                      title: Text(u.displayName),
                      onChanged: (v) => setState(() => _selected[u.id] = v ?? false),
                    ),
                    if ((_selected[u.id] ?? false) && _split == SplitMethod.exact)
                      Padding(
                        padding: const EdgeInsets.only(left: 16, right: 16, bottom: 8),
                        child: TextField(
                          controller: _exact[u.id],
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          decoration: const InputDecoration(labelText: 'Exact INR'),
                        ),
                      ),
                    if ((_selected[u.id] ?? false) && _split == SplitMethod.percentage)
                      Padding(
                        padding: const EdgeInsets.only(left: 16, right: 16, bottom: 8),
                        child: TextField(
                          controller: _pct[u.id],
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          decoration: const InputDecoration(labelText: 'Percent'),
                        ),
                      ),
                    if ((_selected[u.id] ?? false) && _split == SplitMethod.shares)
                      Padding(
                        padding: const EdgeInsets.only(left: 16, right: 16, bottom: 8),
                        child: TextField(
                          controller: _shares[u.id],
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(labelText: 'Shares'),
                        ),
                      ),
                  ],
                );
              }),
            ],
            const SizedBox(height: 24),
            FilledButton(onPressed: _save, child: const Text('Save')),
          ],
        ),
      ),
    );
  }
}

Future<String?> _prompt(BuildContext context, String title) {
  final ctrl = TextEditingController();
  return showDialog<String>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: TextField(controller: ctrl, autofocus: true),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
        FilledButton(onPressed: () => Navigator.pop(ctx, ctrl.text), child: const Text('Add')),
      ],
    ),
  );
}
