import 'models.dart';

/// Four Phase 1 split methods. Remainder paise go to the first participant
/// so the shares always sum to [amountPaise].
class SplitEngine {
  const SplitEngine();

  List<ExpenseParticipant> allocate({
    required int amountPaise,
    required SplitMethod method,
    required List<ExpenseParticipant> participants,
  }) {
    if (participants.isEmpty) return const [];
    switch (method) {
      case SplitMethod.equal:
        return _equal(amountPaise, participants);
      case SplitMethod.exact:
        return _exact(amountPaise, participants);
      case SplitMethod.percentage:
        return _percent(amountPaise, participants);
      case SplitMethod.shares:
        return _shares(amountPaise, participants);
    }
  }

  List<ExpenseParticipant> _equal(int amount, List<ExpenseParticipant> parts) {
    final n = parts.length;
    final base = amount ~/ n;
    var rem = amount - base * n;
    return [
      for (var i = 0; i < n; i++)
        parts[i].copyWith(sharePaise: base + (i == 0 ? rem : 0)),
    ];
  }

  List<ExpenseParticipant> _exact(int amount, List<ExpenseParticipant> parts) {
    final assigned = parts.map((p) => p.exactPaise ?? 0).toList();
    final sum = assigned.fold<int>(0, (a, b) => a + b);
    if (sum != amount) {
      throw ArgumentError('Exact shares $sum paise must equal $amount paise');
    }
    return [
      for (var i = 0; i < parts.length; i++)
        parts[i].copyWith(sharePaise: assigned[i], exactPaise: assigned[i]),
    ];
  }

  List<ExpenseParticipant> _percent(int amount, List<ExpenseParticipant> parts) {
    final percents = parts.map((p) => p.percent ?? 0).toList();
    final totalPct = percents.fold<double>(0, (a, b) => a + b);
    if ((totalPct - 100).abs() > 0.05) {
      throw ArgumentError('Percentages must sum to 100 (got $totalPct)');
    }
    final raw = percents.map((p) => (amount * p / 100).floor()).toList();
    var rem = amount - raw.fold<int>(0, (a, b) => a + b);
    return [
      for (var i = 0; i < parts.length; i++)
        parts[i].copyWith(
          sharePaise: raw[i] + (i == 0 ? rem : 0),
          percent: percents[i],
        ),
    ];
  }

  List<ExpenseParticipant> _shares(int amount, List<ExpenseParticipant> parts) {
    final units = parts.map((p) => p.shares ?? 1).toList();
    final total = units.fold<int>(0, (a, b) => a + b);
    if (total <= 0) {
      throw ArgumentError('Share units must be positive');
    }
    final raw = units.map((u) => (amount * u) ~/ total).toList();
    var rem = amount - raw.fold<int>(0, (a, b) => a + b);
    return [
      for (var i = 0; i < parts.length; i++)
        parts[i].copyWith(sharePaise: raw[i] + (i == 0 ? rem : 0), shares: units[i]),
    ];
  }

  /// Net from the current user's point of view: positive = others owe you.
  Map<String, int> nets({
    required String me,
    required List<Expense> expenses,
    required List<Settlement> settlements,
  }) {
    final out = <String, int>{};
    void add(String userId, int paise) {
      if (userId == me) return;
      out[userId] = (out[userId] ?? 0) + paise;
    }

    for (final e in expenses.where((e) => e.kind == ExpenseKind.shared)) {
      final ids = {e.paidByUserId, ...e.participants.map((p) => p.userId)};
      if (!ids.contains(me)) continue;
      for (final p in e.participants) {
        if (e.paidByUserId == me && p.userId != me) {
          add(p.userId, p.sharePaise);
        } else if (p.userId == me && e.paidByUserId != me) {
          add(e.paidByUserId, -p.sharePaise);
        }
      }
    }

    for (final s in settlements) {
      if (s.fromUserId == me) add(s.toUserId, s.amountPaise);
      if (s.toUserId == me) add(s.fromUserId, -s.amountPaise);
    }
    return out;
  }
}
