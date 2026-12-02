import 'reflect-metadata';
import * as bcrypt from 'bcrypt';
import dataSource from './data-source';
import {
  PHASE1_USERS,
  ROAVAN_GROUP,
  SYSTEM_CATEGORIES,
  SYSTEM_PAYMENT_METHODS,
} from '../users/phase1-users';
import { User } from '../users/user.entity';
import { Profile } from '../users/profile.entity';
import { Expense } from '../expenses/expense.entity';
import { ExpenseParticipant } from '../expenses/expense-participant.entity';
import { Trip } from '../trips/trip.entity';
import { TripMember } from '../trips/trip-member.entity';
import { Budget } from '../budgets/budget.entity';
import { RecurringExpense } from '../recurring/recurring-expense.entity';
import { Notification } from '../notifications/notification.entity';

const SEED_PASSWORD = process.env.SEED_PASSWORD ?? 'JaspPhase1!';

function skipDemoSeed(): boolean {
  const flag = (process.env.SKIP_DEMO_SEED ?? '').trim().toLowerCase();
  if (['1', 'true', 'yes'].includes(flag)) return true;
  if (['0', 'false', 'no'].includes(flag)) return false;
  return process.env.NODE_ENV === 'production';
}

const IDS = {
  roavan: ROAVAN_GROUP.id,
  tripGoa: '55555555-5555-4555-8555-555555555551',
  dinner: '55555555-5555-4555-8555-555555555552',
  jayanLunch: '55555555-5555-4555-8555-555555555553',
  shinojFuel: '55555555-5555-4555-8555-555555555554',
  goaHotel: '55555555-5555-4555-8555-555555555555',
  jayanBudget: '55555555-5555-4555-8555-555555555556',
  shinojBudget: '55555555-5555-4555-8555-555555555557',
  rent: '55555555-5555-4555-8555-555555555558',
};

async function upsertUser(
  email: string,
  id: string,
  displayName: string,
  passwordHash: string,
) {
  const repo = dataSource.getRepository(User);
  let user = await repo.findOne({ where: { id } });
  if (!user) {
    user = repo.create({ id, email, displayName, passwordHash, isActive: true });
  } else {
    user.email = email;
    user.displayName = displayName;
    user.passwordHash = passwordHash;
    user.isActive = true;
  }
  await repo.save(user);
  const profiles = dataSource.getRepository(Profile);
  const existing = await profiles.findOne({ where: { userId: id } });
  if (!existing) {
    await profiles.save(
      profiles.create({
        userId: id,
        locale: 'en-IN',
        currency: 'INR',
        theme: 'system',
        timezone: 'Asia/Calcutta',
      }),
    );
  }
}

async function seedExpense(row: Partial<Expense> & { id: string; participants: { userId: string; share: string }[] }) {
  const expenses = dataSource.getRepository(Expense);
  const parts = dataSource.getRepository(ExpenseParticipant);
  if (await expenses.findOne({ where: { id: row.id } })) return;
  const { participants, ...expense } = row;
  await expenses.save(expenses.create(expense));
  for (const p of participants) {
    await parts.save(
      parts.create({
        expenseId: row.id,
        userId: p.userId,
        shareAmountInr: p.share,
        percentage: participants.length === 2 && p.share === '383.25' ? '50.0000' : null,
        shares: '1',
      }),
    );
  }
}

