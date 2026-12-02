import 'catalogs.dart';
import 'models.dart';
import 'split.dart';

const demoPassword = 'jasp123';

const jayan = UserAccount(
  id: '11111111-1111-4111-8111-111111111111',
  email: 'jayan@jasp.local',
  displayName: 'Jayan',
);

const shinoj = UserAccount(
  id: '22222222-2222-4222-8222-222222222222',
  email: 'shinoj@jasp.local',
  displayName: 'Shinoj',
);

const demoUsers = [jayan, shinoj];

Snapshot demoSnapshot({required DateTime now}) {
  const split = SplitEngine();
  final monthStart = DateTime(now.year, now.month, 1);

  final sharedDinner = split.allocate(
    amountPaise: 76650,
    method: SplitMethod.equal,
    participants: [
      ExpenseParticipant(userId: jayan.id),
      ExpenseParticipant(userId: shinoj.id),
    ],
  );
  final fuel = split.allocate(
    amountPaise: 204900,
    method: SplitMethod.shares,
    participants: [
      ExpenseParticipant(userId: jayan.id, shares: 2),
      ExpenseParticipant(userId: shinoj.id, shares: 1),
    ],
  );

  final trip = Trip(
    id: 'trip-munnar',
    name: 'Munnar weekend',
    place: 'Munnar',
    startsOn: monthStart.add(const Duration(days: 2)),
    endsOn: monthStart.add(const Duration(days: 4)),
    memberIds: [jayan.id, shinoj.id],
    ownerId: jayan.id,
    notes: 'Hotel + fuel + dinner.',
  );

  final expenses = <Expense>[
    Expense(
      id: 'exp-grocery',
      title: 'Fresh Mart weekly',
      merchant: 'FRESH MART',
      amountPaise: 40250,
      kind: ExpenseKind.personal,
      necessity: Necessity.necessary,
      categoryId: 'cat-groceries',
      paymentMethodId: 'pay-upi',
      spentAt: DateTime(now.year, now.month, now.day).subtract(const Duration(hours: 5)),
      ownerId: jayan.id,
      paidByUserId: jayan.id,
      splitMethod: SplitMethod.equal,
      participants: [ExpenseParticipant(userId: jayan.id, sharePaise: 40250)],
      createdAt: now,
    ),
    Expense(
      id: 'exp-saffron',
      title: 'Saffron Kitchen',
      merchant: 'SAFFRON KITCHEN',
      amountPaise: 76650,
      kind: ExpenseKind.shared,
      necessity: Necessity.optional,
      categoryId: 'cat-dining',
      paymentMethodId: 'pay-upi',
      spentAt: monthStart.add(const Duration(days: 3, hours: 21)),
      ownerId: jayan.id,
      paidByUserId: jayan.id,
      tripId: trip.id,
      splitMethod: SplitMethod.equal,
      participants: sharedDinner,
      createdAt: now,
    ),
    Expense(
      id: 'exp-fuel',
      title: 'Indian Oil fill',
      merchant: 'INDIAN OIL',
      amountPaise: 204900,
      kind: ExpenseKind.shared,
      necessity: Necessity.necessary,
      categoryId: 'cat-fuel',
      paymentMethodId: 'pay-credit',
      spentAt: monthStart.add(const Duration(days: 2, hours: 9)),
      ownerId: shinoj.id,
      paidByUserId: shinoj.id,
      tripId: trip.id,
      splitMethod: SplitMethod.shares,
      participants: fuel,
      createdAt: now,
    ),
    Expense(
      id: 'exp-hotel',
      title: 'Tea County stay',
      merchant: 'Tea County',
      amountPaise: 640000,
      kind: ExpenseKind.shared,
      necessity: Necessity.luxury,
      categoryId: 'cat-hotel',
      paymentMethodId: 'pay-credit',
      spentAt: monthStart.add(const Duration(days: 2)),
      ownerId: jayan.id,
      paidByUserId: jayan.id,
      tripId: trip.id,
      splitMethod: SplitMethod.equal,
      participants: split.allocate(
        amountPaise: 640000,
        method: SplitMethod.equal,
        participants: [
          ExpenseParticipant(userId: jayan.id),
          ExpenseParticipant(userId: shinoj.id),
        ],
      ),
      createdAt: now,
    ),
    Expense(
      id: 'exp-mileage',
      title: 'Airport run',
      merchant: 'Mileage',
      amountPaise: 26400,
      kind: ExpenseKind.shared,
      necessity: Necessity.necessary,
      categoryId: 'cat-mileage',
      paymentMethodId: 'pay-cash',
      spentAt: monthStart.add(const Duration(days: 4, hours: 11)),
      ownerId: jayan.id,
      paidByUserId: jayan.id,
      splitMethod: SplitMethod.equal,
      distanceKm: 22,
      ratePaisePerKm: 1200,
      participants: split.allocate(
        amountPaise: 26400,
        method: SplitMethod.equal,
        participants: [
          ExpenseParticipant(userId: jayan.id),
          ExpenseParticipant(userId: shinoj.id),
        ],
      ),
      createdAt: now,
    ),
    Expense(
      id: 'exp-movie',
      title: 'Weekend movie',
      amountPaise: 45000,
      kind: ExpenseKind.personal,
      necessity: Necessity.optional,
      categoryId: 'cat-entertainment',
      paymentMethodId: 'pay-wallet',
      spentAt: now.subtract(const Duration(days: 8)),
      ownerId: jayan.id,
      paidByUserId: jayan.id,
      splitMethod: SplitMethod.equal,
      participants: [ExpenseParticipant(userId: jayan.id, sharePaise: 45000)],
      createdAt: now,
    ),
  ];

  return Snapshot(
    users: demoUsers,
    categories: seededCategories,
    paymentMethods: seededPaymentMethods,
    expenses: expenses,
    trips: [trip],
    settlements: [
      Settlement(
        id: 'set-1',
        fromUserId: shinoj.id,
        toUserId: jayan.id,
        amountPaise: 20000,
        settledAt: monthStart.add(const Duration(days: 5)),
        note: 'UPI partial settle after dinner',
        tripId: trip.id,
      ),
    ],
    budgets: [
      Budget(
        id: 'bud-overall',
        month: now.month,
        year: now.year,
        limitPaise: 5000000,
        ownerId: jayan.id,
      ),
      Budget(
        id: 'bud-dining',
        categoryId: 'cat-dining',
        month: now.month,
        year: now.year,
        limitPaise: 800000,
        ownerId: jayan.id,
      ),
      Budget(
        id: 'bud-roavan',
        categoryId: 'cat-dining',
        month: now.month,
        year: now.year,
        limitPaise: 1000000,
        ownerId: jayan.id,
        kind: ExpenseKind.shared,
      ),
    ],
    recurring: [
      RecurringTemplate(
        id: 'rec-rent',
        title: 'House rent',
        amountPaise: 1800000,
        kind: ExpenseKind.shared,
        interval: RecurringInterval.monthly,
        nextRunOn: DateTime(now.year, now.month, 1),
        ownerId: jayan.id,
        paidByUserId: jayan.id,
        categoryId: 'cat-rent',
        paymentMethodId: 'pay-upi',
      ),
      RecurringTemplate(
        id: 'rec-fiber',
        title: 'Jio Fiber',
        amountPaise: 99900,
        kind: ExpenseKind.personal,
        interval: RecurringInterval.monthly,
        nextRunOn: DateTime(now.year, now.month, 5),
        ownerId: jayan.id,
        paidByUserId: jayan.id,
        categoryId: 'cat-internet',
        paymentMethodId: 'pay-upi',
      ),
    ],
    receipts: [
      ReceiptInboxItem(
        id: 'rcpt-inbox-1',
        filename: 'gpay-saffron.jpg',
        createdAt: now.subtract(const Duration(hours: 2)),
        merchant: 'SAFFRON KITCHEN',
        amountPaise: 76650,
      ),
    ],
    notices: [
      AppNotice(
        id: 'n-welcome',
        title: 'Welcome to JASP',
        body: 'Personal expenses stay private. Shared ones are visible to participants.',
        createdAt: now.subtract(const Duration(days: 1)),
        kind: 'info',
      ),
      AppNotice(
        id: 'n-budget',
        title: 'Dining budget at 80%',
        body: 'You have used 80% of this month’s dining budget.',
        createdAt: now.subtract(const Duration(hours: 6)),
        kind: 'budget_80',
      ),
    ],
  );
}
