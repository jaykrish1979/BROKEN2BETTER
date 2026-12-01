import 'package:flutter_test/flutter_test.dart';
import 'package:jasp_mobile/data/models.dart';
import 'package:jasp_mobile/data/seed.dart';
import 'package:jasp_mobile/data/split.dart';

void main() {
  const engine = SplitEngine();

  test('equal split remainder goes to first participant', () {
    final got = engine.allocate(
      amountPaise: 10001,
      method: SplitMethod.equal,
      participants: const [
        ExpenseParticipant(userId: 'a'),
        ExpenseParticipant(userId: 'b'),
      ],
    );
    expect(got.map((p) => p.sharePaise).toList(), [5001, 5000]);
  });

  test('exact amounts must sum', () {
    expect(
      () => engine.allocate(
        amountPaise: 10000,
        method: SplitMethod.exact,
        participants: const [
          ExpenseParticipant(userId: 'a', exactPaise: 4000),
          ExpenseParticipant(userId: 'b', exactPaise: 5000),
        ],
      ),
      throwsArgumentError,
    );
  });

  test('percentage and shares', () {
    final pct = engine.allocate(
      amountPaise: 20000,
      method: SplitMethod.percentage,
      participants: const [
        ExpenseParticipant(userId: 'a', percent: 25),
        ExpenseParticipant(userId: 'b', percent: 75),
      ],
    );
    expect(pct.map((p) => p.sharePaise).toList(), [5000, 15000]);

    final shares = engine.allocate(
      amountPaise: 30000,
      method: SplitMethod.shares,
      participants: const [
        ExpenseParticipant(userId: 'a', shares: 2),
        ExpenseParticipant(userId: 'b', shares: 1),
      ],
    );
    expect(shares.map((p) => p.sharePaise).toList(), [20000, 10000]);
  });

  test('nets from shared expenses minus settlements', () {
    final dinner = engine.allocate(
      amountPaise: 10000,
      method: SplitMethod.equal,
      participants: [
        ExpenseParticipant(userId: jayan.id),
        ExpenseParticipant(userId: shinoj.id),
      ],
    );
    final nets = engine.nets(
      me: jayan.id,
      expenses: [
        Expense(
          id: '1',
          title: 'Dinner',
          amountPaise: 10000,
          kind: ExpenseKind.shared,
          necessity: Necessity.optional,
          categoryId: 'cat-dining',
          paymentMethodId: 'pay-upi',
          spentAt: DateTime.utc(2026, 1, 1),
          ownerId: jayan.id,
          paidByUserId: jayan.id,
          splitMethod: SplitMethod.equal,
          participants: dinner,
          createdAt: DateTime.utc(2026, 1, 1),
        ),
      ],
      settlements: [
        Settlement(
          id: 's',
          fromUserId: shinoj.id,
          toUserId: jayan.id,
          amountPaise: 2000,
          settledAt: DateTime.utc(2026, 1, 2),
        ),
      ],
    );
    expect(nets[shinoj.id], 3000);
  });
}
