import { PHASE1_USERS } from '../users/phase1-users';
import {
  canAdminSeeExpense,
  canSeeExpense,
  isForeignPersonalExpense,
  roavanBreakdown,
  stripPersonalExpenses,
} from './privacy';

const jayan = PHASE1_USERS.jayan.id;
const shinoj = PHASE1_USERS.shinoj.id;

describe('expense privacy (personal owner-only)', () => {
  const shinojPersonal = { visibility: 'personal', ownerId: shinoj };
  const jayanPersonal = { visibility: 'personal', ownerId: jayan };
  const shared = {
    visibility: 'shared',
    ownerId: shinoj,
    participantIds: [jayan, shinoj],
  };
  const sharedJayanNotOn = {
    visibility: 'shared',
    ownerId: shinoj,
    participantIds: [shinoj],
  };

  it('does not expose Shinoj personal expenses to Jayan', () => {
    expect(canSeeExpense({ id: jayan, isSuperAdmin: true }, shinojPersonal)).toBe(false);
    expect(isForeignPersonalExpense(jayan, shinojPersonal)).toBe(true);
  });

  it('does not expose Jayan personal expenses to Shinoj', () => {
    expect(canSeeExpense({ id: shinoj }, jayanPersonal)).toBe(false);
    expect(isForeignPersonalExpense(shinoj, jayanPersonal)).toBe(true);
  });

  it('lets the owner see their own personal expenses in the regular app', () => {
    expect(canSeeExpense({ id: shinoj }, shinojPersonal)).toBe(true);
    expect(canSeeExpense({ id: jayan }, jayanPersonal)).toBe(true);
  });

  it('never returns personal lines on the super-admin console, including either partner own', () => {
    expect(canAdminSeeExpense(shinojPersonal)).toBe(false);
    expect(canAdminSeeExpense(jayanPersonal)).toBe(false);
    expect(canAdminSeeExpense(shared)).toBe(true);
    expect(
      stripPersonalExpenses([jayanPersonal, shinojPersonal, shared]).map((e) => e.visibility),
    ).toEqual(['shared']);
  });

  it('lets both members see Roavan/shared totals, shares, payer, and who owes', () => {
    expect(canSeeExpense({ id: jayan }, shared)).toBe(true);
    expect(canSeeExpense({ id: shinoj }, shared)).toBe(true);
    const view = roavanBreakdown(
      { amountInr: '766.50', paidByUserId: jayan },
      [
        { userId: jayan, shareAmountInr: '383.25' },
        { userId: shinoj, shareAmountInr: '383.25' },
      ],
    );
    expect(view.group).toBe('Roavan');
    expect(view.totalInr).toBe('766.50');
    expect(view.paidByUserId).toBe(jayan);
    expect(view.shares).toHaveLength(2);
    expect(view.owes).toEqual([{ fromUserId: shinoj, toUserId: jayan, amountInr: '383.25' }]);
  });

  it('lets either partner super-admin see shared expenses even without a participant row', () => {
    expect(canSeeExpense({ id: jayan, isSuperAdmin: true }, sharedJayanNotOn)).toBe(true);
    expect(canSeeExpense({ id: shinoj, isSuperAdmin: true }, sharedJayanNotOn)).toBe(true);
  });

  it('keeps shared expenses participant-scoped for non-admins', () => {
    expect(canSeeExpense({ id: jayan, isSuperAdmin: false }, sharedJayanNotOn)).toBe(false);
    expect(canSeeExpense({ id: shinoj }, sharedJayanNotOn)).toBe(true);
  });
});