async function run() {
  await dataSource.initialize();
  await dataSource.runMigrations();
  const passwordHash = await bcrypt.hash(SEED_PASSWORD, 10);
  await upsertUser(PHASE1_USERS.jayan.email, PHASE1_USERS.jayan.id, PHASE1_USERS.jayan.displayName, passwordHash);
  await upsertUser(PHASE1_USERS.shinoj.email, PHASE1_USERS.shinoj.id, PHASE1_USERS.shinoj.displayName, passwordHash);

  if (skipDemoSeed()) {
    // eslint-disable-next-line no-console
    console.log(
      'JASP seed: users upserted; skipping demo expenses/budgets/recurring (NODE_ENV=production or SKIP_DEMO_SEED).',
    );
    await dataSource.destroy();
    return;
  }

  const trips = dataSource.getRepository(Trip);
  const members = dataSource.getRepository(TripMember);
  if (!(await trips.findOne({ where: { id: IDS.roavan } }))) {
    await trips.save(
      trips.create({
        id: IDS.roavan,
        ownerId: PHASE1_USERS.jayan.id,
        name: ROAVAN_GROUP.name,
        place: ROAVAN_GROUP.place,
        notes: 'Shared household group. Both Jayan and Shinoj see Roavan totals, shares, who paid, and who owes whom. Personal expenses stay private.',
      }),
    );
    await members.save(
      members.create({ tripId: IDS.roavan, userId: PHASE1_USERS.jayan.id, role: 'owner' }),
    );
    await members.save(
      members.create({ tripId: IDS.roavan, userId: PHASE1_USERS.shinoj.id, role: 'member' }),
    );
  }

  if (!(await trips.findOne({ where: { id: IDS.tripGoa } }))) {
    await trips.save(
      trips.create({
        id: IDS.tripGoa,
        ownerId: PHASE1_USERS.jayan.id,
        name: 'Goa weekend',
        place: 'Goa',
        startsOn: '2026-11-14',
        endsOn: '2026-11-16',
        notes: 'Seed trip for Jayan and Shinoj',
      }),
    );
    await members.save(
      members.create({ tripId: IDS.tripGoa, userId: PHASE1_USERS.jayan.id, role: 'owner' }),
    );
    await members.save(
      members.create({ tripId: IDS.tripGoa, userId: PHASE1_USERS.shinoj.id, role: 'member' }),
    );
  }

  await seedExpense({
    id: IDS.jayanLunch,
    ownerId: PHASE1_USERS.jayan.id,
    paidByUserId: PHASE1_USERS.jayan.id,
    categoryId: SYSTEM_CATEGORIES.food,
    paymentMethodId: SYSTEM_PAYMENT_METHODS.upi,
    visibility: 'personal',
    splitMethod: 'equal',
    necessity: 'necessary',
    amountInr: '240.00',
    currency: 'INR',
    merchant: 'Local tiffin',
    note: 'Personal lunch',
    occurredOn: '2026-12-01',
    participants: [{ userId: PHASE1_USERS.jayan.id, share: '240.00' }],
  });

  await seedExpense({
    id: IDS.shinojFuel,
    ownerId: PHASE1_USERS.shinoj.id,
    paidByUserId: PHASE1_USERS.shinoj.id,
    categoryId: SYSTEM_CATEGORIES.fuel,
    paymentMethodId: SYSTEM_PAYMENT_METHODS.creditCard,
    visibility: 'personal',
    splitMethod: 'equal',
    necessity: 'necessary',
    amountInr: '1850.00',
    currency: 'INR',
    merchant: 'HP Petrol Pump',
    note: 'Personal commute',
    occurredOn: '2026-12-01',
    participants: [{ userId: PHASE1_USERS.shinoj.id, share: '1850.00' }],
  });

  await seedExpense({
    id: IDS.dinner,
    ownerId: PHASE1_USERS.jayan.id,
    paidByUserId: PHASE1_USERS.jayan.id,
    categoryId: SYSTEM_CATEGORIES.food,
    paymentMethodId: SYSTEM_PAYMENT_METHODS.upi,
    tripId: IDS.roavan,
    visibility: 'shared',
    splitMethod: 'equal',
    necessity: 'optional',
    amountInr: '766.50',
    currency: 'INR',
    merchant: 'Saffron Kitchen',
    note: 'Roavan equal split dinner',
    occurredOn: '2026-12-01',
    participants: [
      { userId: PHASE1_USERS.jayan.id, share: '383.25' },
      { userId: PHASE1_USERS.shinoj.id, share: '383.25' },
    ],
  });

  await seedExpense({
    id: IDS.goaHotel,
    ownerId: PHASE1_USERS.jayan.id,
    paidByUserId: PHASE1_USERS.shinoj.id,
    tripId: IDS.tripGoa,
    categoryId: SYSTEM_CATEGORIES.hotel,
    paymentMethodId: SYSTEM_PAYMENT_METHODS.creditCard,
    visibility: 'shared',
    splitMethod: 'equal',
    necessity: 'necessary',
    amountInr: '6400.00',
    currency: 'INR',
    merchant: 'Baga Inn',
    note: 'Trip hotel, Shinoj paid',
    occurredOn: '2026-11-14',
    participants: [
      { userId: PHASE1_USERS.jayan.id, share: '3200.00' },
      { userId: PHASE1_USERS.shinoj.id, share: '3200.00' },
    ],
  });

  const budgets = dataSource.getRepository(Budget);
  if (!(await budgets.findOne({ where: { id: IDS.jayanBudget } }))) {
    await budgets.save(
      budgets.create({
        id: IDS.jayanBudget,
        ownerId: PHASE1_USERS.jayan.id,
        categoryId: null,
        year: 2026,
        month: 12,
        amountInr: '25000.00',
        warnAtPercent: 80,
      }),
    );
  }
  if (!(await budgets.findOne({ where: { id: IDS.shinojBudget } }))) {
    await budgets.save(
      budgets.create({
        id: IDS.shinojBudget,
        ownerId: PHASE1_USERS.shinoj.id,
        categoryId: SYSTEM_CATEGORIES.fuel,
        year: 2026,
        month: 12,
        amountInr: '8000.00',
        warnAtPercent: 80,
      }),
    );
  }

  const recurring = dataSource.getRepository(RecurringExpense);
  if (!(await recurring.findOne({ where: { id: IDS.rent } }))) {
    await recurring.save(
      recurring.create({
        id: IDS.rent,
        ownerId: PHASE1_USERS.jayan.id,
        paidByUserId: PHASE1_USERS.jayan.id,
        categoryId: SYSTEM_CATEGORIES.utilities,
        paymentMethodId: SYSTEM_PAYMENT_METHODS.upi,
        visibility: 'personal',
        splitMethod: 'equal',
        necessity: 'necessary',
        amountInr: '18000.00',
        merchant: 'Home rent',
        interval: 'monthly',
        nextRunOn: '2027-01-01',
        isActive: true,
      }),
    );
  }

  const notifications = dataSource.getRepository(Notification);
  const existingNote = await notifications.findOne({
    where: { userId: PHASE1_USERS.jayan.id, kind: 'welcome' },
  });
  if (!existingNote) {
    await notifications.save(
      notifications.create({
        userId: PHASE1_USERS.jayan.id,
        kind: 'welcome',
        title: 'Welcome to JASP',
        body: 'Phase 1 is ready. Personal expenses stay private. Roavan (shared) expenses show totals, shares, who paid, and who owes whom.',
      }),
    );
  }

  // eslint-disable-next-line no-console
  console.log('JASP seed complete. Login jayan@jasp.local / shinoj@jasp.local with SEED_PASSWORD.');
  await dataSource.destroy();
}

run().catch((err) => {
  // eslint-disable-next-line no-console
  console.error(err);
  process.exit(1);
});
