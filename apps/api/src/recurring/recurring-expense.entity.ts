import {
  Column,
  CreateDateColumn,
  Entity,
  PrimaryGeneratedColumn,
  UpdateDateColumn,
} from 'typeorm';
import { Necessity, RecurringInterval, SplitMethod, Visibility } from '../common/enums';

export type RecurringParticipantInput = {
  userId: string;
  percentage?: number;
  amountInr?: number;
  shares?: number;
};

@Entity({ name: 'recurring_expenses' })
export class RecurringExpense {
  @PrimaryGeneratedColumn('uuid')
  id!: string;

  @Column({ name: 'owner_id', type: 'uuid' })
  ownerId!: string;

  @Column({ name: 'paid_by_user_id', type: 'uuid' })
  paidByUserId!: string;

  @Column({ name: 'category_id', type: 'uuid', nullable: true })
  categoryId!: string | null;

  @Column({ name: 'payment_method_id', type: 'uuid', nullable: true })
  paymentMethodId!: string | null;

  @Column({ type: 'text', default: 'personal' })
  visibility!: Visibility;

  @Column({ name: 'split_method', type: 'text', default: 'equal' })
  splitMethod!: SplitMethod;

  @Column({ type: 'text', default: 'necessary' })
  necessity!: Necessity;

  @Column({ name: 'amount_inr', type: 'numeric', precision: 14, scale: 2 })
  amountInr!: string;

  @Column({ type: 'text', nullable: true })
  merchant!: string | null;

  @Column({ type: 'text', nullable: true })
  note!: string | null;

  @Column({ type: 'text' })
  interval!: RecurringInterval;

  @Column({ name: 'next_run_on', type: 'date' })
  nextRunOn!: string;

  @Column({ name: 'is_active', type: 'boolean', default: true })
  isActive!: boolean;

  @Column({ name: 'last_generated_on', type: 'date', nullable: true })
  lastGeneratedOn!: string | null;

  @Column({ type: 'jsonb', nullable: true })
  participants!: RecurringParticipantInput[] | null;

  @CreateDateColumn({ name: 'created_at', type: 'timestamptz' })
  createdAt!: Date;

  @UpdateDateColumn({ name: 'updated_at', type: 'timestamptz' })
  updatedAt!: Date;
}
