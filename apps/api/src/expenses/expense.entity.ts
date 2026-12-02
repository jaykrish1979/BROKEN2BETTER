import {
  Column,
  CreateDateColumn,
  DeleteDateColumn,
  Entity,
  PrimaryGeneratedColumn,
  UpdateDateColumn,
} from 'typeorm';
import { Necessity, SplitMethod, Visibility } from '../common/enums';

@Entity({ name: 'expenses' })
export class Expense {
  @PrimaryGeneratedColumn('uuid')
  id!: string;

  @Column({ name: 'owner_id', type: 'uuid' })
  ownerId!: string;

  @Column({ name: 'paid_by_user_id', type: 'uuid' })
  paidByUserId!: string;

  @Column({ name: 'trip_id', type: 'uuid', nullable: true })
  tripId!: string | null;

  @Column({ name: 'category_id', type: 'uuid', nullable: true })
  categoryId!: string | null;

  @Column({ name: 'payment_method_id', type: 'uuid', nullable: true })
  paymentMethodId!: string | null;

  @Column({ type: 'text' })
  visibility!: Visibility;

  @Column({ name: 'split_method', type: 'text', default: 'equal' })
  splitMethod!: SplitMethod;

  @Column({ type: 'text', default: 'necessary' })
  necessity!: Necessity;

  @Column({ name: 'amount_inr', type: 'numeric', precision: 14, scale: 2 })
  amountInr!: string;

  @Column({ type: 'text', default: 'INR' })
  currency!: string;

  @Column({ type: 'text', nullable: true })
  title!: string | null;

  @Column({ type: 'text', nullable: true })
  merchant!: string | null;

  @Column({ type: 'text', nullable: true })
  note!: string | null;

  @Column({ name: 'distance_km', type: 'numeric', precision: 10, scale: 2, nullable: true })
  distanceKm!: string | null;

  @Column({ name: 'rate_inr_per_km', type: 'numeric', precision: 10, scale: 2, nullable: true })
  rateInrPerKm!: string | null;

  @Column({ name: 'occurred_on', type: 'date' })
  occurredOn!: string;

  @CreateDateColumn({ name: 'created_at', type: 'timestamptz' })
  createdAt!: Date;

  @UpdateDateColumn({ name: 'updated_at', type: 'timestamptz' })
  updatedAt!: Date;

  @DeleteDateColumn({ name: 'deleted_at', type: 'timestamptz', nullable: true })
  deletedAt!: Date | null;
}
