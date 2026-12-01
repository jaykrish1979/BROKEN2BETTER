import { Column, Entity, PrimaryGeneratedColumn } from 'typeorm';

@Entity({ name: 'expense_participants' })
export class ExpenseParticipant {
  @PrimaryGeneratedColumn('uuid')
  id!: string;

  @Column({ name: 'expense_id', type: 'uuid' })
  expenseId!: string;

  @Column({ name: 'user_id', type: 'uuid' })
  userId!: string;

  @Column({ name: 'share_amount_inr', type: 'numeric', precision: 14, scale: 2 })
  shareAmountInr!: string;

  @Column({ type: 'numeric', precision: 7, scale: 4, nullable: true })
  percentage!: string | null;

  @Column({ type: 'numeric', precision: 12, scale: 4, nullable: true })
  shares!: string | null;
}
